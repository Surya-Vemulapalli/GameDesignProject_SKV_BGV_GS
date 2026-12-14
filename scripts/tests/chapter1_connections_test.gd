extends SceneTree
## Exercises the real dialogue/scene handoffs; combat wins are simulated, not balance-tested.
var state: Node
var dialogue: Node
var intro: GDScript
var failures := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, text: String) -> void:
	if not ok:
		failures += 1
		push_error(text)
func advance() -> void:
	if dialogue.is_open():
		dialogue._finish_typing()
		var event := InputEventAction.new()
		event.action = "interact"
		event.pressed = true
		dialogue._unhandled_input(event)
func until(condition: Callable, message: String) -> void:
	for i in 500:
		advance()
		await create_timer(0.025).timeout
		if condition.call():
			return
	check(false, message)
func enter(path: String) -> void:
	change_scene_to_file("res://scenes/" + path + ".tscn")
	await create_timer(0.2).timeout
func npc(id: String) -> Node:
	for actor in get_nodes_in_group("npc"):
		if actor.npc_id == id:
			return actor
	return null
func talk(id: String) -> void:
	check(npc(id) != null, "NPC exists: " + id)
	npc(id).interact()
	await until(func(): return not dialogue.is_open(), "Dialogue completes: " + id)
func win() -> void:
	state.complete_battle_victory()
	change_scene_to_file(state.return_scene)
	await create_timer(0.2).timeout
func run() -> void:
	state = root.get_node("GameState")
	dialogue = root.get_node("DialogueBox")
	intro = load("res://scripts/chapter1_intro.gd")
	state.reset()
	await enter("MasterBedroom")
	check(not state.has_flag("seed_talk_done"), "New game begins before errands")
	await enter("HouseUpstairs")
	await talk("wife")
	await enter("House")
	await talk("son")
	await talk("daughter")
	await enter("Overworld")
	await talk("elementa")
	check(intro.is_ready_for_seed_talk(), "All family conversations unlock errand")
	await enter("HouseUpstairs")
	await talk("wife")
	check(state.has_flag("seed_talk_done"), "Errand begins")
	await enter("Overworld")
	npc("slime_vendor").interact()
	await until(func(): return current_scene.scene_file_path == "res://scenes/Battle.tscn", "Market battle starts")
	check(state.battle_victory_flag == "market_battle_won", "Market requires actual victory")
	check(not root.get_node("PauseMenu")._can_pause(), "Pause menu blocked in battle")
	check(not root.get_node("SaveManager").can_save(), "Battle saves blocked")
	await win()
	await until(func(): return state.has_flag("got_free_wheat_seeds") and not dialogue.is_open(), "Market aftermath awards seeds")
	await enter("Kitchen")
	await talk("wife_home")
	check(state.has_flag("planting_started"), "Planting unlocked")
	intro.plant(0, "carrot")
	for i in range(1, 4):
		intro.plant(i, "wheat")
	check(state.has_flag("planting_done"), "Four seeds complete planting")
	await talk("wife_home")
	check(state.has_flag("bar_invited"), "Lunch conversation opens bar")
	await enter("BarTiled")
	await until(func(): return current_scene.scene_file_path == "res://scenes/Battle.tscn", "Bar battle starts")
	check(current_scene.enemies.size() == 2, "Bar has two thugs")
	check(state.battle_victory_flag == "bar_battle_won", "Bar victory tracked")
	await win()
	await until(func(): return state.has_flag("bar_fight_won") and not dialogue.is_open(), "Torchy aftermath unlocks school events")
	check(get_first_node_in_group("player").can_move, "Player can leave bar after aftermath")
	await enter("Overworld")
	await until(func(): return state.has_flag("school_arrived") and not current_scene.get_node("Chapter1Town")._busy, "School sequence follows bar automatically")
	check(current_scene.get_node("Chapter1Town")._note.visible, "School note available")
	print("Chapter-one connection checks: %d failures" % failures)
	quit(1 if failures else 0)
