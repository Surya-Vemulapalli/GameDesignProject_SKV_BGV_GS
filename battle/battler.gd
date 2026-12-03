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

# UI nodes, built and owned by battle.gd.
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


## Applies damage (halved while defending) and returns the amount taken.
func take_damage(amount: int) -> int:
	if defending:
		amount = ceili(amount / 2.0)
	hp = maxi(hp - amount, 0)
	changed.emit()
	return amount


## Restores HP up to the maximum and returns the amount actually healed.
func heal(amount: int) -> int:
	var before := hp
	hp = mini(hp + amount, stats.max_hp)
	changed.emit()
	return hp - before


func spend_mp(amount: int) -> void:
	mp = maxi(mp - amount, 0)
	changed.emit()
