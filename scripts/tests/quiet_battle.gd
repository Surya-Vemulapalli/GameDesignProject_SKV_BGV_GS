## Battle harness: bypass presentation while exercising action resolution.
extends "res://scripts/battle/battle.gd"
func _ready() -> void:
	pass
func _say(_text: String) -> void:
	await get_tree().process_frame
func _float_text(_battler: Battler, _text: String, _color: Color) -> void:
	pass
func _hit_effect(_battler: Battler) -> void:
	pass
func _knock_out(_battler: Battler) -> void:
	await get_tree().process_frame
func _animate_skill(_actor: Battler, _skill: Skill, _targets: Array[Battler]) -> void:
	await get_tree().process_frame
func _sound(_cue: StringName) -> void:
	pass
func _animate_stat_change(_recipient: Battler, _skill: Skill) -> void:
	await get_tree().process_frame
