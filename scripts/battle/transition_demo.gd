extends Control
## Mock sewer overworld used only to preview the pixel-shatter transition.

const TRANSITION := preload("res://scripts/battle/pixel_shatter_transition.gd")
const KELLY := preload("res://assets/sprites/battle/kelly.png")
const RAT := preload("res://assets/sprites/battle/sewer_rat.png")
var _starting := false


func _ready() -> void:
	$Start.pressed.connect(_start)
	$Start.grab_focus()
	resized.connect(queue_redraw)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("18272b"))
	# Stone walkway, brick walls, and a sewer channel: intentionally simple mockup.
	for row in range(0, int(size.y), 48):
		for column in range(-48, int(size.x), 96):
			var offset := 24 if (row / 48) % 2 else 0
			draw_rect(Rect2(column + offset + 2, row + 2, 92, 44), Color("26383c"))
	draw_rect(Rect2(0, size.y * 0.42, size.x, 160), Color("56615d"))
	draw_rect(Rect2(0, size.y * 0.42 + 168, size.x, 100), Color("193e3c"))
	for column in range(0, int(size.x), 64):
		draw_rect(Rect2(column, size.y * 0.42 + 192, 30, 3), Color("31635a"))
	draw_texture_rect(KELLY, Rect2(size * Vector2(0.36, 0.42), Vector2(100, 100)), false)
	draw_texture_rect(RAT, Rect2(size * Vector2(0.66, 0.42), Vector2(100, 100)), false)


func _start() -> void:
	if _starting:
		return
	_starting = true
	$Start.disabled = true
	$Start.hide()
	$Title.hide()
	GameState.pending_enemies.clear()
	GameState.pending_party.clear()
	GameState.return_scene = scene_file_path
	var transition := TRANSITION.new()
	get_tree().root.add_child(transition)
	transition.play("res://scenes/SewerBattleTest.tscn", $SewerMusic)
