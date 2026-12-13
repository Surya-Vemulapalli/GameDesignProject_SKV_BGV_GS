extends SceneTree
# Temporary: renders each desert scene whole, fitted to the window. Delete after use.
const OUT := "C:/Users/surya/AppData/Local/Temp/claude/181a00c84fe55e82/5af55821-8e4e-4bab-a382-8868741c6b23/scratchpad/"

func _initialize() -> void:
	await process_frame
	root.size = Vector2i(1152, 648)
	for n in ["Desert1", "Desert2", "Desert3", "Desert4", "Desert5", "Desert6", "DesertBoss"]:
		var scene: Node = load("res://scenes/%s.tscn" % n).instantiate()
		var enc := scene.get_node_or_null("Encounters")
		if enc:
			enc.queue_free()
		scene.get_node("AudioStreamPlayer").queue_free()
		var size: Vector2 = scene.get_node("Player").bounds.size
		root.add_child(scene)
		var cam := Camera2D.new()
		cam.anchor_mode = Camera2D.ANCHOR_MODE_FIXED_TOP_LEFT
		var z := minf(1152.0 / size.x, 648.0 / size.y)
		cam.zoom = Vector2(z, z)
		scene.add_child(cam)
		cam.make_current()
		for i in 8:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img = img.get_region(Rect2i(0, 0, int(size.x * z), int(size.y * z)))
		img.save_png(OUT + "%s.png" % n)
		scene.queue_free()
		await process_frame
	quit()
