extends Control
## Turn-based battle.
##
## Each round, every living fighter acts once, fastest first. Party members pick a command from
## the menu (Attack / Skills / Defend / Run); enemies choose on their own. The battle ends when
## one side is wiped out or the party runs away.
##
## Start a battle with GameState.start_battle(). Running this scene directly (F6) uses
## default_enemies instead.

const GAME_OVER_SCENE := "res://scenes/start_screen.tscn"
const FONT_PATH := "res://assets/fonts/ShinyPeaberry.fnt"
const MESSAGE_TIME := 1.0
const CRIT_CHANCE := 0.08
const ENEMY_SKILL_CHANCE := 0.35
## Enemies only use healing skills when an ally is below this fraction of max HP.
const ENEMY_HEAL_THRESHOLD := 0.6
## Pixel-art enemy sprites are drawn at this multiple of their size.
const SPRITE_SCALE := 3.0

const HP_COLOR := Color(0.36, 0.8, 0.42)
const MP_COLOR := Color(0.36, 0.56, 0.95)
const ACTIVE_COLOR := Color(1.0, 0.85, 0.3)

## Enemies used when this scene is run directly instead of through GameState.start_battle().
@export var default_enemies: Array[FighterStats] = []
## Preview party used only when running this scene directly (F6).
@export var preview_party: Array[FighterStats] = []

## Emitted with the chosen value while the player is picking (null means "back").
signal _picked(value: Variant)
signal _accepted

@onready var enemy_row: HBoxContainer = %EnemyRow
@onready var party_grid: GridContainer = %PartyGrid
@onready var command_menu: HBoxContainer = %CommandMenu
@onready var skill_menu: VBoxContainer = %SkillMenu
@onready var message_label: Label = %MessageLabel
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


func _ready() -> void:
	_apply_font()
	_basic_attack.display_name = "Attack"

	for command: StringName in command_buttons:
		var button: Button = command_buttons[command]
		button.pressed.connect(_on_pick.bind(command))
		button.focus_entered.connect(_describe_command.bind(command))
		button.mouse_entered.connect(_describe_command.bind(command))
	_set_pickable(command_buttons.values(), false)
	command_menu.hide()
	skill_menu.hide()

	var enemy_stats := default_enemies
	var allow_run := true
	var party_stats := preview_party if not preview_party.is_empty() else GameState.party
	if not GameState.pending_enemies.is_empty():
		party_stats = GameState.party
		enemy_stats = GameState.pending_enemies
		allow_run = GameState.can_run
		GameState.pending_enemies = []
	command_buttons[&"run"].disabled = not allow_run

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

	_run_battle()


func _unhandled_input(event: InputEvent) -> void:
	if _picking and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_picked.emit(null)
	elif _waiting_accept and (
		event.is_action_pressed("ui_accept")
		or (event is InputEventMouseButton and event.is_pressed())
	):
		get_viewport().set_input_as_handled()
		_accepted.emit()


# --- Battle flow --------------------------------------------------------------------------------

func _run_battle() -> void:
	if enemies.is_empty():
		push_error("Battle started with no enemies.")
		return
	await _say("%s appeared!" % _join_names(enemies))

	while true:
		for actor in _turn_order():
			if not actor.is_alive():
				continue  # Knocked out earlier this round.
			actor.defending = false

			var command: Dictionary
			if actor.is_enemy:
				command = _enemy_command(actor)
			else:
				command = await _player_command(actor)

			var escaped: bool = await _perform(actor, command)
			if escaped:
				get_tree().change_scene_to_file(GameState.return_scene)
				return
			if _alive(enemies).is_empty():
				await _end_battle("Victory!", GameState.return_scene)
				return
			if _alive(party).is_empty():
				await _end_battle("Your party was defeated...", GAME_OVER_SCENE)
				return


func _turn_order() -> Array[Battler]:
	var order: Array[Battler] = []
	for battler in party + enemies:
		if battler.is_alive():
			order.append(battler)
	order.shuffle()  # Random tie-break between equal speeds.
	order.sort_custom(func(a: Battler, b: Battler) -> bool: return a.stats.speed > b.stats.speed)
	return order


func _end_battle(text: String, next_scene: String) -> void:
	message_label.text = text + "\n(Press Enter)"
	await get_tree().create_timer(0.5).timeout  # Don't let a held button skip the result.
	await _wait_for_accept()
	get_tree().change_scene_to_file(next_scene)


# --- Choosing actions ---------------------------------------------------------------------------

## Returns {action = &"defend"}, {action = &"run"}, or {action = &"skill", skill = ..., target = ...}.
func _player_command(actor: Battler) -> Dictionary:
	actor.name_label.modulate = ACTIVE_COLOR
	command_buttons[&"skills"].disabled = actor.stats.skills.is_empty()

	var result := {}
	while result.is_empty():
		message_label.text = "What will %s do?" % actor.display_name
		command_menu.show()
		var focus: Button = command_buttons[_last_command]
		if focus.disabled:
			focus = command_buttons[&"attack"]
		var choice: Variant = await _pick_from(command_buttons.values(), focus)
		if choice == null:
			continue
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
				result = {action = &"run"}

	command_menu.hide()
	actor.name_label.modulate = Color.WHITE
	return result


func _pick_skill(actor: Battler) -> Skill:
	for child in skill_menu.get_children():
		skill_menu.remove_child(child)
		child.queue_free()

	var buttons: Array = []
	for skill in actor.stats.skills:
		var button := _make_menu_button("%s  %d MP" % [skill.display_name, skill.mp_cost])
		button.disabled = actor.mp < skill.mp_cost
		button.pressed.connect(_on_pick.bind(skill))
		button.focus_entered.connect(func() -> void: description_label.text = skill.description)
		buttons.append(button)
	var back := _make_menu_button("Back")
	back.pressed.connect(_on_pick.bind(null))
	back.focus_entered.connect(func() -> void: description_label.text = "Return to commands.")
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
	if candidates.size() == 1:
		return candidates[0]
	message_label.text = "Use %s on whom?" % skill.display_name
	var buttons: Array = candidates.map(func(b: Battler) -> Button: return b.button)
	var choice: Variant = await _pick_from(buttons)
	return choice as Battler


func _enemy_command(actor: Battler) -> Dictionary:
	var usable: Array[Skill] = []
	for candidate in actor.stats.skills:
		if actor.mp < candidate.mp_cost:
			continue
		if candidate.kind == Skill.Kind.HEAL and _most_hurt(_targets_for(actor, candidate)) == null:
			continue  # Nobody needs healing.
		usable.append(candidate)

	var skill := _basic_attack
	if not usable.is_empty() and randf() < ENEMY_SKILL_CHANCE:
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
			await _say("%s is defending." % actor.display_name)
		&"run":
			if randf() < _escape_chance(actor):
				await _say("Got away safely!")
				return true
			await _say("Couldn't get away!")
		&"skill":
			await _use_skill(actor, command.skill, command.target)
	return false


func _use_skill(actor: Battler, skill: Skill, target: Battler) -> void:
	if not target.is_alive():
		# The chosen target was knocked out earlier in the round; pick another one.
		var others := _targets_for(actor, skill)
		if others.is_empty():
			return
		target = others.pick_random()

	actor.spend_mp(skill.mp_cost)
	if skill == _basic_attack:
		await _say("%s attacks!" % actor.display_name)
	else:
		await _say("%s uses %s!" % [actor.display_name, skill.display_name])

	if skill.kind == Skill.Kind.HEAL:
		var healed := target.heal(skill.heal_amount)
		_float_text(target, "+%d" % healed, HP_COLOR)
		await _say("%s recovers %d HP." % [target.display_name, healed])
		return

	var hit := _calc_damage(actor, target, skill)
	var dealt := target.take_damage(hit.amount)
	_hit_effect(target)
	_float_text(target, str(dealt), Color(1, 0.4, 0.35) if hit.crit else Color.WHITE)
	var text := "%s takes %d damage." % [target.display_name, dealt]
	if hit.crit:
		text = "A critical hit! " + text
	await _say(text)

	if not target.is_alive():
		await _knock_out(target)
		await _say("%s is defeated!" % target.display_name)


func _calc_damage(attacker: Battler, defender: Battler, skill: Skill) -> Dictionary:
	var raw := attacker.stats.offense * skill.power - defender.stats.defense * 0.5
	raw = maxf(raw, 1.0) * randf_range(0.85, 1.0)
	var crit := randf() < CRIT_CHANCE
	if crit:
		raw *= 1.5
	return {amount = maxi(roundi(raw), 1), crit = crit}


func _escape_chance(actor: Battler) -> float:
	var fastest_enemy := 0
	for enemy in _alive(enemies):
		fastest_enemy = maxi(fastest_enemy, enemy.stats.speed)
	return clampf(0.5 + (actor.stats.speed - fastest_enemy) * 0.1, 0.1, 0.95)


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
		_picked.emit(value)


## Non-pickable buttons ignore the mouse and can't take focus, so arrow keys only move between
## the options that are currently valid.
func _set_pickable(buttons: Array, pickable: bool) -> void:
	for button: Control in buttons:
		if not pickable and button.has_focus():
			button.release_focus()
		button.mouse_filter = Control.MOUSE_FILTER_STOP if pickable else Control.MOUSE_FILTER_IGNORE
		button.focus_mode = Control.FOCUS_ALL if pickable else Control.FOCUS_NONE


func _describe_command(command: StringName) -> void:
	var descriptions := {
		&"attack": "Attack one enemy using offense against defense.",
		&"skills": "Choose a move. Character move sets are still being designed.",
		&"defend": "Halve incoming damage until this character's next turn.",
		&"run": "Try to retreat with the entire party. Speed affects the chance of escape.",
	}
	description_label.text = descriptions[command]


func _apply_font() -> void:
	var font := FontFile.new()
	if font.load_bitmap_font(FONT_PATH) != OK:
		push_error("Could not load the ShinyPeaberry bitmap font.")
		return
	var battle_theme := Theme.new()
	battle_theme.default_font = font
	battle_theme.default_font_size = 28
	theme = battle_theme


# --- Views --------------------------------------------------------------------------------------

func _build_enemy_view(enemy: Battler) -> void:
	var box := VBoxContainer.new()
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var button := Button.new()
	button.flat = true
	if enemy.stats.texture:
		button.icon = enemy.stats.texture
		button.expand_icon = true
		button.custom_minimum_size = Vector2(230, 250)
	else:
		button.text = enemy.display_name
		button.custom_minimum_size = Vector2(160, 160)
	button.pressed.connect(_on_pick.bind(enemy))
	box.add_child(button)

	var name_label := Label.new()
	name_label.text = enemy.display_name
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name_label)

	var bar := _make_bar(HP_COLOR, enemy.stats.max_hp)
	box.add_child(bar)
	box.move_child(name_label, 0)
	box.move_child(bar, 1)

	enemy.view = box
	enemy.button = button
	enemy.name_label = name_label
	enemy.hp_bar = bar
	_set_pickable([button], false)
	enemy_row.add_child(box)
	enemy.changed.connect(_refresh_view.bind(enemy))
	_refresh_view(enemy)


func _build_party_view(member: Battler) -> void:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(142, 0)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	var button := Button.new()
	button.flat = true
	button.custom_minimum_size = Vector2(142, 190)
	if member.stats.texture:
		button.icon = member.stats.texture
		button.expand_icon = true
	else:
		button.text = member.display_name
	button.pressed.connect(_on_pick.bind(member))
	box.add_child(button)
	var name_label := Label.new()
	name_label.text = member.display_name
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(name_label)
	var bar := _make_bar(HP_COLOR, member.stats.max_hp)
	box.add_child(bar)
	var hp_label := Label.new()
	hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(hp_label)
	var mp_label := Label.new()
	mp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mp_label.modulate = MP_COLOR.lightened(0.4)
	mp_label.visible = member.stats.max_mp > 0
	box.add_child(mp_label)
	member.view = box
	member.button = button
	member.name_label = name_label
	member.hp_label = hp_label
	member.mp_label = mp_label
	member.hp_bar = bar
	_set_pickable([button], false)
	party_grid.add_child(box)
	member.changed.connect(_refresh_view.bind(member))
	_refresh_view(member)


func _refresh_view(battler: Battler) -> void:
	battler.hp_bar.value = battler.hp
	if battler.hp_label:
		battler.hp_label.text = "HP %d/%d" % [battler.hp, battler.stats.max_hp]
	if battler.mp_label:
		battler.mp_label.text = "MP %d/%d" % [battler.mp, battler.stats.max_mp]
	if not battler.is_enemy:
		battler.view.modulate = Color.WHITE if battler.is_alive() else Color(0.5, 0.5, 0.5)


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
	var anchor := battler.button
	label.global_position = anchor.global_position + Vector2(anchor.size.x / 2 - 16, anchor.size.y * 0.25)

	var tween := create_tween()
	tween.tween_property(label, "position:y", label.position.y - 50, 0.8) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.4).set_delay(0.4)
	tween.tween_callback(label.queue_free)


func _knock_out(battler: Battler) -> void:
	if battler.is_enemy:
		var tween := create_tween()
		tween.tween_property(battler.view, "modulate:a", 0.0, 0.5)
		await tween.finished
	else:
		battler.view.modulate = Color(0.5, 0.5, 0.5)  # Undo the hit flash's reset to white.
