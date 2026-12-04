class_name Npc
extends Node2D
## A character the player can talk to. Attach to the character's Sprite2D or AnimatedSprite2D.
## The player talks to the nearest Npc within its talk_distance by pressing "interact".

## Which character this is; Chapter1Intro picks the dialogue by this id.
@export var npc_id := ""


func _ready() -> void:
	add_to_group("npc")
	if Chapter1Intro.has_left(npc_id):
		queue_free()


func interact() -> void:
	Chapter1Intro.talk_to(self)
