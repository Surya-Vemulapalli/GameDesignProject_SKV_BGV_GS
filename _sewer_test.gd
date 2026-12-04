extends SceneTree

const SHOTS := "C:/Users/surya/AppData/Local/Temp/claude/181a00c84fe55e82/5af55821-8e4e-4bab-a382-8868741c6b23/scratchpad/"
var fails := 0


func check(ok: bool, what: String) -> void:
	print("RESULT ", "PASS " if ok else "FAIL ", what)
	if not ok:
		fails += 1


func _scene_name() -> String:
	return current_scene.scene_file_path.get_file().get_basename() if current_scene else "none"


func _wait_for(file: String, frames := 120) -> bool:
	for i in frames:
		await process_frame
		if current_scene and current_scene.scene_file_path.get_file() == file:
			for k in 4:
				await physics_frame
			return true
	return false


func _player() -> CharacterBody2D:
	var enc := current_scene.get_node_or_null("Encounters")
	if enc:
		enc.chance_per_step = 0.0  # Route test only: no random fights.
	return current_scene.get_node("Player")


func _hold(action: String, frames: int) -> void:
	Input.action_press(action)
	for i in frames:
		await physics_frame
	Input.action_release(action)
	await physics_frame


func _tap(action: String) -> void:
	Input.action_press(action)
	await physics_frame
	await physics_frame
	Input.action_release(action)
	await physics_frame


## Walks the player horizontally until x is reached (or frames run out).
func _walk_to_x(x: float, frames := 600) -> void:
	var p := _player()
	var action := "ui_right" if x > p.global_position.x else "ui_left"
	Input.action_press(action)
	for i in frames:
		await physics_frame
		if (action == "ui_right" and p.global_position.x >= x) or (action == "ui_left" and p.global_position.x <= x):
			break
	Input.action_release(action)
	for i in 30:
		await physics_frame


func _initialize() -> void:
	await process_frame
	var music = root.get_node("Music")
	change_scene_to_file("res://scenes/Overworld.tscn")
	await _wait_for("Overworld.tscn")
	current_scene.get_node("Player").global_position = current_scene.get_node("World/Manhole").global_position
	for i in 6:
		await physics_frame
	current_scene.get_node("%YesButton").pressed.emit()
	check(await _wait_for("Sewer.tscn"), "Manhole leads to sewer level 1")
	var music_pos := 0.0
	for level in range(1, 7):
		var p := _player()
		for i in 20:
			await physics_frame
		check(p.is_on_floor() and absf(p.global_position.y - 196.0) < 1.0, "L%d: arrives on the top-left ledge (y=%.1f)" % [level, p.global_position.y])
		if level == 1:
			check(music.current_player() != null and music.current_player().stream.resource_path.ends_with("Pristine_Sewers.mp3"), "Sewer music plays")
		else:
			check(music.current_player() != null and music.current_player().get_playback_position() > music_pos, "L%d: sewer music kept playing (no restart)" % level)
		if music.current_player():
			music_pos = music.current_player().get_playback_position()
		for i in 3:
			await process_frame
		var shot := root.get_texture().get_image()
		if shot:
			shot.save_png(SHOTS + "sewer_level_%d.png" % level)
		# Down the stairs to the walkway, then to the down ladder.
		await _walk_to_x(560)
		check(p.is_on_floor() and absf(p.global_position.y - 560.0) < 2.0, "L%d: walked down the stairs to the walkway (y=%.1f)" % [level, p.global_position.y])
		await _walk_to_x(1056)
		if level < 6:
			await _tap("ui_down")
			var next := "Sewer%d.tscn" % (level + 1)
			check(await _wait_for(next), "L%d: Down at the ladder leads to level %d" % [level, level + 1])
		else:
			await _tap("ui_down")
			for i in 30:
				await process_frame
			check(_scene_name() == "Sewer6", "L6: no ladder down from the deepest level")
	# Climb all the way back up.
	for level in range(6, 0, -1):
		var p := _player()
		if level < 6:
			check(absf(p.global_position.x - 980.0) < 1.0, "Back in L%d next to its down ladder (x=%.0f)" % [level, p.global_position.x])
		await _walk_to_x(40)
		check(p.is_on_floor() and absf(p.global_position.y - 196.0) < 2.0, "L%d: walked up the stairs to the ledge (y=%.1f)" % [level, p.global_position.y])
		await _tap("ui_up")
		var target := "Overworld.tscn" if level == 1 else ("Sewer.tscn" if level == 2 else "Sewer%d.tscn" % (level - 1))
		check(await _wait_for(target), "L%d: Up at the ladder leads to %s" % [level, target])
	var spawn: Node2D = current_scene.get_node("Spawns/FromSewer")
	check(current_scene.get_node("Player").global_position.distance_to(spawn.global_position) < 2.0, "Back up out of the manhole")
	for i in 10:
		await physics_frame
	check(not current_scene.get_node("%EnterPrompt").visible, "Manhole prompt doesn't pop up on arrival")
	print("RESULT SUMMARY: %d failed" % fails)
	quit()
