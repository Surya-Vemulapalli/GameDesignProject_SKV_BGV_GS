extends CanvasLayer
## Shows dialogue one line at a time at the bottom of the screen. "interact" moves to the next
## line. The player can't move while it's open. Registered as the DialogueBox autoload.
##
## Usage: await DialogueBox.show_lines([["Wife", "Morning!"], ["Kelly", "Morning."]])

signal finished

const FONT_PATH := "res://assets/fonts/ShinyPeaberry.fnt"

var _lines: Array = []
var _index := 0

@onready var box: Control = %Box
@onready var name_label: Label = %NameLabel
@onready var text_label: Label = %TextLabel


func _ready() -> void:
	hide()
	_apply_font()


func is_open() -> bool:
	return visible


## Shows the lines, each a [speaker, text] pair. Returns once the last line is dismissed.
func show_lines(lines: Array) -> void:
	if lines.is_empty():
		return
	_lines = lines
	_index = 0
	_set_player_can_move(false)
	show()
	_show_current()
	await finished


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_action_pressed("interact"):
		return
	get_viewport().set_input_as_handled()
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
	text_label.text = line[1]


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
