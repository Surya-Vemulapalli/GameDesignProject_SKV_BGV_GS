extends Sprite2D

func _ready() -> void:
	set_process_input(true)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var local_mouse := to_local(get_global_mouse_position())
		var sprite_rect := Rect2(-get_rect().size / 2.0, get_rect().size)
		if sprite_rect.has_point(local_mouse):
			_enter_sewer()

func _enter_sewer() -> void:
	get_tree().change_scene_to_file("res://scenes/Sewer.tscn")
