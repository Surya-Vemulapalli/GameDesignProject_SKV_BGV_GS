class_name Battler
extends RefCounted
## Runtime state of one combatant during a battle. Base stats come from a FighterStats resource;
## HP and MP change as the fight goes on.

signal changed

var stats: FighterStats
var is_enemy: bool
var display_name: String
var hp: int
var mp: int
var defending := false
var charged := false
var counter_ready := false
var fortified := false
var effects: Dictionary = {}
var turn_effects: Dictionary = {}
var effect_revision := 0
## Set when hit by a flinching move before acting this round: this round's action is lost.
var flinched := false
## Whether this battler has taken its turn this round (flinch only works before that).
var acted := false
## The form (see FighterStats.form_textures) currently shown in battle.
var shown_form := 0
var sprite: AnimatedSprite2D
var status_label: Label

# UI nodes, built and owned by battle.gd.
var portrait: CanvasItem
var view: Control
var button: Button
var name_label: Label
var hp_label: Label
var mp_label: Label
var hp_bar: ProgressBar


func _init(p_stats: FighterStats, p_is_enemy: bool) -> void:
	stats = p_stats
	is_enemy = p_is_enemy
	display_name = stats.display_name
	hp = stats.max_hp
	mp = stats.max_mp


func is_alive() -> bool:
	return hp > 0


## Which form this battler is in, from the share of HP lost (0 for fighters without forms).
func form() -> int:
	var count := stats.form_textures.size()
	if count == 0:
		return 0
	return clampi((stats.max_hp - hp) * count / stats.max_hp, 0, count - 1)


## Its skills plus the moves its forms so far have brought.
func usable_skills() -> Array[Skill]:
	var list: Array[Skill] = stats.skills.duplicate()
	for i in mini(form() + 1, stats.form_skills.size()):
		list.append(stats.form_skills[i])
	return list


## Applies damage (halved while defending) and returns the amount taken.
func take_damage(amount: int, ignore_guard := false) -> int:
	if not ignore_guard:
		var reduction := effect_value("shield")
		if defending or counter_ready or fortified:
			reduction = maxf(reduction, 0.5)
		fortified = false
		amount = ceili(amount * (1.0 - reduction))
	var taken := mini(hp, amount)
	hp -= taken
	changed.emit()
	return taken


## Restores HP up to the maximum and returns the amount actually healed.
func heal(amount: int) -> int:
	var before := hp
	hp = mini(hp + amount, stats.max_hp)
	changed.emit()
	return hp - before


func spend_mp(amount: int) -> void:
	if not stats.infinite_mp:
		mp = maxi(mp - amount, 0)
	changed.emit()


func can_afford(skill: Skill) -> bool:
	return stats.infinite_mp or mp >= skill.mp_cost


func effect_value(key: String) -> float:
	return effects.get(key, {}).get("strength", 0.0)


func effective_stat(stat: String) -> float:
	var multiplier := 1.0
	if stat == "offense":
		multiplier += effect_value("offense_up") - effect_value("offense_down")
	elif stat == "defense":
		multiplier += effect_value("defense_up") - effect_value("defense_down")
	elif stat == "speed":
		multiplier -= effect_value("speed_down")
	return stats.get(stat) * multiplier


## Effects that cancel each other out: gaining one while the other is active removes both.
const OPPOSITES := {"offense_up": "offense_down", "offense_down": "offense_up", "defense_up": "defense_down", "defense_down": "defense_up"}


## Applies skill's effect. Returns the opposite effect it cancelled out ("" if none).
func apply_effect(skill: Skill) -> String:
	var cancelled := ""
	match skill.effect:
		"charge": charged = true
		"counter": counter_ready = true
		"fortify": fortified = true
		"": return ""
		_:
			var opposite: String = OPPOSITES.get(skill.effect, "")
			if effects.has(opposite):
				effects.erase(opposite)
				cancelled = opposite
			else:
				effect_revision += 1
				effects[skill.effect] = {"strength": skill.effect_strength, "turns": skill.effect_turns, "revision": effect_revision}
	changed.emit()
	return cancelled


func begin_turn() -> void:
	defending = false
	counter_ready = false
	turn_effects = effects.duplicate(true)
	changed.emit()


func end_turn() -> int:
	var poison_damage := 0
	if is_alive() and effects.has("poison"):
		poison_damage = take_damage(int(effect_value("poison")), true)
	# Effects applied/refreshed during this turn start counting next turn.
	for key in turn_effects:
		if effects.has(key) and effects[key].revision == turn_effects[key].revision:
			effects[key].turns -= 1
			if effects[key].turns <= 0:
				effects.erase(key)
	changed.emit()
	return poison_damage
