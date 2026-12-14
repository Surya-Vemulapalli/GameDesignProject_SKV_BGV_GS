extends CanvasLayer
## Captures the overworld, then scatters its pixels over the incoming battle.

@export_range(16, 96) var tile_size := 48
@export_range(0.3, 2.0) var shatter_duration := 0.85


func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()


## overworld_music may be null when nothing is playing.
func play(next_scene: String, overworld_music: AudioStreamPlayer) -> void:
	layer = 100
	var image: Image = null
	# Headless runs (tests) never draw a frame, so there's nothing to capture.
	if DisplayServer.get_name() != "headless":
		# Capture before adding any overlay; preserve the actual rendered overworld.
		await RenderingServer.frame_post_draw
		image = get_viewport().get_texture().get_image()
	if image == null or image.is_empty():
		# Nothing to capture (e.g. a headless run): just open the scene.
		if overworld_music:
			overworld_music.stop()
		get_tree().change_scene_to_file(next_scene)
		queue_free()
		return
	var snapshot := ImageTexture.create_from_image(image)
	var screen := get_viewport().get_visible_rect().size
	var frozen := TextureRect.new()
	# The capture is in physical pixels, while the canvas uses logical units.
	frozen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frozen.texture = snapshot
	frozen.size = screen
	frozen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(frozen)
	var fade := create_tween()
	if overworld_music:
		fade.tween_property(overworld_music, "volume_db", -50.0, 0.22)
	fade.parallel().tween_property(frozen, "modulate", Color(1.5, 1.5, 1.5), 0.08)
	fade.tween_property(frozen, "modulate", Color.WHITE, 0.08)
	await fade.finished
	if overworld_music:
		overworld_music.stop()
	var pieces: Array[Sprite2D] = []
	for y in range(0, int(screen.y), tile_size):
		for x in range(0, int(screen.x), tile_size):
			var piece := Sprite2D.new()
			var region := Rect2(x, y, minf(tile_size, screen.x - x), minf(tile_size, screen.y - y))
			piece.texture = snapshot
			piece.region_enabled = true
			piece.region_rect = Rect2(region.position * snapshot.get_size() / screen, region.size * snapshot.get_size() / screen)
			piece.scale = screen / snapshot.get_size()
			piece.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			piece.position = region.get_center()
			add_child(piece)
			pieces.append(piece)
	var error := get_tree().change_scene_to_file(next_scene)
	if error != OK:
		push_error("Could not open battle scene: %s" % next_scene)
		queue_free()
		return
	await get_tree().process_frame
	frozen.hide()
	var burst := create_tween().set_parallel(true)
	for piece in pieces:
		var offset := piece.position - screen * 0.5
		var direction := offset.normalized().rotated(randf_range(-0.3, 0.3))
		var destination := piece.position + direction * randf_range(260.0, 700.0) + Vector2(0, 100)
		burst.tween_property(piece, "position", destination, shatter_duration).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		burst.tween_property(piece, "rotation", randf_range(-1.4, 1.4), shatter_duration)
		burst.tween_property(piece, "scale", piece.scale * 0.1, shatter_duration)
		burst.tween_property(piece, "modulate:a", 0.0, shatter_duration * 0.65).set_delay(shatter_duration * 0.35)
	await burst.finished
	queue_free()
