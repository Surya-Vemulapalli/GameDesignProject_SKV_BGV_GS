class_name FighterStats
extends Resource
## Shared definitions for party members and enemies under res://assets/battle/.
## Battler holds temporary HP, MP, and defending state separately.

@export var character_id: StringName
## Available attack elements, not defensive weaknesses or damage multipliers.
@export var attack_elements: PackedStringArray = []
@export var display_name := "Fighter"
## Sprite shown on the battlefield.
@export var texture: Texture2D
@export var animations: SpriteFrames
## Flip right-facing source art toward the opposing side; applies only in battle.
@export var battle_flip_h := false
## False leaves the final defeat frame visible on the battlefield.
@export var hide_on_defeat := true
@export var infinite_mp := false
## Selects boss music for encounters containing this fighter.
@export var is_boss := false
## The party can't run from encounters containing this fighter (bosses never allow it either).
@export var blocks_retreat := false
@export var max_hp := 30
@export var max_mp := 0
@export_range(1, 9999, 1) var offense: int = 5
@export_range(1, 9999, 1) var defense: int = 3
## Higher speed acts earlier in each round.
@export_range(1, 9999, 1) var speed: int = 5
@export var skills: Array[Skill] = []


func get_stat_total() -> int:
	return offense + defense + speed
