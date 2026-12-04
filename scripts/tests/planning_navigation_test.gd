extends SceneTree
var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("verify")

func back(controller: bool = false) -> void:
	var event: InputEvent
	if controller:
		var button := InputEventJoypadButton.new()
		button.button_index = JOY_BUTTON_B
		button.pressed = true
		event = button
	else:
		var key := InputEventKey.new()
		key.physical_keycode = KEY_X
		key.pressed = true
		event = key
	Input.parse_input_event(event)
	await process_frame
	event.pressed = false
	Input.parse_input_event(event)
	await process_frame

func verify() -> void:
	root.get_node("SoundEffects").muted = true
	var packed: PackedScene = load("res://scenes/Battle.tscn")
	var battle = packed.instantiate()
	root.add_child(battle)
	await create_timer(1.2).timeout
	check(battle.command_buttons[&"run"].disabled and not battle._can_retreat, "Boss retreat disabled")
	check(not await battle._perform(battle.party[0], {action = &"run"}), "Boss retreat blocked during execution too")
	battle._on_pick(&"attack")
	await process_frame
	check(battle.party[0].status_label.text == "Queued: Attack", "Selected action appears under member")
	await back()
	check(not battle.party[0].status_label.text.begins_with("Queued:"), "Back clears old queued label")
	check(battle.message_label.text.contains("Kelly"), "X returns from Elementa to Kelly")
	await back()
	check(battle.message_label.text.contains("Kelly"), "Back on first member stays on first member")
	battle._on_pick(&"attack")
	await process_frame
	battle._on_pick(&"skills")
	await process_frame
	await back(true)
	check(battle.message_label.text.contains("Elementa") and battle.command_menu.visible, "B closes skills without changing member")
	battle._on_pick(&"defend")
	await process_frame
	await back(true)
	check(battle.message_label.text.contains("Elementa"), "B returns from Torchy to Elementa")
	await back()
	check(battle.message_label.text.contains("Kelly"), "Repeated back navigation")
	check(battle.party.all(func(b): return b.hp == 300 and b.mp == 40), "Revising choices costs no HP or MP")
	for member in range(3):
		battle._on_pick(&"defend")
		await process_frame
	await create_timer(2.1).timeout
	check(battle.party[0].defending and battle.party[1].defending, "Revised commands replace old choices")
	check(battle.enemies[0].hp == 1500, "Discarded attack never executes")
	check(battle.party.all(func(b): return not b.status_label.text.begins_with("Queued:")), "Queued labels hide during playback")
	battle.queue_free()
	await process_frame
	var state = root.get_node("GameState")
	var regular: FighterStats = load("res://assets/battle/enemies/rat_conglomerate.tres").duplicate()
	regular.is_boss = false
	state.pending_enemies.assign([regular])
	state.can_run = true
	var normal = packed.instantiate()
	root.add_child(normal)
	check(normal._can_retreat and not normal.command_buttons[&"run"].disabled, "Normal encounter can still retreat")
	normal.queue_free()
	await create_timer(0.2).timeout
	print("Planning navigation checks: %d failures" % failures)
	quit(1 if failures else 0)
