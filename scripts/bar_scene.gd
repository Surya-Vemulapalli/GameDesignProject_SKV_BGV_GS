extends Node2D


func _ready() -> void:
	await get_tree().create_timer(2.0).timeout
	await DialogueBox.show_lines(Chapter1Intro.LINES["bar_confrontation"])
