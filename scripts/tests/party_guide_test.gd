extends SceneTree
## Run headless with --script res://scripts/tests/party_guide_test.gd.

func _initialize() -> void:
	call_deferred("run")


func press(action: StringName) -> void:
	var event := InputEventAction.new()
	event.action = action
	event.pressed = true
	root.push_input(event)
	await process_frame
	event.pressed = false
	root.push_input(event)
	await process_frame


func guide() -> Node:
	for layer in root.get_children():
		for child in layer.get_children():
			if child.get_script() == load("res://scripts/party_guide.gd"):
				return child
	return null


func run() -> void:
	var state := root.get_node("GameState")
	state.reset()
	state.set_flag("chapter3_started")
	state.set_flag("ch3_meeting_done")
	change_scene_to_file("res://scenes/Crossroads.tscn")
	await scene_changed
	await create_timer(0.3).timeout
	var signpost := current_scene.get_node("PartySignpost")
	signpost.interact()
	await process_frame
	var ui := guide()
	assert(paused and ui.members.size() == 7 and ui.size.x >= 864 and ui.size.y >= 504)
	for member in ui.members:
		var ratings := [ui._rating(member.offense), ui._rating(member.defense), ui._rating(member.speed)]
		ratings.sort()
		assert(ratings == ([1, 1, 1] if member.character_id == &"kelly" else [0, 1, 2]))
	await press(&"ui_accept")
	assert(ui.selected.is_empty())
	for i in 6:
		await press(&"ui_down")
		await press(&"ui_accept")
		assert(ui.selected.size() == mini(i + 1, 3))
	await press(&"ui_cancel")
	assert(not paused and state.party.size() == 1)
	signpost.interact()
	await process_frame
	for i in 6:
		await press(&"ui_down")
		if i % 2 == 1:
			await press(&"ui_accept")
	await press(&"ui_down")
	await press(&"ui_accept")
	assert(state.party.size() == 4 and not paused)
	var lineup: Array = state.party.duplicate()
	var menu := root.get_node("PauseMenu")
	menu.open()
	menu.get_node("%PartyButton").pressed.emit()
	await process_frame
	ui = guide()
	assert(ui.members == lineup and ui.limit == 0)
	await press(&"ui_down")
	await press(&"ui_accept")
	await press(&"ui_cancel")
	assert(paused and menu.menu.visible and state.party == lineup)
	menu.close()
	print("PASS: party ratings, selection, cancellation and read-only pause guide")
	quit()
