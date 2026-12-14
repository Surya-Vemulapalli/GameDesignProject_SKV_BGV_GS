class_name PartyGuide
extends Control
## Shared comparison panel. Only the Crossroads signpost passes a companion limit.
signal closed

const FONT := preload("res://assets/fonts/Tiny5.ttf")
const GOLD := Color("ffda83")
const TEXT := Color("f6f3ec")
const MUTED := Color("acbad4")
const RATINGS := [Color("ff8e90"), GOLD, Color("7aebbd")]
const STATS := ["Offense", "Defense", "Speed"]
const ROW := 42
const PANEL := Vector2(864, 504)

var members: Array[FighterStats] = []
var selected: Array[FighterStats] = []
var limit := 0
var cursor := 0
var preview := 0
var _paused_before := false
var _hint := ""


static func open(tree: SceneTree, companion_limit := 0) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 110
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var guide := PartyGuide.new()
	guide.limit = companion_limit
	guide._paused_before = tree.paused
	tree.root.add_child(layer)
	layer.add_child(guide)
	tree.paused = true
	await guide.closed
	tree.paused = guide._paused_before
	layer.queue_free()


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	members.append(Chapter3Intro.KELLY)
	for member in Chapter3Intro.COMPANIONS if limit else GameState.party:
		if member in Chapter3Intro.COMPANIONS and member not in members:
			members.append(member)
	for member in members:
		if member != Chapter3Intro.KELLY and member in GameState.party:
			selected.append(member)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)


func _origin() -> Vector2:
	return ((size - PANEL) / 2).floor()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		closed.emit()
		return
	if event is InputEventMouse:
		var point: Vector2 = event.position - _origin()
		var index := -1
		if Rect2(24, 100, 472, members.size() * ROW).has_point(point):
			index = int((point.y - 100) / ROW)
		elif Rect2(672, 436, 168, 44).has_point(point):
			index = members.size()
		if index < 0:
			return
		_focus_row(index)
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			get_viewport().set_input_as_handled()
			_activate()
		return
	if event.is_action_pressed("ui_up", true) or event.is_action_pressed("ui_down", true):
		var step := 1 if event.is_action_pressed("ui_down", true) else -1
		_focus_row(posmod(cursor + step, members.size() + 1))
	elif event.is_action_pressed("ui_accept"):
		_activate()
	else:
		return
	get_viewport().set_input_as_handled()


func _focus_row(index: int) -> void:
	if index == cursor:
		return
	cursor = index
	if cursor < members.size():
		preview = cursor
	_hint = ""
	SoundEffects.play(&"ui_move")
	queue_redraw()


func _activate() -> void:
	if cursor == members.size():
		if limit:
			GameState.party.assign([Chapter3Intro.KELLY])
			GameState.party.append_array(selected)
		closed.emit()
		return
	if not limit:
		return
	var member := members[cursor]
	if cursor == 0:
		_hint = "Kelly always leads the party."
	elif member in selected:
		selected.erase(member)
	elif selected.size() < limit:
		selected.append(member)
	else:
		_hint = "Remove a companion to make room."
	SoundEffects.play(&"ui_confirm" if _hint.is_empty() else &"ui_denied")
	queue_redraw()


func _label(text: String, x: int, y: int, color := TEXT, pixels := 22, width := -1) -> void:
	var align := HORIZONTAL_ALIGNMENT_CENTER if width > 0 else HORIZONTAL_ALIGNMENT_LEFT
	draw_string(FONT, Vector2(x, y), text, align, width, pixels, color)


func _rating(value: int) -> int:
	# Party stat bands: low 45-57, average 72-80, high 95-105.
	return 0 if value < 65 else (2 if value >= 90 else 1)


func _indicator(x: int, y: int, rating: int) -> void:
	var color: Color = RATINGS[rating]
	if rating == 1:
		draw_rect(Rect2(x - 8, y - 2, 16, 4), color)
		return
	var sign_y := 1 if rating == 2 else -1
	draw_rect(Rect2(x - 2, y - 8, 4, 18), color)
	for i in 3:
		draw_rect(Rect2(x - 2 - i * 4, y + sign_y * (i * 4 - 8) - 2, 4 + i * 8, 4), color)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.08, 0.72))
	draw_set_transform(_origin())
	draw_rect(Rect2(Vector2.ZERO, PANEL), Color("13172a"))
	draw_rect(Rect2(Vector2.ZERO, PANEL), Color("8394b7"), false, 3)
	_label("Choose your party" if limit else "Current party", 28, 43, GOLD, 32)
	if limit:
		_label("%d / %d companions" % [selected.size(), limit], 566, 41, TEXT, 22, 274)
	_label("Member", 34, 85, MUTED)
	for j in 3:
		_label(STATS[j], 204 + 96 * j, 85, MUTED, 20, 96)
	for i in members.size():
		var y := 100 + ROW * i
		var member := members[i]
		var active := i == 0 or member in selected
		draw_rect(Rect2(24, y, 472, ROW - 2), Color("344367") if cursor == i else Color("1c233a"))
		if cursor == i:
			draw_rect(Rect2(24, y, 4, ROW - 2), GOLD)
		if limit:
			draw_rect(Rect2(40, y + 12, 16, 16), GOLD if i == 0 else MUTED, false, 2)
			if active:
				draw_rect(Rect2(44, y + 16, 8, 8), GOLD if i == 0 else TEXT)
		_label(member.display_name, 68 if limit else 38, y + 28, TEXT if active else MUTED, 24)
		for j in 3:
			_indicator(252 + j * 96, y + 20, _rating(member.get(STATS[j].to_lower())))
	for j in 3:
		_indicator(43 + j * 147, 415, j)
		_label(["Low", "Average", "High"][j], 61 + j * 147, 422, MUTED, 19)
	_draw_details(members[preview])
	var hint := "Z / A  Select     X / B  Cancel" if limit else "Up / Down  Inspect     X / B  Back"
	_label(hint if _hint.is_empty() else _hint, 30, 466, MUTED if _hint.is_empty() else GOLD)
	var done := cursor == members.size()
	draw_rect(Rect2(672, 436, 168, 44), GOLD if done else Color("344367"))
	_label("Done" if limit else "Back", 672, 466, Color("13172a") if done else TEXT, 24, 168)


func _draw_details(member: FighterStats) -> void:
	draw_rect(Rect2(516, 65, 324, 354), Color("202842"))
	_label(member.display_name, 516, 102, TEXT, 30, 324)
	var portrait := member.texture
	if member.animations:
		portrait = member.animations.get_frame_texture("idle", 0)
	if portrait:
		var extent := portrait.get_size()
		extent *= 96.0 / maxf(extent.x, extent.y)
		draw_texture_rect(portrait, Rect2(Vector2(678, 159) - extent / 2, extent), false)
	var element := member.defense_element().capitalize()
	_label("All elements  /  Neutral defense" if member.character_id == &"elementa" else element, 516, 230, GOLD, 19, 324)
	for i in 3:
		var value: int = member.get(STATS[i].to_lower())
		var y := 263 + 55 * i
		var tint: Color = RATINGS[_rating(value)]
		_label(STATS[i], 538, y)
		_label(str(value), 766, y, tint, 22, 54)
		draw_rect(Rect2(538, y + 9, 280, 12), Color("101629"))
		draw_rect(Rect2(538, y + 9, roundf(280.0 * value / 105.0), 12), tint)
		for tick in range(1, 10):
			draw_rect(Rect2(538 + tick * 28, y + 9, 2, 12), Color("202842"))
