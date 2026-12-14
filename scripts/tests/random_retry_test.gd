extends SceneTree


func _initialize() -> void:
	call_deferred("verify")


func verify() -> void:
	var state = root.get_node("GameState")
	root.get_node("SoundEffects").muted = true
	for room in [["Sewer2", "FromAbove"], ["Jungle2", "FromEast"]]:
		var path := "res://scenes/%s.tscn" % room[0]
		load("res://scripts/scene_door.gd").travel(self, path, room[1])
		await scene_changed
		var start: Vector2 = current_scene.get_node("Spawns/" + room[1]).global_position
		var player = current_scene.get_node("Player")
		assert(player.global_position == start)
		await physics_frame
		await process_frame
		player.global_position += Vector2(80, 0)
		current_scene.get_node("Encounters")._start_encounter()
		await scene_changed
		assert(current_scene.scene_file_path == state.BATTLE_SCENE)
		change_scene_to_file("res://scenes/GameOver.tscn")
		await scene_changed
		current_scene.get_node("Center/Menu/TryAgain").pressed.emit()
		await scene_changed
		assert(current_scene.scene_file_path == path)
		assert(current_scene.get_node("Player").global_position == start)
		assert(state.retry_enemies.is_empty() and state.pending_enemies.is_empty())
		await physics_frame
		await process_frame
	print("PASS: random encounter retries return to sewer and field entrances.")
	quit()
