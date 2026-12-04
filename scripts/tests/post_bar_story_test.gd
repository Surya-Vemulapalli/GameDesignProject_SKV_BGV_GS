extends SceneTree
## Full post-bar handoff, access gates, note, recruitment, and sewer entry.
var dialogue: Node
var state: Node
var failures := 0

func _initialize() -> void:
	call_deferred("verify")

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func advance_dialogue() -> void:
	if dialogue.is_open():
		dialogue._finish_typing()
		var press := InputEventAction.new()
		press.action = &"interact"
		press.pressed = true
		dialogue._unhandled_input(press)

func wait_for_flag(flag: String, seconds := 12.0) -> void:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000)
	while not state.has_flag(flag) and Time.get_ticks_msec() < deadline:
		advance_dialogue()
		await create_timer(0.05).timeout
	check(state.has_flag(flag), "Reached story flag: " + flag)

func screenshot(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("/tmp/pristine-" + name + ".png")

func verify() -> void:
	state = root.get_node("GameState")
	dialogue = root.get_node("DialogueBox")
	state.reset()
	change_scene_to_file("res://scenes/Overworld.tscn")
	await create_timer(0.4).timeout
	var player = current_scene.get_node("Player")
	var door = current_scene.get_node("World/Doorways/BarDoor")
	door._on_body_entered(player)
	check(dialogue.is_open(), "Bar blocks entry before invitation")
	advance_dialogue()
	var manhole = current_scene.get_node("World/Manhole")
	manhole._on_body_entered(player)
	check(not manhole.prompt.visible, "Sewer prompt locked before recruitment")
	advance_dialogue()
	change_scene_to_file("res://scenes/PostBarStoryTest.tscn")
	await wait_for_flag("school_arrived")
	await create_timer(0.3).timeout
	var town = current_scene.get_node("Chapter1Town")
	while town._busy:
		advance_dialogue()
		await create_timer(0.05).timeout
	player = current_scene.get_node("Player")
	check(town._note.visible, "Note outside school is available")
	check(not state.has_flag("sewer_party_ready"), "School arrival alone does not unlock sewer")
	screenshot("school-arrival")
	# Test actual interaction routing from Kelly to the note.
	player.position = town._note.position + Vector2(0, 40)
	check(player._nearest_npc() == town._note, "Note reachable using standard interaction")
	town._note.interact()
	await wait_for_flag("school_note_read")
	while town._busy:
		advance_dialogue()
		await create_timer(0.05).timeout
	screenshot("bar-recruitment")
	check(town._torchy.visible and town._elementa.visible, "Companions wait outside closed bar")
	current_scene.get_node("World/Doorways/BarDoor")._on_body_entered(player)
	check(dialogue.is_open(), "Bar blocks player after fight")
	advance_dialogue()
	town._torchy.interact()
	await wait_for_flag("recruited_torchy")
	while town._busy:
		advance_dialogue()
		await create_timer(0.05).timeout
	check(not state.has_flag("sewer_party_ready"), "One companion is insufficient")
	town._elementa.interact()
	await wait_for_flag("sewer_party_ready")
	while dialogue.is_open() or town._busy:
		advance_dialogue()
		await create_timer(0.05).timeout
	check(state.party.size() == 3, "Story party is the chapter-one trio")
	await process_frame
	var followers = root.get_node("PartyFollowers")
	check(followers._followers.size() == 2, "Both recruited companions become followers")
	Input.action_press("ui_right")
	await create_timer(0.8).timeout
	Input.action_release("ui_right")
	check(followers._followers.elementa.position.distance_to(player.position) > 10, "Elementa follows behind Kelly")
	check(followers._followers.torchy.position.distance_to(player.position) > 10, "Torchy follows behind Kelly")
	var guidance = root.get_node("StoryGuidance")
	check(guidance._markers.has("sewer") and guidance._markers.sewer.visible, "Current destination has a marker")
	screenshot("followers-and-guidance")
	player.position = current_scene.get_node("World/Manhole").global_position + Vector2(-50, 0)
	await create_timer(0.1).timeout
	check(not guidance._markers.sewer.visible, "Destination marker disappears on arrival")
	manhole = current_scene.get_node("World/Manhole")
	manhole._on_body_entered(player)
	check(manhole.prompt.visible, "Sewer opens only after both recruits")
	manhole._enter_sewer()
	await create_timer(0.3).timeout
	check(current_scene.scene_file_path == "res://scenes/Sewer.tscn", "Sewer entry works")
	print("Post-bar story checks: %d failures" % failures)
	current_scene.queue_free()
	await create_timer(0.2).timeout
	quit(1 if failures else 0)
