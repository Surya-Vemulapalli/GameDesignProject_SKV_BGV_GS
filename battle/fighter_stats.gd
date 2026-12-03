class_name FighterStats
extends Resource
## Base stats for a party member or enemy. Create new fighters as .tres files in res://battle/data/.

@export var display_name := "Fighter"
## Shown in battle for enemies. Party members are shown as status panels and don't need one.
@export var texture: Texture2D
@export var max_hp := 30
@export var max_mp := 0
@export var attack := 5
@export var defense := 3
## Higher speed acts earlier in each round.
@export var speed := 5
@export var skills: Array[Skill] = []
