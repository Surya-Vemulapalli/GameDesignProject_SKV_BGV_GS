extends SceneTree

func _initialize() -> void:
	await process_frame
	root.get_node("SoundEffects").muted = true
	var gs = root.get_node("GameState")
	gs.reset()
	change_scene_to_file("res://scenes/Sewer.tscn")
	for i in 10:
		await physics_frame
	var enc = current_scene.get_node("Encounters")
	var p: CharacterBody2D = current_scene.get_node("Player")
	p.global_position = Vector2(560, 559.9)
	for i in 5:
		await physics_frame
	enc.chance_per_step = 1.0
	enc._last_x = p.global_position.x
	enc._walked = 0.0
	enc._since_step = 0.0
	var start_x := p.global_position.x
	var stand := Vector2.ZERO
	Input.action_press("ui_right")
	for i in 300:
		await physics_frame
		if enc._started:
			stand = p.global_position
			break
	Input.action_release("ui_right")
	print("RESULT forced fight started after ", int(stand.x - start_x), " px walked (safe stretch 256 + one 32px step); Kelly frozen=", not p.can_move)
	for i in 20:
		await process_frame
	var b = current_scene
	print("RESULT battle: party=", b.party.map(func(x): return x.display_name), " enemies=", b.enemies.map(func(x): return x.display_name), " can run=", not b.command_buttons[&"run"].disabled)
	change_scene_to_file(gs.return_scene)
	for i in 10:
		await physics_frame
	p = current_scene.get_node("Player")
	enc = current_scene.get_node("Encounters")
	print("RESULT back at ", p.global_position, " (stood at ", stand, "), can move=", p.can_move, ", safe stretch reset=", enc._walked < enc.safe_distance)
	var total := 0.0
	for trial in 4000:
		var steps := 0
		while true:
			steps += 1
			if randf() < 0.028: break
		total += steps * 32.0
	print("RESULT default rate: a fight every ~", int(total / 4000.0), " px on average (screen is 1152)")
	quit()
