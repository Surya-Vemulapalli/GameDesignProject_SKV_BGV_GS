class_name NullRealmWarning
extends CanvasLayer
## The way into the null realm (Chapter 3): the screen goes dark, the warning fades in, holds, then
## fades into the null realm. Start it with NullRealmWarning.play(tree).

const TEXT := "ONCE YOU GO IN, YOU CAN NEVER COME BACK"

## Seconds: fade to black, warning fade-in, hold, warning fade-out, fade into the null realm.
@export var timings := [1.0, 1.4, 2.6, 1.0, 1.4]

var _veil: ColorRect
var _label: Label


static func play(tree: SceneTree) -> void:
	var warning := NullRealmWarning.new()
	tree.root.add_child(warning)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	_veil = ColorRect.new()
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.color = Color(0, 0, 0, 0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_veil)
	_label = Label.new()
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label.text = TEXT
	_label.add_theme_font_override("font", preload("res://assets/fonts/Tiny5.ttf"))
	_label.add_theme_font_size_override("font_size", 44)
	_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.9))
	_label.modulate.a = 0.0
	add_child(_label)
	_run()


func _run() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player:
		player.can_move = false
	var t := create_tween()
	t.tween_property(_veil, "color:a", 1.0, timings[0])
	t.tween_property(_label, "modulate:a", 1.0, timings[1])
	t.tween_interval(timings[2])
	t.tween_property(_label, "modulate:a", 0.0, timings[3])
	await t.finished
	GameState.set_flag(Chapter3Intro.ENTERED_NULL_REALM)
	SceneDoor.travel(get_tree(), Chapter3Intro.NULL_REALM, "FromHouse", "up")
	for i in 3:
		await get_tree().process_frame
	var out := create_tween()
	out.tween_property(_veil, "color:a", 0.0, timings[4])
	await out.finished
	queue_free()
