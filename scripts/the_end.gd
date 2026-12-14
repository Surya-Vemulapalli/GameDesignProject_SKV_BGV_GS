extends Control
## Continue the blacked-out arena shot through Kelly's goodbye and the final title.

const TITLE_SCENE := "res://scenes/start_screen.tscn"

## Seconds for the standing pose to dissolve into the battlefield sprite.
@export var kelly_fade_time := 5.0
## Seconds before "The End" starts fading in, and how long the fade takes.
@export var delay := 1.0
@export var fade_time := 2.5

var _ready_to_leave := false

@onready var label: Label = $Label


func _ready() -> void:
	label.modulate.a = 0.0
	await get_tree().process_frame
	var reveal := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	reveal.tween_property($Center/Kelly, "modulate:a", 0.0, kelly_fade_time)
	reveal.tween_property($Center/Fallen, "modulate:a", 1.0, kelly_fade_time)
	await DialogueBox.show_lines([["???", "Goodbye Kelly."]])
	if reveal.is_running():
		await reveal.finished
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
