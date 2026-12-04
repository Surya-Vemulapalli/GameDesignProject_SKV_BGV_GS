extends CanvasLayer
## Root-owned so the overlay survives the switch from battle to Game Over.
const BOOM := preload("res://assets/sprites/battle/elements/boom.png")

func _input(_event: InputEvent) -> void:
	get_viewport().set_input_as_handled()

func play(next_scene: String) -> void:
	layer = 100
	var veil := ColorRect.new()
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.015, 0.01, 0.02, 0)
	add_child(veil)
	var fade := create_tween()
	fade.tween_property(veil, "color:a", 1.0, 1.3)
	var screen := get_viewport().get_visible_rect().size
	for row in range(6):
		for column in range(10):
			var sprite := Sprite2D.new()
			sprite.texture = BOOM
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sprite.position = Vector2((column + randf()) * screen.x / 10, (row + randf()) * screen.y / 6)
			sprite.modulate = Color(0.35, 0.22, 0.28)
			sprite.scale = Vector2.ONE * 0.05
			sprite.rotation = randf_range(-PI, PI)
			sprite.visible = false
			add_child(sprite)
			var size := randf_range(1.2, 3.0) * screen.y / 648.0
			var tween := create_tween()
			tween.tween_interval(randf_range(0.0, 1.0))
			tween.tween_callback(sprite.show)
			tween.tween_property(sprite, "scale", Vector2.ONE * size, randf_range(0.35, 0.6)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tween.parallel().tween_property(sprite, "rotation", sprite.rotation + randf_range(-PI, PI), 0.5)
			tween.tween_interval(randf_range(0.1, 0.3))
			tween.tween_property(sprite, "modulate:a", 0.0, 0.6)
			tween.parallel().tween_property(sprite, "scale", Vector2.ONE * size * randf_range(0.4, 1.5), 0.6)
			tween.parallel().tween_property(sprite, "rotation", sprite.rotation + randf_range(-TAU, TAU), 0.6)
	await get_tree().create_timer(1.4).timeout
	get_tree().change_scene_to_file(next_scene)
	await get_tree().process_frame
	var reveal := create_tween()
	reveal.tween_property(veil, "color:a", 0.0, 1.1)
	await get_tree().create_timer(1.3).timeout
	queue_free()
