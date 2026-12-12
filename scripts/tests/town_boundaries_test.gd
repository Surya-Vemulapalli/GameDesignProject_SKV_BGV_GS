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
	assert(buildings.size() == 11)  # School, bar, and 9 houses.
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
	var frames = load("res://assets/sprites/torchy_bar_frames.tres")
	for direction in ["up", "down", "left", "right"]:
		assert(frames.get_frame_count("walk_" + direction) == 4)
		assert(frames.get_animation_loop("walk_" + direction))
	print("PASS: all building footprints, pre-bar destination markers, and Torchy's four walking cycles")
	current_scene.queue_free()
	await create_timer(0.2).timeout
	quit()
