extends SceneTree


func _initialize() -> void:
	call_deferred("verify")


func verify() -> void:
	root.get_node("GameState").set_flag("bar_torchy_intervention_shown")
	change_scene_to_file("res://scenes/BarTiled.tscn")
	await scene_changed
	await physics_frame
	await process_frame
	var player: CharacterBody2D = current_scene.get_node("Player")
	var wife: Sprite2D = current_scene.get_node("Wife")
	var feet: Vector2 = player.get_node("Feet").global_position - player.global_position
	var start := player.global_transform
	assert(player.test_move(start, Vector2(-80, 0)), "Torchy blocks Kelly")
	assert(not player.test_move(start, Vector2(560, 0)), "Clear path past Dahlia")
	for x in [496, 688, 880, 1072]:
		for y in [148, 276, 404]:
			var approach := start
			approach.origin = Vector2(x, y + 54) - feet
			assert(player.test_move(approach, Vector2(0, -54)), "Table blocks Kelly")
	for x in [400, 592, 784, 976]:
		var aisle := start
		aisle.origin = Vector2(x, 500) - feet
		assert(not player.test_move(aisle, Vector2(0, -420)), "Open aisle")
	# Follow the same right angle along the front of the tables and up an aisle.
	player.position.x = 592
	await process_frame
	player.position.y -= 32
	await process_frame
	assert(wife.position.is_equal_approx(Vector2(560, 515)))
	player.position.y -= 64
	await process_frame
	assert(wife.position.is_equal_approx(Vector2(592, 483)))
	assert(wife.frame == 3)
	print("PASS: bar furniture, Torchy, clear aisles and Dahlia following")
	quit()
