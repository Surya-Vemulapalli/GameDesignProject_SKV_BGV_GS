class_name ChoiceMenu
extends CanvasLayer
## A small pop-up menu that pauses the game, styled like the debug menu.
## pick(): choose one option (returns its index, or -1 if cancelled with Esc / X).
## pick_several(): tick up to max_picks options and confirm (returns the ticked indexes, or null
## if cancelled).

signal done(result: Variant)

const FONT := preload("res://assets/fonts/Tiny5.ttf")

var _boxes: Array[CheckBox] = []
var _max_picks := 0


## Shows title and options; resolves to the chosen index, or -1 if cancelled.
static func pick(tree: SceneTree, title: String, options: Array[String]) -> int:
	var menu := ChoiceMenu.new()
	tree.root.add_child(menu)
	menu._build(title, options, [], 0)
	return await menu.done


## Shows options with checkboxes (ticked ones start ticked); at most max_picks can be ticked.
## Resolves to the ticked indexes, or null if cancelled.
static func pick_several(tree: SceneTree, title: String, options: Array[String], ticked: Array[int], max_picks: int) -> Variant:
	var menu := ChoiceMenu.new()
	tree.root.add_child(menu)
	menu._build(title, options, ticked, max_picks)
	return await menu.done


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 110
	get_tree().paused = true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_finish(null if _max_picks > 0 else -1)


func _finish(result: Variant) -> void:
	get_tree().paused = false
	done.emit(result)
	queue_free()


func _build(title: String, options: Array[String], ticked: Array[int], max_picks: int) -> void:
	_max_picks = max_picks
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.5)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.06, 0.1, 0.97)
	style.set_border_width_all(4)
	style.border_color = Color(0.86, 0.84, 0.9)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(16)
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(420, 0)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var theme := Theme.new()
	theme.default_font = FONT
	theme.default_font_size = 22
	panel.theme = theme
	root.add_child(panel)
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 8)
	panel.add_child(rows)
	var heading := Label.new()
	heading.text = title
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_color_override("font_color", Color(1, 0.82, 0.45))
	rows.add_child(heading)
	var first: Control
	for i in options.size():
		if max_picks > 0:
			var box := CheckBox.new()
			box.text = options[i]
			box.button_pressed = i in ticked
			box.toggled.connect(func(_on: bool) -> void: _update_limits())
			rows.add_child(box)
			_boxes.append(box)
			if first == null:
				first = box
		else:
			var button := Button.new()
			button.text = options[i]
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.pressed.connect(_finish.bind(i))
			rows.add_child(button)
			if first == null:
				first = button
	if max_picks > 0:
		var confirm := Button.new()
		confirm.text = "Done"
		confirm.pressed.connect(func() -> void: _finish(_ticked()))
		rows.add_child(confirm)
		_update_limits()
	var hint := Label.new()
	hint.text = ("Pick up to %d. " % max_picks if max_picks > 0 else "") + "Esc / X to cancel."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(0.7, 0.7, 0.75))
	rows.add_child(hint)
	if first:
		first.grab_focus.call_deferred()


func _ticked() -> Array[int]:
	var result: Array[int] = []
	for i in _boxes.size():
		if _boxes[i].button_pressed:
			result.append(i)
	return result


## Once max_picks are ticked, the rest can't be ticked until one is unticked.
func _update_limits() -> void:
	var full := _ticked().size() >= _max_picks
	for box in _boxes:
		box.disabled = full and not box.button_pressed
