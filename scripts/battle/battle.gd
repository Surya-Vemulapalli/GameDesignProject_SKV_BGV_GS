extends Control
## Turn-based battle.
##
## Each round, party commands are collected first, then living fighters act fastest first.
## Party members pick a command from
## the menu (Attack / Skills / Defend / Run); enemies choose on their own. The battle ends when
## one side is wiped out or the party runs away.
##
## Start a battle with GameState.start_battle(). Running this scene directly (F6) uses
## default_enemies instead.

const GAME_OVER_SCENE := "res://scenes/GameOver.tscn"
const HUD_FONT := preload("res://assets/fonts/Tiny5.ttf")
const FONT: FontFile = preload("res://assets/fonts/ShinyPeaberry.fnt")
const MESSAGE_TIME := 1.0
## Enemies only use healing skills when an ally is below this fraction of max HP.
const ENEMY_HEAL_THRESHOLD := 0.6
## Pixel-art enemy sprites are drawn at this multiple of their size.
const SPRITE_SCALE := 3.0

const HP_COLOR := Color(0.36, 0.8, 0.42)
const MP_COLOR := Color(0.36, 0.56, 0.95)
const ACTIVE_COLOR := Color(1.0, 0.85, 0.3)

## Enemies used when this scene is run directly instead of through GameState.start_battle().
@export var default_enemies: Array[FighterStats] = []
## Optional pool for direct-run test encounters. Two independent picks allow duplicates.
@export var random_enemy_pool: Array[FighterStats] = []
## Preview party used only when running this scene directly (F6).
@export var preview_party: Array[FighterStats] = []
@export var normal_music: AudioStream
@export var boss_music: AudioStream
## Per-target damage roll around normal damage; 0 disables randomness.
@export_range(0.0, 0.5, 0.01) var damage_variance := 0.10

## MP recovered when a party member successfully takes the Defend action.
@export_range(0, 40) var defend_mp_restore := 4

## Emitted with the chosen value while the player is picking (null means "back").
signal _picked(value: Variant)
signal _accepted

@onready var music_player: AudioStreamPlayer = %BattleMusic
@onready var battle_effects: BattleEffects = %BattleEffects
@onready var enemy_row: Container = %EnemyRow
@onready var party_grid: Container = %PartyGrid
@onready var command_menu: HBoxContainer = %CommandMenu
@onready var skill_menu: GridContainer = %SkillMenu
@onready var message_label: Label = %MessageLabel
@onready var action_panel: PanelContainer = $BottomPanel
@onready var description_label: Label = %DescriptionLabel
@onready var command_buttons := {
	&"attack": %AttackButton as Button,
	&"skills": %SkillsButton as Button,
	&"defend": %DefendButton as Button,
	&"run": %RunButton as Button,
}

var party: Array[Battler] = []
var enemies: Array[Battler] = []

var _basic_attack := Skill.new()
var _picking := false
var _waiting_accept := false
var _last_command: StringName = &"attack"
var _can_retreat := true
var _planning := false
var _queued_actions: Dictionary = {}


func _ready() -> void:
	_apply_font()
	_basic_attack.display_name = "Attack"
	_basic_attack.animation_style = &"basic_attack"

	for command: StringName in command_buttons:
		var button: Button = command_buttons[command]
		button.pressed.connect(_on_pick.bind(command))
		_connect_menu_sound(button)
		button.focus_entered.connect(_describe_command.bind(command))
		button.mouse_entered.connect(_describe_command.bind(command))
	_set_pickable(command_buttons.values(), false)
	command_menu.hide()
	skill_menu.hide()
	action_panel.hide()
	# Fit the visible command or skill rows, including when returning to a shorter menu.
	action_panel.minimum_size_changed.connect(func() -> void:
		action_panel.offset_bottom = action_panel.offset_top + action_panel.get_combined_minimum_size().y)

	var enemy_stats := default_enemies
	if GameState.pending_enemies.is_empty() and not random_enemy_pool.is_empty():
		enemy_stats = []
		for slot in range(2):
			enemy_stats.append(random_enemy_pool.pick_random())
	var allow_run := true
	var party_stats := preview_party if not preview_party.is_empty() else GameState.party
	if not GameState.pending_enemies.is_empty():
		party_stats = GameState.pending_party.duplicate() if not GameState.pending_party.is_empty() else GameState.party
		GameState.pending_party.clear()
		enemy_stats = GameState.pending_enemies
		allow_run = GameState.can_run
		GameState.pending_enemies = []
	var boss_encounter := enemy_stats.any(func(stats: FighterStats) -> bool: return stats.is_boss)
	$Background.configure(boss_encounter)
	var retreat_blocked := enemy_stats.any(func(stats: FighterStats) -> bool: return stats.blocks_retreat)
	_can_retreat = allow_run and not boss_encounter and not retreat_blocked
	command_buttons[&"run"].disabled = not _can_retreat
	command_buttons[&"run"].tooltip_text = "Retreat is unavailable in this encounter." if not _can_retreat else ""
	music_player.stream = boss_music if boss_encounter else normal_music
	for stats in enemy_stats:
		if stats.battle_music:
			music_player.stream = stats.battle_music
			break
	if music_player.stream:
		music_player.play()

	if party_stats.size() > GameState.MAX_PARTY_SIZE:
		push_warning("Party has %d members; only the first %d will fight."
			% [party_stats.size(), GameState.MAX_PARTY_SIZE])
	for stats in party_stats.slice(0, GameState.MAX_PARTY_SIZE):
		var member := Battler.new(stats, false)
		party.append(member)
		_build_party_view(member)
	for stats in enemy_stats:
		enemies.append(Battler.new(stats, true))
	_letter_duplicate_names(enemies)
	for enemy in enemies:
		_build_enemy_view(enemy)

	GameState.remember_encounter(party_stats.slice(0, GameState.MAX_PARTY_SIZE), enemy_stats, _can_retreat)
	_run_battle()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F8:
		get_viewport().set_input_as_handled()
		_set_all_enemies_to_one_hp()
	elif _picking and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_sound(&"ui_cancel")
		_picked.emit(null)
	elif _waiting_accept and (
		event.is_action_pressed("ui_accept")
		or (event is InputEventMouseButton and event.is_pressed())
	):
		get_viewport().set_input_as_handled()
		_accepted.emit()


func _set_all_enemies_to_one_hp() -> void:
	for enemy in enemies:
		if enemy.is_alive() and enemy.hp > 1:
			enemy.take_damage(enemy.hp - 1, true)


# --- Battle flow --------------------------------------------------------------------------------

func _run_battle() -> void:
	if enemies.is_empty():
		push_error("Battle started with no enemies.")
		return
	await _say("%s appeared!" % _join_names(enemies))

	while true:
		var commands := await _plan_round()
		message_label.text = "Actions ready - resolving round!"
		for battler in party + enemies:
			battler.acted = false
			battler.flinched = false
		for actor in _turn_order():
			if not actor.is_alive():
				continue  # Knocked out earlier this round.
			actor.begin_turn()

			var command: Dictionary = commands[actor]

			var escaped := false
			if actor.flinched:
				actor.flinched = false
				await _say("%s flinched and couldn't move!" % actor.display_name)
			else:
				escaped = await _perform(actor, command)
			actor.acted = true
			if escaped:
				get_tree().change_scene_to_file(GameState.return_scene)
				return
			var poison_damage := actor.end_turn()
			if poison_damage > 0:
				_sound(&"debuff")
				_float_text(actor, str(poison_damage), Color(0.7, 0.4, 0.8))
				await _say("%s takes %d poison damage." % [actor.display_name, poison_damage])
				if not actor.is_alive():
					await _knock_out(actor)
				await _update_form(actor)
			if _alive(enemies).is_empty():
				GameState.complete_battle_victory()
				await _end_battle("Victory!", GameState.return_scene, &"success")
				return
			if _alive(party).is_empty():
				_begin_defeat()
				return


func _begin_defeat() -> void:
	_picking = false
	action_panel.hide()
	message_label.text = "Your party was defeated..."
	music_player.stop()
	_sound(&"failure")
	var transition := preload("res://scripts/battle/defeat_transition.gd").new()
	get_tree().root.add_child(transition)
	transition.play(GAME_OVER_SCENE)


func _plan_round() -> Dictionary:
	action_panel.show()
	_planning = true
	_queued_actions.clear()
	for member in party:
		_refresh_view(member)
	var commands := {}
	var members := _alive(party)
	var index := 0
	while index < members.size():
		var member := members[index]
		var command := await _player_command(member)
		if command.action == &"back":
			index = maxi(index - 1, 0)
			commands.erase(members[index])
			_queued_actions.erase(members[index])
			_refresh_view(members[index])
			continue
		commands[member] = command
		_queued_actions[member] = command.skill.display_name if command.action == &"skill" else String(command.action).capitalize()
		_refresh_view(member)
		index += 1
	for enemy in _alive(enemies):
		commands[enemy] = _enemy_command(enemy)
	_planning = false
	_queued_actions.clear()
	for member in party:
		_refresh_view(member)
	action_panel.hide()
	description_label.text = ""
	return commands


func _turn_order() -> Array[Battler]:
	var order: Array[Battler] = []
	for battler in party + enemies:
		if battler.is_alive():
			order.append(battler)
	order.shuffle()  # Random tie-break between equal speeds.
	order.sort_custom(func(a: Battler, b: Battler) -> bool: return a.effective_stat("speed") > b.effective_stat("speed"))
	return order


func _end_battle(text: String, next_scene: String, cue: StringName) -> void:
	_sound(cue)
	message_label.text = text + "\n(Press Z / A)"
	await get_tree().create_timer(0.5).timeout  # Don't let a held button skip the result.
	await _wait_for_accept()
	get_tree().change_scene_to_file(next_scene)


# --- Choosing actions ---------------------------------------------------------------------------

## Returns {action = &"back"}, {action = &"defend"}, {action = &"run"}, or {action = &"skill", skill = ..., target = ...}.
func _player_command(actor: Battler) -> Dictionary:
	actor.name_label.modulate = ACTIVE_COLOR
	var outline := StyleBoxFlat.new()
	outline.draw_center = false
	outline.border_color = ACTIVE_COLOR
	outline.set_border_width_all(3)
	var marker := Panel.new()
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.add_theme_stylebox_override("panel", outline)
	actor.button.add_child(marker)
	marker.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	marker.size = Vector2(98, 98)
	marker.position = (actor.button.size - marker.size) * 0.5
	command_buttons[&"skills"].disabled = actor.stats.skills.is_empty()

	var result := {}
	while result.is_empty():
		message_label.text = "Choose action: %s" % actor.display_name
		command_menu.show()
		var focus: Button = command_buttons[_last_command]
		if focus.disabled:
			focus = command_buttons[&"attack"]
		var choice: Variant = await _pick_from(command_buttons.values(), focus)
		if choice == null:
			result = {action = &"back"}
			break
		_last_command = choice

		match choice:
			&"attack":
				var target := await _pick_target(actor, _basic_attack)
				if target:
					result = {action = &"skill", skill = _basic_attack, target = target}
			&"skills":
				var skill := await _pick_skill(actor)
				if skill:
					var target := await _pick_target(actor, skill)
					if target:
						result = {action = &"skill", skill = skill, target = target}
			&"defend":
				result = {action = &"defend"}
			&"run":
				if _can_retreat:
					result = {action = &"run"}

	command_menu.hide()
	marker.queue_free()
	actor.name_label.modulate = Color.WHITE
	return result


func _pick_skill(actor: Battler) -> Skill:
	for child in skill_menu.get_children():
		skill_menu.remove_child(child)
		child.queue_free()

	var buttons: Array = []
	for skill in actor.stats.skills:
		var button := _make_menu_button("%s  %d MP" % [skill.display_name, skill.mp_cost])
		var icon_image: Image = BattleEffects.SYMBOLS["heal" if skill.kind == Skill.Kind.HEAL else skill.element].get_image()
		icon_image.resize(32, 32, Image.INTERPOLATE_NEAREST)
		button.icon = ImageTexture.create_from_image(icon_image)
		button.expand_icon = false
		button.add_theme_constant_override("h_separation", 8)
		button.disabled = not actor.can_afford(skill)
		button.pressed.connect(_on_pick.bind(skill))
		button.focus_entered.connect(func() -> void: _set_description(skill.description))
		button.mouse_entered.connect(func() -> void: _set_description(skill.description))
		buttons.append(button)
	var back := _make_menu_button("Back")
	back.pressed.connect(_on_pick.bind(null))
	back.focus_entered.connect(func() -> void: _set_description("Return to commands."))
	buttons.append(back)
	for button: Button in buttons:
		skill_menu.add_child(button)

	command_menu.hide()
	skill_menu.show()
	var choice: Variant = await _pick_from(buttons)
	skill_menu.hide()
	command_menu.show()
	return choice as Skill


## Returns null if the player backs out.
func _pick_target(actor: Battler, skill: Skill) -> Battler:
	var candidates := _targets_for(actor, skill)
	if candidates.is_empty():
		return null
	if skill.all_targets or candidates.size() == 1:
		return candidates[0]
	message_label.text = "Use %s on whom?" % skill.display_name
	var buttons: Array = candidates.map(func(b: Battler) -> Button: return b.button)
	var choice: Variant = await _pick_from(buttons)
	return choice as Battler


func _enemy_command(actor: Battler) -> Dictionary:
	var usable: Array[Skill] = []
	for candidate in actor.usable_skills():
		if not actor.can_afford(candidate):
			continue
		if candidate.kind == Skill.Kind.HEAL and _most_hurt(_targets_for(actor, candidate)) == null:
			continue  # Nobody needs healing.
		usable.append(candidate)

	var skill := _basic_attack
	if not usable.is_empty():
		skill = usable.pick_random()

	var target: Battler
	if skill.kind == Skill.Kind.HEAL:
		target = _most_hurt(_targets_for(actor, skill))
	else:
		target = _targets_for(actor, skill).pick_random()
	return {action = &"skill", skill = skill, target = target}


# --- Resolving actions --------------------------------------------------------------------------

## Returns true if the party escaped.
func _perform(actor: Battler, command: Dictionary) -> bool:
	match command.action:
		&"defend":
			actor.defending = true
			if not actor.is_enemy and not actor.stats.infinite_mp:
				var restored := mini(defend_mp_restore, actor.stats.max_mp - actor.mp)
				if restored > 0:
					actor.mp += restored
					_refresh_view(actor)
					_float_text(actor, "+%d MP" % restored, MP_COLOR)
			_sound(&"guard")
			await _say("%s is defending." % actor.display_name)
		&"run":
			if not _can_retreat:
				_sound(&"ui_denied")
				await _say("You cannot retreat from this encounter.")
				return false
			if randf() < _escape_chance(actor):
				_sound(&"movement")
				await _say("Got away safely!")
				return true
			_sound(&"ui_denied")
			await _say("Couldn't get away!")
		&"skill":
			await _use_skill(actor, command.skill, command.target)
	return false


func _use_skill(actor: Battler, skill: Skill, target: Battler) -> void:
	if not actor.can_afford(skill):
		_sound(&"ui_denied")
		return
	var targets := _targets_for(actor, skill)
	if targets.is_empty():
		return
	if not skill.all_targets:
		if not target.is_alive():
			target = targets[0]
		targets = [target]
	actor.spend_mp(skill.mp_cost)
	await _say("%s uses %s!" % [actor.display_name, skill.display_name])
	await _animate_skill(actor, skill, targets)
	var charge_multiplier := 2.0 if actor.charged and skill.kind == Skill.Kind.DAMAGE else 1.0
	if skill.kind == Skill.Kind.DAMAGE:
		actor.charged = false
	for recipient in targets:
		if not actor.is_alive():
			break
		if skill.kind == Skill.Kind.HEAL:
			var healed := recipient.heal(skill.heal_amount)
			_float_text(recipient, "+%d" % healed, HP_COLOR)
			await _say("%s recovers %d HP." % [recipient.display_name, healed])
		elif skill.kind == Skill.Kind.DAMAGE:
			var amount := ceili(_calc_damage(actor, recipient, skill).amount * charge_multiplier)
			var guarded := recipient.defending or recipient.counter_ready or recipient.fortified \
				or recipient.effect_value("shield") > 0.0
			_sound(SoundEffects.impact_cue(skill, guarded))
			var dealt := recipient.take_damage(amount)
			_hit_effect(recipient)
			_float_text(recipient, str(dealt), Color.WHITE)
			await _say("%s takes %d damage." % [recipient.display_name, dealt])
			await _update_form(recipient)
			if not recipient.is_alive():
				await _knock_out(recipient)
				await _say("%s is defeated!" % recipient.display_name)
			elif recipient.counter_ready and actor.is_enemy != recipient.is_enemy:
				var counter := Skill.new()
				counter.element = "electric"
				counter.animation_style = &"static_counter"
				await _animate_skill(recipient, counter, [actor])
				_sound(&"hit")
				var counter_damage := actor.take_damage(_calc_damage(recipient, actor, counter).amount)
				_hit_effect(actor)
				_float_text(actor, str(counter_damage), Color.WHITE)
				await _say("%s counters for %d damage!" % [recipient.display_name, counter_damage])
				if not actor.is_alive():
					await _knock_out(actor)
				await _update_form(actor)
		if skill.effect_on_self:
			continue
		if skill.effect == "flinch":
			# Flinch only stops a target that hasn't acted yet this round.
			if recipient.is_alive() and not recipient.acted and randf() < _flinch_chance(actor, recipient, skill):
				recipient.flinched = true
				await _say("%s flinched!" % recipient.display_name)
		elif skill.effect == "fortify" and actor.is_alive():
			actor.apply_effect(skill)
		elif recipient.is_alive() and skill.effect not in ["", "fortify"] and randf() < skill.effect_chance:
			var cancelled := recipient.apply_effect(skill)
			await _animate_stat_change(recipient, skill)
			await _say(_effect_text(recipient, skill, cancelled))
	if skill.effect_on_self and skill.effect != "" and actor.is_alive() and randf() < skill.effect_chance:
		var cancelled := actor.apply_effect(skill)
		await _animate_stat_change(actor, skill)
		await _say(_effect_text(actor, skill, cancelled))


## The line shown when skill's effect lands on battler (or cancels out an opposite effect).
func _effect_text(battler: Battler, skill: Skill, cancelled: String) -> String:
	if cancelled.is_empty():
		return "%s: %s." % [battler.display_name, skill.effect.replace("_", " ")]
	return "%s: %s and %s cancel out." % [battler.display_name, skill.effect.replace("_", " "), cancelled.replace("_", " ")]


## A flinching move's chance to flinch recipient (some attackers flinch Kelly more easily).
func _flinch_chance(attacker: Battler, recipient: Battler, skill: Skill) -> float:
	var chance := skill.effect_chance
	if recipient.stats.character_id == &"kelly":
		chance *= attacker.stats.flinch_kelly_multiplier
	return minf(chance, 1.0)


## Shows a boss's new form (and says so) once it has lost enough HP to change.
func _update_form(battler: Battler) -> void:
	if battler.stats.form_textures.is_empty() or not battler.is_alive():
		return
	var form := battler.form()
	if form == battler.shown_form:
		return
	battler.shown_form = form
	var animation := "idle" if form == 0 else "phase_%d" % (form + 1)
	if battler.sprite and battler.sprite.sprite_frames.has_animation(animation):
		battler.sprite.play(animation)
	elif battler.portrait is TextureRect:
		battler.portrait.texture = battler.stats.form_textures[form]
	_hit_effect(battler)
	await _say("%s changes form!" % battler.display_name)


func _animate_stat_change(recipient: Battler, skill: Skill) -> void:
	await battle_effects.play_stat_change(skill.effect, _effect_origin(recipient))


func _animate_skill(actor: Battler, skill: Skill, targets: Array[Battler]) -> void:
	_sound(SoundEffects.cue_for_skill(skill))
	var positions: Array[Vector2] = []
	for recipient in targets:
		positions.append(_effect_origin(recipient))
	await battle_effects.play(skill, _effect_origin(actor), positions)


func _effect_origin(battler: Battler) -> Vector2:
	if battler.sprite:
		return battler.sprite.global_position
	return battler.button.global_position + Vector2(battler.button.size.x / 2.0, battler.button.size.y - 70)


func _calc_damage(attacker: Battler, defender: Battler, skill: Skill) -> Dictionary:
	var defense := defender.effective_stat("defense") * (1.0 - skill.defense_ignore)
	var raw := attacker.effective_stat("offense") * skill.power - defense * 0.5
	var base_damage := maxi(ceili(raw), 1)
	var normal_damage := ceili(base_damage * skill.damage_multiplier(defender.stats.defense_element()))
	var minimum := maxi(ceili(normal_damage * (1.0 - damage_variance)), 1)
	var maximum := maxi(floori(normal_damage * (1.0 + damage_variance)), minimum)
	return {amount = randi_range(minimum, maximum)}


func _escape_chance(actor: Battler) -> float:
	var fastest_enemy := 0.0
	for enemy in _alive(enemies):
		fastest_enemy = maxf(fastest_enemy, enemy.effective_stat("speed"))
	return clampf(0.5 + (actor.effective_stat("speed") - fastest_enemy) * 0.1, 0.1, 0.95)


# --- Helpers ------------------------------------------------------------------------------------

func _targets_for(actor: Battler, skill: Skill) -> Array[Battler]:
	match skill.target:
		Skill.Target.ENEMY:
			return _alive(party if actor.is_enemy else enemies)
		Skill.Target.ALLY:
			return _alive(enemies if actor.is_enemy else party)
	var just_self: Array[Battler] = [actor]
	return just_self


func _alive(group: Array[Battler]) -> Array[Battler]:
	var result: Array[Battler] = []
	for battler in group:
		if battler.is_alive():
			result.append(battler)
	return result


## The battler with the lowest HP fraction below ENEMY_HEAL_THRESHOLD, or null.
func _most_hurt(group: Array[Battler]) -> Battler:
	var best: Battler = null
	var best_ratio := ENEMY_HEAL_THRESHOLD
	for battler in group:
		var ratio := float(battler.hp) / battler.stats.max_hp
		if ratio < best_ratio:
			best = battler
			best_ratio = ratio
	return best


func _join_names(group: Array[Battler]) -> String:
	var names := PackedStringArray()
	for battler in group:
		names.append(battler.display_name)
	if names.size() <= 1:
		return "".join(names)
	return ", ".join(names.slice(0, -1)) + " and " + names[-1]


## Two "Rat"s become "Rat A" and "Rat B".
func _letter_duplicate_names(group: Array[Battler]) -> void:
	var counts := {}
	for battler in group:
		counts[battler.display_name] = counts.get(battler.display_name, 0) + 1
	var seen := {}
	for battler in group:
		var base := battler.display_name
		if counts[base] > 1:
			var index: int = seen.get(base, 0)
			seen[base] = index + 1
			battler.display_name = "%s %s" % [base, char(65 + index)]


func _say(text: String) -> void:
	message_label.text = text
	await get_tree().create_timer(MESSAGE_TIME).timeout


func _wait_for_accept() -> void:
	_waiting_accept = true
	await _accepted
	_waiting_accept = false


## Lets the player choose one of the given buttons; returns its value, or null on cancel/back.
func _pick_from(buttons: Array, focus: Control = null) -> Variant:
	_set_pickable(buttons, true)
	if focus == null:
		focus = buttons[0]
		for button: Button in buttons:
			if not button.disabled:
				focus = button
				break
	focus.grab_focus()
	_picking = true
	var value: Variant = await _picked
	_picking = false
	_set_pickable(buttons, false)
	return value


func _on_pick(value: Variant) -> void:
	if _picking:
		_sound(&"ui_cancel" if value == null else &"ui_confirm")
		_picked.emit(value)


## Non-pickable buttons ignore the mouse and can't take focus, so arrow keys only move between
## the options that are currently valid.
func _set_pickable(buttons: Array, pickable: bool) -> void:
	for button: Control in buttons:
		if not pickable and button.has_focus():
			button.release_focus()
		button.mouse_filter = Control.MOUSE_FILTER_STOP if pickable else Control.MOUSE_FILTER_IGNORE
		button.focus_mode = Control.FOCUS_ALL if pickable else Control.FOCUS_NONE


func _set_description(text: String, color := Color("e8dfc8")) -> void:
	description_label.text = text
	description_label.add_theme_color_override("font_color", color)


func _describe_command(command: StringName) -> void:
	if command == &"run" and enemies.any(func(enemy: Battler) -> bool: return enemy.stats.is_boss):
		_set_description("All you can do is fight.", Color("f08080"))
		return
	var descriptions := {
		&"attack": "Attack one enemy using offense against defense.",
		&"skills": "Choose an MP-powered skill. Hover or focus a move to see its effect.",
		&"defend": "Halve incoming damage until your next turn and recover %d MP." % defend_mp_restore,
		&"run": "Try to retreat with the entire party. Speed affects the chance of escape.",
	}
	_set_description(descriptions[command])


func _apply_font() -> void:
	var battle_theme := Theme.new()
	battle_theme.default_font = FONT
	battle_theme.default_font_size = 28
	# Coordinated tints preserve the bitmap font's existing pixel shading.
	battle_theme.set_color("font_color", "Button", Color("c9efdc"))
	battle_theme.set_color("font_hover_color", "Button", Color("e5fff0"))
	battle_theme.set_color("font_focus_color", "Button", Color("e5fff0"))
	battle_theme.set_color("font_pressed_color", "Button", Color("a9d9c2"))
	battle_theme.set_color("font_disabled_color", "Button", Color("71807e"))
	description_label.add_theme_font_override("font", HUD_FONT)
	description_label.add_theme_color_override("font_color", Color("e8dfc8"))
	message_label.add_theme_color_override("font_color", Color("d8d2f0"))
	theme = battle_theme


# --- Views --------------------------------------------------------------------------------------

func _build_enemy_view(enemy: Battler) -> void:
	_build_combatant_view(enemy, enemy_row, enemy.stats.is_boss)


func _build_party_view(member: Battler) -> void:
	_build_combatant_view(member, party_grid, false)


func _compact_label(size: int = 20) -> Label:
	var label := Label.new()
	label.add_theme_font_override("font", HUD_FONT)
	label.add_theme_font_size_override("font_size", size)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return label


func _build_combatant_view(battler: Battler, container: Container, large: bool) -> void:
	var crowded := not battler.is_enemy or enemies.size() >= 3
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 320 if large else 150
	box.size_flags_vertical = Control.SIZE_SHRINK_END
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 3)
	var button := Button.new()
	button.flat = true
	button.custom_minimum_size = Vector2(320 if large else 150, 92 if crowded else 300)
	battler.portrait = button
	if battler.stats.animations:
		var sprite := AnimatedSprite2D.new()
		sprite.sprite_frames = battler.stats.animations
		sprite.flip_h = battler.stats.battle_flip_h
		var frame_size := battler.stats.animations.get_frame_texture("idle", 0).get_size()
		var portrait_size := 300.0 if large else (92.0 if crowded else 140.0)
		sprite.scale = Vector2.ONE * portrait_size / maxf(frame_size.x, frame_size.y)
		button.add_child(sprite)
		button.resized.connect(func() -> void: sprite.position = Vector2(button.size.x / 2.0, button.size.y - frame_size.y * sprite.scale.y / 2.0))
		sprite.play("idle")
		battler.sprite = sprite
	elif battler.stats.texture:
		var portrait := TextureRect.new()
		portrait.texture = battler.stats.texture
		portrait.flip_h = battler.stats.battle_flip_h
		battler.portrait = portrait
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(portrait)
		portrait.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		portrait.offset_left = -46 if crowded else -70
		portrait.offset_right = 46 if crowded else 70
		portrait.offset_top = -92 if crowded else -140
		portrait.offset_bottom = 0
	else:
		button.text = battler.display_name
	button.pressed.connect(_on_pick.bind(battler))
	_connect_menu_sound(button)
	box.add_child(button)
	var name_label := _compact_label(16 if crowded else 20)
	name_label.add_theme_color_override("font_shadow_color", Color(0.02, 0.04, 0.05, 0.9))
	name_label.add_theme_constant_override("shadow_offset_x", 1)
	name_label.add_theme_constant_override("shadow_offset_y", 2)
	name_label.text = battler.display_name
	box.add_child(name_label)
	var bar := _make_bar(HP_COLOR, battler.stats.max_hp)
	bar.custom_minimum_size.y = 5
	box.add_child(bar)
	var numbers := HBoxContainer.new()
	numbers.alignment = BoxContainer.ALIGNMENT_CENTER
	numbers.add_theme_constant_override("separation", 12)
	box.add_child(numbers)
	var hp_label := _compact_label()
	hp_label.add_theme_color_override("font_color", Color("b5dfb1"))
	numbers.add_child(hp_label)
	var mp_label := _compact_label()
	mp_label.add_theme_color_override("font_color", Color("abc9ef"))
	mp_label.visible = not large and battler.stats.max_mp > 0
	numbers.add_child(mp_label)
	_add_status_label(battler, box)
	battler.view = box
	battler.button = button
	battler.name_label = name_label
	battler.hp_label = hp_label
	battler.mp_label = mp_label
	battler.hp_bar = bar
	_set_pickable([button], false)
	container.add_child(box)
	battler.changed.connect(_refresh_view.bind(battler))
	_refresh_view(battler)


func _add_status_label(battler: Battler, box: VBoxContainer) -> void:
	var label := _compact_label(15)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.y = 16
	label.clip_text = true
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	box.add_child(label)
	battler.status_label = label


func _refresh_view(battler: Battler) -> void:
	if battler.status_label:
		var statuses := PackedStringArray()
		for key in battler.effects:
			statuses.append("%s (%d)" % [key.replace("_", " "), battler.effects[key].turns])
		if battler.charged: statuses.append("Charged")
		if battler.counter_ready: statuses.append("Counter")
		if battler.fortified: statuses.append("Fortified")
		if battler.defending: statuses.append("Defending")
		var status_text := ", ".join(statuses)
		if _planning and not battler.is_enemy and _queued_actions.has(battler):
			battler.status_label.text = "Queued: " + _queued_actions[battler]
			battler.status_label.modulate = ACTIVE_COLOR
			battler.status_label.tooltip_text = battler.status_label.text + (" | " + status_text if not status_text.is_empty() else "")
		else:
			battler.status_label.text = status_text
			battler.status_label.modulate = Color.WHITE
			battler.status_label.tooltip_text = status_text
	battler.hp_bar.value = battler.hp
	if battler.hp_label:
		battler.hp_label.text = "HP %d/%d" % [battler.hp, battler.stats.max_hp]
	if battler.mp_label:
		battler.mp_label.text = "MP %d/%d" % [battler.mp, battler.stats.max_mp]
	if not battler.is_enemy and battler.portrait:
		battler.portrait.modulate = Color.WHITE if battler.is_alive() else Color(0.15, 0.15, 0.15)


func _make_bar(color: Color, max_value: int) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.max_value = max_value
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 10)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0, 0, 0, 0.5)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", background)
	return bar


func _make_menu_button(text: String) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_size_override("font_size", 20)
	_connect_menu_sound(button)
	return button


func _hit_effect(battler: Battler) -> void:
	battler.view.modulate = Color(1, 0.3, 0.3)
	var flash := create_tween()
	flash.tween_property(battler.view, "modulate", Color.WHITE, 0.3)

	var target := battler.button
	var origin := target.position
	var shake := create_tween()
	for offset in [8.0, -8.0, 5.0, -5.0, 0.0]:
		shake.tween_property(target, "position:x", origin.x + offset, 0.04)


func _float_text(battler: Battler, text: String, color: Color) -> void:
	var label := Label.new()
	label.text = text
	label.modulate = color
	label.z_index = 10
	label.add_theme_font_size_override("font_size", 44)
	label.add_theme_constant_override("outline_size", 8)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	add_child(label)
	label.global_position = _effect_origin(battler) + Vector2(-16, -25)

	var tween := create_tween()
	tween.tween_property(label, "position:y", label.position.y - 50, 0.8) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.4).set_delay(0.4)
	tween.tween_callback(label.queue_free)


func _knock_out(battler: Battler) -> void:
	_sound(&"knockout")
	if battler.is_enemy:
		if battler.sprite and battler.stats.animations.has_animation("death"):
			battler.sprite.play("death")
			await battler.sprite.animation_finished
			if battler.stats.hide_on_defeat:
				battler.view.hide()
			return
		var tween := create_tween()
		tween.tween_property(battler.view, "modulate:a", 0.0, 0.5)
		await tween.finished
	else:
		_refresh_view(battler)  # Keep only the portrait dark; names and HP remain readable.


func _sound(cue: StringName) -> void:
	SoundEffects.play(cue)


func _connect_menu_sound(button: Button) -> void:
	var navigate := func() -> void:
		if _picking and not button.disabled:
			_sound(&"ui_move")
	button.focus_entered.connect(navigate)
	button.mouse_entered.connect(navigate)
