extends SceneTree
var failures := 0
var state: Node
var dialogue: Node
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func advance() -> void:
	if dialogue.is_open():
		dialogue._finish_typing()
		var event := InputEventAction.new()
		event.action = "interact"
		event.pressed = true
		dialogue._unhandled_input(event)
func wait_scene(path: String) -> void:
	for i in 400:
		advance()
		await create_timer(0.025).timeout
		if current_scene and current_scene.scene_file_path == path:
			await create_timer(0.1).timeout
			return
	check(false, "Timed out waiting for " + path)
func win() -> void:
	state.complete_battle_victory()
	change_scene_to_file(state.return_scene)
	await create_timer(0.2).timeout
func run() -> void:
	state = root.get_node("GameState")
	dialogue = root.get_node("DialogueBox")
	state.reset()
	state.set_flag("recruited_elementa")
	state.set_flag("recruited_torchy")
	check(load("res://scripts/chapter1_intro.gd").has_left("elementa"), "Recruited Elementa leaves farm")
	change_scene_to_file("res://scenes/Sewer3.tscn")
	await create_timer(0.3).timeout
	var player = get_first_node_in_group("player")
	player.position = Vector2(current_scene.get_node("Story").trigger_x + 30, 560)
	await wait_scene("res://scenes/Battle.tscn")
	check(not state.has_flag("jorgan_sewer_won"), "Starting battle does not count as winning")
	check(state.battle_victory_flag == "jorgan_sewer_won", "Victory flag survives encounter setup")
	check(current_scene.enemies.size() == 4, "Encounter contains Jorgan and three henchmen")
	check(current_scene.enemies[0].stats.resource_path.ends_with("jorgan_sewers.tres"), "Sewer Jorgan stats used")
	await snapshot("battle-" + str(current_scene.enemies.size()))
	await win()
	for i in 100:
		advance()
		await create_timer(0.025).timeout
		if state.has_flag("jorgan_sewer_explained"):
			break
	check(state.has_flag("jorgan_sewer_explained"), "Jorgan explains experiment after victory")
	change_scene_to_file("res://scenes/Sewer6.tscn")
	await create_timer(0.3).timeout
	player = get_first_node_in_group("player")
	var followers = root.get_node("PartyFollowers")
	Input.action_press("ui_right")
	await create_timer(0.8).timeout
	Input.action_release("ui_right")
	for follower in followers._followers.values():
		check(str(follower.animation).ends_with("right"), "Followers remain horizontal on stairs")
	player.position = Vector2(current_scene.get_node("Story").trigger_x + 30, 560)
	await wait_scene("res://scenes/Battle.tscn")
	check(current_scene.enemies.size() == 1 and current_scene.enemies[0].stats.is_boss, "Transformation starts chapter boss")
	check(current_scene.party.size() == 3, "Boss uses chapter-one trio")
	await snapshot("battle-" + str(current_scene.enemies.size()))
	await win()
	await wait_scene("res://scenes/Chapter1Ending.tscn")
	for i in 200:
		advance()
		await create_timer(0.025).timeout
		if state.has_flag("chapter1_complete"):
			break
	check(state.has_flag("chapter1_complete"), "Homecoming ends chapter")
	await create_timer(1.2).timeout
	var titles = current_scene.find_children("*", "Label", true, false)
	check(titles.any(func(label): return label.text == "CHAPTER 1 END"), "Chapter end card displayed")
	await snapshot("chapter-end")
	print("Sewer story checks: %d failures" % failures)
	quit(1 if failures else 0)

func snapshot(label: String) -> void:
	if DisplayServer.get_name() != "headless":
		await create_timer(1.2).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/tmp/pristine-" + label + ".png")
