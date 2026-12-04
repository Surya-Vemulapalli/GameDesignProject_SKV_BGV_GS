extends SceneTree
## Approved Chapter 1 enemy stat definitions; move sets remain separate design work.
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
		assert(stats.skills.size() == (3 if id.begins_with("jorgan_") and id in ["jorgan_market", "jorgan_sewers"] else 2 if id in ["sewer_rat", "lootie", "sludge_snake", "sewer_bat"] else 0), "Approved enemy move count")
		var fighter := Battler.new(stats, true)
		assert(fighter.hp == stats.max_hp and fighter.mp == stats.max_mp)
	assert(load("res://assets/battle/enemies/jorgan_market.tres").character_id == load("res://assets/battle/enemies/jorgan_sewers.tres").character_id)
	print("PASS: all nine approved enemy definitions and totals; Jorgan encounter variants share identity.")
	quit()
