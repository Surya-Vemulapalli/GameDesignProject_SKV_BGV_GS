extends SceneTree

func _initialize() -> void:
	await process_frame
	root.get_node("SoundEffects").muted = true
	var gs = root.get_node("GameState")
	gs.reset()
	change_scene_to_file("res://scenes/Sewer3.tscn")
	for i in 10:
		await physics_frame
	var enc = current_scene.get_node("Encounters")
	var p: CharacterBody2D = current_scene.get_node("Player")
	print("RESULT defaults: chance/step=", enc.chance_per_step, " step=", enc.step_length, "px safe=", enc.safe_distance, "px pool=", enc.enemy_pool.map(func(s): return s.display_name), " party=", enc.party.map(func(s): return s.display_name))
	print("RESULT expected fight every ~", int(enc.step_length / enc.chance_per_step), " px walked (screen is 1152)")
	# Falling/arriving and the safe stretch: force 100% chance, walk 200px -> nothing yet.
	enc.chance_per_step = 1.0
	p.global_position = Vector2(560, 559.9)
	for i in 5:
		await physics_frame
	enc._last_x = p.global_position.x
	enc._walked = 0.0
	var start_x := p.global_position.x
	Input.action_press("ui_right")
	while p.global_position.x < start_x + 200:
		await physics_frame
	print("RESULT after 200px (inside safe stretch): fight started=", enc._started)
	var stand := Vector2.ZERO
	for i in 120:
		await physics_frame
		if enc._started:
			stand = p.global_position
			break
	Input.action_release("ui_right")
	print("RESULT fight started after ~", int(stand.x - start_x), " px walked; Kelly frozen=", not p.can_move)
	for i in 20:
		await process_frame
	var b = current_scene
	print("RESULT battle: scene=", b.name, " party=", b.party.map(func(x): return x.display_name), " enemies=", b.enemies.map(func(x): return x.display_name), " run allowed=", not b.command_buttons[&"run"].disabled)
	# Several draws to check group sizes / types.
	var sizes := {}
	var kinds := {}
	for k in 200:
		var e: Array = []
		for i in randi_range(enc.min_enemies, enc.max_enemies):
			e.append(enc.enemy_pool.pick_random().display_name)
		sizes[e.size()] = true
		for name in e:
			kinds[name] = true
	print("RESULT group sizes seen=", sizes.keys(), " kinds seen=", kinds.keys())
	# Back from the fight: same spot, safe stretch again.
	change_scene_to_file(gs.return_scene)
	for i in 10:
		await physics_frame
	p = current_scene.get_node("Player")
	enc = current_scene.get_node("Encounters")
	print("RESULT back in ", current_scene.scene_file_path.get_file(), " at ", p.global_position, " (stood at ", stand, ") can_move=", p.can_move, " started=", enc._started)
	quit()
