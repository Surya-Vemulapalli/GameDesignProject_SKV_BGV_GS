extends SceneTree
func _initialize() -> void:
	call_deferred("verify")
func verify() -> void:
	root.get_node("SoundEffects").muted = true
	change_scene_to_file("res://scenes/Battle.tscn")
	await create_timer(1.3).timeout
	var battle = current_scene
	assert(battle.party.size() == 3)
	for i in range(3):
		battle._on_pick(&"defend")
		await process_frame
	for member in battle.party:
		member.hp = 0
		member.changed.emit()
	await create_timer(1.65).timeout
	# Only the defeat transition; autoloads like PauseMenu and DialogueBox are CanvasLayers too.
	var transition_script := load("res://scripts/battle/defeat_transition.gd")
	var overlays := root.get_children().filter(func(n): return n is CanvasLayer and n.get_script() == transition_script)
	assert(overlays.size() == 1)
	assert(overlays[0].get_children().any(func(n): return n is Sprite2D and not is_zero_approx(n.rotation)))
	await create_timer(2.0).timeout
	assert(current_scene.scene_file_path == "res://scenes/GameOver.tscn")
	assert(current_scene.get_node("Music").playing)
	assert(current_scene.get_node("Music").stream.loop)
	current_scene.get_node("Center/Menu/TryAgain").pressed.emit()
	await create_timer(1.3).timeout
	assert(current_scene.scene_file_path == "res://scenes/Battle.tscn")
	assert(current_scene.party.map(func(b): return b.display_name) == ["Kelly", "Elementa", "Torchy"])
	assert(current_scene.party.all(func(b): return b.hp == 300 and b.mp == 40 and b.effects.is_empty()))
	assert(current_scene.enemies[0].hp == 1500)
	assert(not current_scene._can_retreat)
	assert(current_scene.music_player.stream == current_scene.boss_music)
	change_scene_to_file("res://scenes/GameOver.tscn")
	await process_frame
	await process_frame
	current_scene.get_node("Center/Menu/ReturnToMenu").pressed.emit()
	await process_frame
	await process_frame
	assert(current_scene.scene_file_path == "res://scenes/start_screen.tscn")
	assert(root.get_node("GameState").retry_enemies.is_empty())
	print("PASS: party wipe transition, looping Game Over music, fresh encounter retry, and return to menu.")
	current_scene.queue_free()
	await create_timer(0.2).timeout
	quit()
