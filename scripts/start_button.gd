extends Button


func _ready() -> void:
	pressed.connect(_on_pressed)
	grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if is_visible_in_tree() and event.is_action_pressed("start_game"):
		get_viewport().set_input_as_handled()
		_on_pressed()


func _on_pressed() -> void:
	SaveManager.start_new_game("res://scenes/MasterBedroom.tscn")
