extends SceneTree
var failures := 0
func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, message: String) -> void:
	if not ok:
		failures += 1
		push_error(message)
func run() -> void:
	var state = root.get_node("GameState")
	state.clear_retry()
	for count in [3, 4]:
		var battle = load("res://scenes/Battle.tscn").instantiate()
		battle.preview_party.assign([load("res://assets/battle/characters/kelly.tres"), load("res://assets/battle/characters/elementa.tres"), load("res://assets/battle/characters/torchy.tres")])
		if count == 4:
			battle.preview_party.append(load("res://assets/battle/characters/oozui.tres"))
		battle.default_enemies.clear()
		for i in count:
			battle.default_enemies.append(load("res://assets/battle/enemies/jorgan_henchman.tres"))
		root.add_child(battle)
		await create_timer(1.3).timeout
		for side in [battle.party, battle.enemies]:
			for battler in side:
				var card: Rect2 = battler.view.get_global_rect()
				check(card.position.x >= 0 and card.end.x <= battle.size.x, "Card fits screen horizontally")
				check(card.position.y >= battle.action_panel.get_global_rect().end.y and card.end.y < battle.get_node("MessagePanel").position.y, "Card clears menu and summary")
				for other in side:
					if other != battler:
						check(not card.intersects(other.view.get_global_rect()), "Cards do not overlap")
				for label in [battler.name_label, battler.hp_label, battler.mp_label]:
					check(card.encloses(label.get_global_rect()), "Full name and HP/MP remain in card")
			var first: Vector2 = side[0].view.position
			var second: Vector2 = side[1].view.position
			check((first.y < second.y and first.x > second.x) if count == 3 else is_equal_approx(first.y, second.y), "Triangle/square placement")
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("/tmp/pristine-formation-%d.png" % count)
		battle.queue_free()
		await process_frame
	print("Battle formation checks: %d failures" % failures)
	quit(1 if failures else 0)
