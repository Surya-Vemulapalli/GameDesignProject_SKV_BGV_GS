class_name SaveSlots
extends PanelContainer
## Lists the save slots. Used by the pause menu (SAVE) and the title screen (LOAD).
## In SAVE mode, picking a slot that holds another game's save asks for confirmation first.
## In LOAD mode, empty slots can't be picked.

signal slot_chosen(slot: int)
signal closed

enum Mode { SAVE, LOAD }

@onready var title_label: Label = %Title
@onready var slot_list: VBoxContainer = %SlotList
@onready var back_button: Button = %BackButton
@onready var confirm_box: VBoxContainer = %ConfirmBox
@onready var confirm_label: Label = %ConfirmLabel
@onready var overwrite_button: Button = %OverwriteButton
@onready var cancel_button: Button = %CancelButton

var mode := Mode.LOAD
var _pending_slot := 1


func _ready() -> void:
	hide()
	back_button.pressed.connect(close)
	overwrite_button.pressed.connect(_on_overwrite_pressed)
	cancel_button.pressed.connect(func() -> void: _show_list(_pending_slot))


func open(new_mode: Mode) -> void:
	mode = new_mode
	show()
	_show_list(SaveManager.active_slot if SaveManager.active_slot > 0 else 1)


func close() -> void:
	hide()
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if confirm_box.visible:
		_show_list(_pending_slot)
	else:
		close()


func _show_list(focus_slot: int) -> void:
	confirm_box.hide()
	title_label.text = "Save to which slot?" if mode == Mode.SAVE else "Load which save?"
	title_label.show()
	slot_list.show()
	back_button.show()

	for child in slot_list.get_children():
		slot_list.remove_child(child)
		child.queue_free()
	var focus_target: Control = back_button
	for slot in range(1, SaveManager.SLOT_COUNT + 1):
		var button := Button.new()
		button.text = _describe(slot)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = mode == Mode.LOAD and not SaveManager.has_save(slot)
		button.pressed.connect(_on_slot_pressed.bind(slot))
		slot_list.add_child(button)
		if not button.disabled and (focus_target == back_button or slot == focus_slot):
			focus_target = button
	focus_target.grab_focus()


func _describe(slot: int) -> String:
	var data := SaveManager.read_slot(slot)
	if data.is_empty():
		return "Slot %d    Empty" % slot
	return "Slot %d    %s    %s" % [slot, SaveManager.location_name(data.scene), data.get("saved_at", "")]


func _on_slot_pressed(slot: int) -> void:
	if mode == Mode.SAVE and SaveManager.would_overwrite_other_game(slot):
		_pending_slot = slot
		title_label.hide()
		slot_list.hide()
		back_button.hide()
		confirm_label.text = "Slot %d has a save from another game.\nOverwrite it? That save will be lost." % slot
		confirm_box.show()
		cancel_button.grab_focus()
		return
	slot_chosen.emit(slot)


func _on_overwrite_pressed() -> void:
	slot_chosen.emit(_pending_slot)
