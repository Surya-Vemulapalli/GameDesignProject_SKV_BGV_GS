extends Node2D

signal interacted(kind: String)
@export var kind := "note"
var enabled := true

func _ready() -> void:
	add_to_group("interactable")

func can_interact() -> bool:
	return enabled and visible and not DialogueBox.is_open()

func interact() -> void:
	if can_interact():
		interacted.emit(kind)
