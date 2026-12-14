extends CanvasLayer
## Pause menu (X key / controller X button) with Save, Party, Resume and Quit to Title.
## Pressing X again or Esc (ui_cancel) closes it.
## Registered as the PauseMenu autoload; it can't be opened on the title screen.

const TITLE_SCENE := "res://scenes/start_screen.tscn"
const FONT: FontFile = preload("res://assets/fonts/ShinyPeaberry.fnt")

@onready var root_control: Control = $Root
@onready var menu: Control = %Menu
@onready var save_button: Button = %SaveButton
@onready var resume_button: Button = %ResumeButton
@onready var quit_button: Button = %QuitButton
@onready var message_label: Label = %MessageLabel
@onready var save_slots: SaveSlots = %SaveSlots


func _ready() -> void:
	hide()
	save_button.pressed.connect(_on_save_pressed)
	%PartyButton.pressed.connect(_on_party_pressed)
	resume_button.pressed.connect(close)
	quit_button.pressed.connect(_on_quit_pressed)
	save_slots.slot_chosen.connect(_on_slot_chosen)
	save_slots.closed.connect(_show_menu)
	_apply_font()


func _unhandled_input(event: InputEvent) -> void:
	if save_slots.visible:
		return  # The slot list handles its own back button.
	if visible and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
		return
	if not event.is_action_pressed("pause"):
		return
	if visible:
		close()
	elif _can_pause():
		open()
	else:
		return
	get_viewport().set_input_as_handled()


func open() -> void:
	show()
	get_tree().paused = true
	message_label.text = ""
	_show_menu()


func close() -> void:
	save_slots.hide()
	hide()
	get_tree().paused = false


func _can_pause() -> bool:
	var scene := get_tree().current_scene
	return scene != null and scene.scene_file_path != TITLE_SCENE and scene.get_script() != preload("res://scripts/battle/battle.gd")


func _show_menu() -> void:
	menu.show()
	save_button.disabled = not SaveManager.can_save()
	if save_button.disabled:
		resume_button.grab_focus()
	else:
		save_button.grab_focus()


func _on_party_pressed() -> void:
	menu.hide()
	await PartyGuide.open(get_tree())
	menu.show()
	%PartyButton.grab_focus()


func _on_save_pressed() -> void:
	menu.hide()
	message_label.text = ""
	save_slots.open(SaveSlots.Mode.SAVE)


func _on_slot_chosen(slot: int) -> void:
	save_slots.hide()
	if SaveManager.save_game(slot):
		message_label.text = "Saved to Slot %d." % slot
	else:
		message_label.text = "Could not save."
	_show_menu()


func _on_quit_pressed() -> void:
	close()
	get_tree().change_scene_to_file(TITLE_SCENE)


func _apply_font() -> void:
	var menu_theme := Theme.new()
	menu_theme.default_font = FONT
	menu_theme.default_font_size = 30
	root_control.theme = menu_theme
