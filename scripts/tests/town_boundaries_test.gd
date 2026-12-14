extends SceneTree

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var state = root.get_node("GameState")
	state.reset()
	change_scene_to_file("res://scenes/Overworld.tscn")
	await create_timer(0.3).timeout
	var space: PhysicsDirectSpaceState2D = current_scene.get_world_2d().direct_space_state
	var buildings := get_nodes_in_group("town_building")
	assert(buildings.size() == 14)  # School, bar, town hall, and 11 houses.
	for body in buildings:
		var size: Vector2 = body.get_child(0).shape.size
		for offset in [Vector2.ZERO, Vector2(-0.45, -0.45), Vector2(0.45, -0.45), Vector2(-0.45, 0.45), Vector2(0.45, 0.45)]:
			var query := PhysicsPointQueryParameters2D.new()
			query.position = body.global_position + offset * size
			var hits: Array = space.intersect_point(query)
			assert(hits.any(func(hit): return hit.collider == body), "Building is solid throughout its footprint")
	var guidance = root.get_node("StoryGuidance")
	state.set_flag("seed_talk_done")
	assert(guidance._goals(current_scene).has("seeds"))
	state.set_flag("market_fight_won")
	assert(guidance._goals(current_scene).has("home"))
	state.set_flag("planting_started")
	assert(guidance._goals(current_scene).size() == 4)
	state.set_flag("planting_done")
	state.set_flag("bar_invited")
	assert(guidance._goals(current_scene).has("bar"))
	var looks = root.get_node("PartyFollowers").LOOKS
	var frames = looks.torchy[0]
	for direction in ["up", "down", "left", "right"]:
		assert(frames.get_frame_count("walk_" + direction) == 4)
		assert(frames.get_animation_loop("walk_" + direction))
		for id in ["laminar", "oozui", "bramble"]:
			var sheet: SpriteFrames = looks[id][0]
			var first := sheet.get_frame_texture("walk_" + direction, 0) as AtlasTexture
			assert(first.atlas.resource_path.ends_with("/" + id + ".png"))
			assert(sheet.get_frame_count("walk_" + direction) == 4)
			assert(first == sheet.get_frame_texture("idle_" + direction, 0))
			assert(first.region.position.y == ["down", "right", "left", "up"].find(direction) * 160)
	assert(frames.get_frame_texture("idle_right", 0).region.position.y == 160)
	assert(frames.get_frame_texture("idle_left", 0).region.position.y == 320)
	var owl: SpriteFrames = looks.crystowl[0]
	for direction in ["down", "up", "right", "left"]:
		var cycle: String = "walk_" + direction
		var start := ["down", "up", "right", "left"].find(direction) * 2
		assert(owl.get_frame_count(cycle) == 2 and owl.get_animation_loop(cycle))
		for i in 2:
			var frame := owl.get_frame_texture(cycle, i) as AtlasTexture
			assert(frame.region.position == Vector2((start + i) % 4, start / 4) * 160)
	print("PASS: building footprints, pre-bar markers, and party walking sprites")
	current_scene.queue_free()
	await create_timer(0.2).timeout
	quit()
