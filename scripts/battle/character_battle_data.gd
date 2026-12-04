class_name CharacterBattleData
extends Resource
## Shared character definitions. Keep temporary battle state separate from these assets.
## Load a definition with load("res://assets/battle/characters/kelly.tres").

@export var character_id: StringName
@export var display_name: String
## Elements available for attacks; these do not define defensive weaknesses.
@export var attack_elements: PackedStringArray = []

@export_group("Base Stats")
@export_range(1, 9999, 1) var offense: int = 1
@export_range(1, 9999, 1) var defense: int = 1
@export_range(1, 9999, 1) var speed: int = 1


func get_stat_total() -> int:
	return offense + defense + speed
