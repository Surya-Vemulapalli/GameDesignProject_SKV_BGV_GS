extends SceneTree
## Chapter 1 baselines and roster-wide skill availability.
func _initialize() -> void:
	call_deferred("verify")
func verify() -> void:
	var expected := {
		"jorgan_market": [240, 16, 65, 50, 60, 175],
		"bar_thug": [150, 12, 55, 35, 55, 145],
		"lootie": [210, 16, 75, 85, 35, 195],
		"sewer_rat": [90, 8, 55, 25, 85, 165],
		"sludge_snake": [140, 20, 60, 45, 65, 170],
		"sewer_bat": [80, 12, 50, 20, 100, 170],
		"jorgan_goon": [95, 8, 50, 30, 50, 130],
		"jorgan_henchman": [150, 16, 60, 50, 65, 175],
		"jorgan_sewers": [600, 40, 90, 85, 75, 250],
	}
	for id in expected:
		var stats: FighterStats = load("res://assets/battle/enemies/%s.tres" % id)
		assert([stats.max_hp, stats.max_mp, stats.offense, stats.defense, stats.speed, stats.get_stat_total()] == expected[id], id)
		assert(stats.skills.size() == (3 if id in ["jorgan_market", "jorgan_sewers"] else 2), "Approved enemy move count")
		var fighter := Battler.new(stats, true)
		assert(fighter.hp == stats.max_hp and fighter.mp == stats.max_mp)
	assert(load("res://assets/battle/enemies/jorgan_market.tres").character_id == load("res://assets/battle/enemies/jorgan_sewers.tres").character_id)
	var count := 0
	for file in DirAccess.get_files_at("res://assets/battle/enemies"):
		if not file.ends_with(".tres") or file.ends_with("_frames.tres"):
			continue
		var stats: FighterStats = load("res://assets/battle/enemies/" + file)
		var actor := Battler.new(stats, true)
		actor.hp = 1 # Include every unlocked phase.
		var moves := actor.usable_skills()
		assert(moves.size() >= (3 if stats.is_boss else 2), file)
		var names := {}
		for move in moves:
			assert(actor.can_afford(move) and not names.has(move.display_name), file)
			names[move.display_name] = true
		count += 1
	print("PASS: %d enemy kits and Chapter 1 baselines" % count)
	quit()
