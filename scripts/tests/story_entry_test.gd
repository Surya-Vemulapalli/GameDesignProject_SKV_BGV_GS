extends SceneTree
## Exercise the real town triggers, including Chapter 1 flags carried into later chapters.
var state: Node
var dialogue: Node
var player: Node


func _initialize() -> void:
	call_deferred("verify")


func refused(door: Node) -> void:
	door._on_body_entered(player)
	assert(dialogue.is_open() and not dialogue.text_label.text.is_empty(), str(door.name))
	dialogue._unhandled_input(pressed_interact())
	assert(player.can_move)


func verify() -> void:
	state = root.get_node("GameState")
	dialogue = root.get_node("DialogueBox")
	dialogue.characters_per_second = 0
	state.reset()
	change_scene_to_file("res://scenes/Overworld.tscn")
	await scene_changed
	await process_frame
	player = current_scene.get_node("Player")
	var hall := current_scene.get_node("World/Doorways/TownHallDoor")
	var bar := current_scene.get_node("World/Doorways/BarDoor")
	var sewer := current_scene.get_node("World/Manhole")
	for door in [hall, bar, sewer]:
		refused(door)
	state.set_flag("bar_invited")
	state.set_flag("bar_battle_won")
	refused(bar)
	state.set_flag("bar_fight_won")
	state.set_flag("school_note_read")
	state.set_flag("recruited_torchy")
	refused(sewer)
	state.set_flag("recruited_elementa")
	state.set_flag("sewer_party_ready")
	sewer._on_body_entered(player)
	assert(sewer.prompt.visible)
	state.set_flag("rat_conglomerate_won")
	sewer._enter_sewer()
	assert(not sewer.prompt.visible and dialogue.is_open())
	dialogue._unhandled_input(pressed_interact())
	refused(sewer)
	state.flags.erase("rat_conglomerate_won")
	for chapter in ["chapter2_started", "chapter3_started"]:
		state.set_flag(chapter)
		for door in [hall, bar, sewer]:
			refused(door)
	state.set_flag("ch3_dahlia_morning_done")
	state.set_flag("ch3_meeting_done")
	refused(hall)
	state.flags.erase("ch3_meeting_done")
	hall._on_body_entered(player)
	await scene_changed
	assert(current_scene.scene_file_path.ends_with("TownHall.tscn"))
	assert(state.has_flag("ch3_arrived_town_hall"))
	state.reset()
	state.set_flag("bar_invited")
	change_scene_to_file("res://scenes/Overworld.tscn")
	await scene_changed
	await process_frame
	current_scene.get_node("World/Doorways/BarDoor")._on_body_entered(current_scene.get_node("Player"))
	await scene_changed
	assert(current_scene.scene_file_path.ends_with("BarTiled.tscn"))
	print("PASS: story entry gates and refusals")
	quit()


func pressed_interact() -> InputEventAction:
	var press := InputEventAction.new()
	press.action = &"interact"
	press.pressed = true
	return press
