extends Control

const FONT_PATH := "res://assets/fonts/ShinyPeaberry.fnt"

@onready var buttons: Control = $CenterContainer
@onready var continue_button: Button = %ContinueButton
@onready var save_slots: SaveSlots = %SaveSlots


func _ready() -> void:
	_apply_font()
	continue_button.disabled = not SaveManager.has_any_save()
	continue_button.pressed.connect(_on_continue_pressed)
	save_slots.slot_chosen.connect(_on_slot_chosen)
	save_slots.closed.connect(_on_slots_closed)
	if not continue_button.disabled:
		continue_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F6:
		get_viewport().set_input_as_handled()
		GameState.set_flag("chapter1_complete")
		GameState.set_flag(Chapter1Intro.SEED_TALK_DONE)
		get_tree().change_scene_to_file("res://scenes/Chapter1Ending.tscn")


func _apply_font() -> void:
	var shiny_font := FontFile.new()
	var error := shiny_font.load_bitmap_font(FONT_PATH)
	if error != OK:
		push_error("Could not load the ShinyPeaberry bitmap font.")
		return
	var title_theme := Theme.new()
	title_theme.default_font = shiny_font
	title_theme.default_font_size = 30
	theme = title_theme


func _on_continue_pressed() -> void:
	buttons.hide()
	save_slots.open(SaveSlots.Mode.LOAD)


func _on_slot_chosen(slot: int) -> void:
	SaveManager.load_game(slot)


func _on_slots_closed() -> void:
	buttons.show()
	continue_button.grab_focus()
