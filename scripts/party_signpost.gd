extends Node2D
## The sign-post at the fork (Chapter 3): interact to choose who travels with Kelly. Kelly is
## always in the party; up to max_companions of Chapter3Intro.COMPANIONS join him.

## How many companions can join Kelly (the battle rules allow four fighters in all).
@export var max_companions: int = 3


func _ready() -> void:
	add_to_group("interactable")


func can_interact() -> bool:
	return visible and not DialogueBox.is_open()


func interact() -> void:
	PartyGuide.open(get_tree(), max_companions)
