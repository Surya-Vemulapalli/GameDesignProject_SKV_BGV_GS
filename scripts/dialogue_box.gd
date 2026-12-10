extends CanvasLayer
## Shows dialogue one line at a time at the bottom of the screen. "interact" moves to the next
## line. The player can't move while it's open. Registered as the DialogueBox autoload.
##
## Usage: await DialogueBox.show_lines([["Wife", "Morning!"], ["Kelly", "Morning."]])
## A line can have a third entry, a pose name, passed on through line_started.
## For a question: var picked := await DialogueBox.choose(["", "Plant what?"], ["Carrot", "Wheat"])

signal finished
signal _chosen(index: int)
## Emitted as each line appears. pose is the line's optional third entry ("" if it has none),
## so characters can change pose for that line.
signal line_started(speaker: String, pose: String)

const FONT_PATH := "res://assets/fonts/ShinyPeaberry.fnt"

## How fast each line types out. Pressing "interact" mid-line shows the rest at once.
@export var characters_per_second: float = 40.0
## When the player is lower on screen than this fraction of its height, the box is shown at the
## top of the screen instead of the bottom, so it doesn't cover the people talking.
@export_range(0.0, 1.0) var move_to_top_below := 0.5
## Box height and its gap from the screen edge, in pixels.
@export var box_height: float = 140.0
@export var edge_margin: float = 30.0

var _lines: Array = []
var _index := 0
var _typing: Tween
var _choosing := false

@onready var box: Control = %Box
@onready var name_label: Label = %NameLabel
@onready var text_label: Label = %TextLabel
var choice_row := HBoxContainer.new()


func _ready() -> void:
	hide()
	_apply_font()
	choice_row.add_theme_constant_override("separation", 16)
	choice_row.hide()
	text_label.get_parent().add_child(choice_row)


func is_open() -> bool:
	return visible


## Shows the lines, each a [speaker, text] pair. Returns once the last line is dismissed.
func show_lines(lines: Array) -> void:
	if lines.is_empty():
		return
	_lines = lines
	_index = 0
	_set_player_can_move(false)
	_place_box()
	show()
	_show_current()
	await finished


## Shows the line with a row of options and returns the index picked, or -1 if cancelled
## (Esc / ui_cancel). Options whose index is in disabled can't be picked.
## Left/right moves between options; "interact" (or Enter/Space) picks one.
func choose(line: Array, options: Array, disabled: Array = []) -> int:
	_lines = [line]
	_index = 0
	_set_player_can_move(false)
	_place_box()
	show()
	_show_current()
	_finish_typing()
	var first_enabled: Button = null
	for i in options.size():
		var button := Button.new()
		button.text = options[i]
		button.disabled = i in disabled
		button.pressed.connect(func() -> void: _chosen.emit(i))
		choice_row.add_child(button)
		if first_enabled == null and not button.disabled:
			first_enabled = button
	choice_row.show()
	if first_enabled:
		first_enabled.grab_focus()
	_choosing = true
	var picked: int = await _chosen
	_choosing = false
	SoundEffects.play(&"click")
	for button in choice_row.get_children():
		button.queue_free()
	choice_row.hide()
	hide()
	_set_player_can_move(true)
	return picked


func _unhandled_input(event: InputEvent) -> void:
	if _choosing:
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			_chosen.emit(-1)
		elif event.is_action_pressed("interact"):
			get_viewport().set_input_as_handled()
			var focused := get_viewport().gui_get_focus_owner() as Button
			if focused and focused.get_parent() == choice_row and not focused.disabled:
				focused.pressed.emit()
		return
	if not visible or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
	SoundEffects.play(&"click")
	if _is_typing():
		_finish_typing()
		return
	_index += 1
	if _index < _lines.size():
		_show_current()
	else:
		hide()
		_set_player_can_move(true)
		finished.emit()


func _show_current() -> void:
	var line: Array = _lines[_index]
	name_label.text = line[0]
	name_label.visible = not str(line[0]).is_empty()  # Narration has no speaker.
	text_label.text = line[1]
	line_started.emit(line[0], line[2] if line.size() > 2 else "")
	_type_out()


## Reveals text_label one character at a time.
func _type_out() -> void:
	if _typing:
		_typing.kill()
	var count := text_label.get_total_character_count()
	if characters_per_second <= 0.0 or count == 0:
		text_label.visible_characters = -1
		return
	text_label.visible_characters = 0
	_typing = create_tween()
	_typing.tween_property(text_label, "visible_characters", count, count / characters_per_second)
	_typing.tween_callback(_finish_typing)


func _is_typing() -> bool:
	return _typing != null and _typing.is_running()


func _finish_typing() -> void:
	if _typing:
		_typing.kill()
		_typing = null
	text_label.visible_characters = -1  # Show everything.


## Puts the box along the bottom of the screen, or along the top if the player is low on screen.
func _place_box() -> void:
	var at_top := false
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player:
		var screen_y := player.get_global_transform_with_canvas().origin.y
		at_top = screen_y > get_viewport().get_visible_rect().size.y * move_to_top_below
	if at_top:
		box.anchor_top = 0.0
		box.anchor_bottom = 0.0
		box.offset_top = edge_margin + 20.0
		box.offset_bottom = edge_margin + 20.0 + box_height
	else:
		box.anchor_top = 1.0
		box.anchor_bottom = 1.0
		box.offset_top = -edge_margin - box_height
		box.offset_bottom = -edge_margin


func _set_player_can_move(value: bool) -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player and "can_move" in player:
		player.can_move = value


func _apply_font() -> void:
	var font := FontFile.new()
	if font.load_bitmap_font(FONT_PATH) != OK:
		push_error("Could not load the ShinyPeaberry bitmap font.")
		return
	var box_theme := Theme.new()
	box_theme.default_font = font
	box_theme.default_font_size = 30
	box.theme = box_theme
