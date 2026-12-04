extends SceneTree
var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	root.get_node("SoundEffects").muted = true
	var scene: PackedScene = load("res://scenes/Battle.tscn")
	var battle = scene.instantiate()
	battle.damage_variance = 0.0
	root.add_child(battle)
	await create_timer(1.2).timeout
	check(battle.music_player.stream == battle.boss_music and battle.music_player.playing, "Boss music selected and playing")
	check(battle.boss_music.loop and battle.normal_music.loop, "Both MP3 imports loop")
	check(battle.message_label.text.contains("Kelly"), "Plan in party order")
	check(battle.party.map(func(b): return b.display_name) == ["Kelly", "Elementa", "Torchy"], "Chapter 1 boss trio")
	battle._on_pick(&"skills")
	await process_frame
	battle._on_pick(load("res://assets/battle/skills/piercing_strike.tres"))
	await process_frame
	check(battle.message_label.text.contains("Elementa"), "Next party choice before execution")
	battle._on_pick(&"skills")
	await process_frame
	battle._on_pick(load("res://assets/battle/skills/flame_breath.tres"))
	await process_frame
	check(battle.enemies[0].hp == 1500, "No damage during planning")
	check(battle.party.all(func(b): return b.hp == 300 and b.mp == 40), "No MP spend or enemy actions during planning")
	check(battle.message_label.text.contains("Torchy"), "All three party actions requested")
	battle._on_pick(&"defend")
	await create_timer(1.1).timeout
	check(battle.message_label.text.contains("Elementa uses Flame Breath"), "Faster Elementa resolves before Kelly")
	check(not battle.command_menu.visible and battle.party[1].mp == 33, "Execution hides commands and spends MP")
	await create_timer(1.2).timeout
	check(battle.enemies[0].hp == 1413, "Queued skill resolves normally")
	var old_music = battle.music_player
	battle.queue_free()
	await process_frame
	check(not is_instance_valid(old_music), "Scene exit removes its music player")
	var regular: FighterStats = load("res://assets/battle/enemies/rat_conglomerate.tres").duplicate()
	regular.is_boss = false
	root.get_node("GameState").pending_enemies.assign([regular])
	var normal_battle = scene.instantiate()
	root.add_child(normal_battle)
	check(normal_battle.music_player.stream == normal_battle.normal_music and normal_battle.music_player.playing, "Regular encounter uses normal battle music")
	normal_battle.queue_free()
	await create_timer(0.2).timeout
	print("Round planning and music checks: %d failures" % failures)
	quit(1 if failures else 0)
