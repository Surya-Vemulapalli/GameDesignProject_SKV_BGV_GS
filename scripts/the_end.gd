extends Control
## The End screen after Kelly fades away (Chapter 3's ending). "The End" fades in on black; any
## confirm press then returns to the title screen.
## TODO: Kelly's dead body (the story's final image) once its art exists.

const TITLE_SCENE := "res://scenes/start_screen.tscn"

## Seconds before "The End" starts fading in, and how long the fade takes.
@export var delay := 1.0
@export var fade_time := 2.5

var _ready_to_leave := false

@onready var label: Label = $Label


func _ready() -> void:
	label.modulate.a = 0.0
	await get_tree().create_timer(delay).timeout
	var fade := create_tween()
	fade.tween_property(label, "modulate:a", 1.0, fade_time)
	await fade.finished
	await get_tree().create_timer(1.0).timeout
	_ready_to_leave = true


func _unhandled_input(event: InputEvent) -> void:
	if _ready_to_leave and (event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")):
		_ready_to_leave = false
		GameState.clear_retry()
		get_tree().change_scene_to_file(TITLE_SCENE)
