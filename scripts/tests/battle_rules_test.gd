extends SceneTree
## Run with Godot --headless --path <project> --script res://scripts/tests/battle_rules_test.gd

var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func move(id: String) -> Skill:
	return load("res://assets/battle/skills/%s.tres" % id)

func fighter(id: String) -> Battler:
	return Battler.new(load("res://assets/battle/characters/%s.tres" % id), false)

func _initialize() -> void:
	call_deferred("run_checks")

func run_checks() -> void:
	var totals := {"kelly": 227, "elementa": 220, "torchy": 239, "laminar": 236, "oozui": 212, "crystowl": 230, "bramble": 222}
	for id in totals:
		var member := fighter(id)
		check(member.hp == 300 and member.mp == 40, id + " shared HP/MP")
		check(member.stats.get_stat_total() == totals[id], id + " approved stats")
		check(member.stats.skills.size() == (5 if id == "elementa" else (4 if id == "kelly" else 3)), id + " move count")
		for skill in member.stats.skills:
			check(skill.mp_cost == 0 if skill == move("rally") else skill.mp_cost > 0, id + " skill MP costs")
	var basic := Skill.new()
	check(basic.mp_cost == 0 and basic.element == "neutral", "Basic attack is free and Neutral")
	var dummy_stats := FighterStats.new()
	dummy_stats.defense = 75
	var dummy := Battler.new(dummy_stats, true)
	var battle = load("res://scripts/battle/battle.gd").new()
	battle.damage_variance = 0.0
	var examples := {"kelly": ["piercing_strike", 91], "elementa": ["flame_breath", 115], "torchy": ["blazing_horns", 141], "laminar": ["pressure_lance", 85], "oozui": ["toxic_glob", 17], "crystowl": ["ice_shard", 54], "bramble": ["thunder_quill", 71]}
	for id in examples:
		check(battle._calc_damage(fighter(id), dummy, move(examples[id][0])).amount == examples[id][1], id + " approved damage example")
	# Each row lists the vulnerable and resistant defender, respectively.
	var matchups := {"fire": ["ice", "water"], "water": ["fire", "electric"], "electric": ["water", "poison"], "poison": ["electric", "ice"], "ice": ["poison", "fire"], "neutral": ["", ""]}
	var attack := Skill.new()
	var source := FighterStats.new()
	source.offense = 100
	var attacker := Battler.new(source, false)
	var target_stats := FighterStats.new()
	target_stats.defense = 40
	var target := Battler.new(target_stats, true)
	for element in matchups:
		attack.element = element
		for affinity in matchups:
			var affinity_move := Skill.new()
			affinity_move.element = affinity
			target_stats.skills.assign([affinity_move])
			var expected := 80
			if affinity == matchups[element][0]:
				expected = 120
			elif affinity == matchups[element][1]:
				expected = 40
			check(battle._calc_damage(attacker, target, attack).amount == expected, element + " against " + affinity)
		check(attack.damage_multiplier(fighter("elementa").stats.defense_element()) == 1.0, "Elementa stays neutral")
	var heal := Skill.new()
	heal.kind = Skill.Kind.HEAL
	heal.element = "water"
	target_stats.skills.assign([move("flame_breath"), basic, heal])
	check(target_stats.defense_element() == "fire", "Ignore heals and neutral attacks")
	target_stats.form_skills.assign([move("pressure_lance")])
	check(target_stats.defense_element() == "neutral", "Tied elements across forms")
	target_stats.form_skills.append(move("blazing_horns"))
	check(target_stats.defense_element() == "fire", "Most common element wins")
	var scarab := Battler.new(load("res://assets/battle/enemies/aquatic_scarab.tres"), true)
	check(move("thunder_quill").damage_multiplier(scarab.stats.defense_element()) == 1.5, "Scarab is weak to electric")
	check(move("flame_breath").damage_multiplier(fighter("laminar").stats.defense_element()) == 0.5, "Laminar resists fire")
	# Sample the real RNG with a fixed seed; check bounds and both sides of normal.
	battle.damage_variance = 0.10
	seed(12345)
	var rolls := {}
	for sample in range(256):
		var amount: int = battle._calc_damage(fighter("kelly"), dummy, move("piercing_strike")).amount
		check(amount >= 82 and amount <= 100, "90–110% damage bounds")
		rolls[amount] = true
	check(rolls.keys().any(func(value): return value < 91), "Low damage rolls occur")
	check(rolls.keys().any(func(value): return value > 91), "High damage rolls occur")
	battle.damage_variance = 0.0
	var lootie := Battler.new(load("res://assets/battle/enemies/lootie.tres"), true)
	lootie.apply_effect(move("lock_tight"))
	check(is_equal_approx(lootie.effective_stat("defense"), 106.25), "Lock Tight raises actual defense")
	var kelly := fighter("kelly")
	kelly.begin_turn()
	kelly.apply_effect(move("rally"))
	kelly.end_turn()
	check(kelly.effects.offense_up.turns == 3, "Self-applied buff starts counting next turn")
	check(is_equal_approx(kelly.effective_stat("offense"), 97.5), "Rally offense multiplier")
	for turn in range(3):
		kelly.begin_turn()
		kelly.end_turn()
	check(not kelly.effects.has("offense_up"), "Buff expires after three affected turns")
	kelly.apply_effect(move("toxic_glob"))
	kelly.apply_effect(move("venom_breath"))
	check(kelly.effects.size() == 1, "Poison refreshes without stacking")
	for turn in range(3):
		kelly.begin_turn()
		kelly.defending = true
		check(kelly.end_turn() == 15, "Poison ignores guard")
	check(kelly.hp == 255 and kelly.effects.is_empty(), "Poison totals 45 and expires")
	kelly.defending = true
	kelly.apply_effect(move("slime_shield"))
	check(kelly.take_damage(100) == 50, "Shield and Defend do not stack")
	kelly.defending = false
	kelly.effects.clear()
	kelly.apply_effect(move("fortified_attack"))
	check(kelly.take_damage(40) == 20 and kelly.take_damage(40) == 40, "Fortify protects exactly one hit")
	kelly.hp = 280
	check(kelly.heal(90) == 20, "Healing caps at max HP")
	kelly.mp = 5
	check(not kelly.can_afford(move("piercing_strike")), "Insufficient MP blocks skill")
	var boss := Battler.new(load("res://assets/battle/enemies/rat_conglomerate.tres"), true)
	boss.spend_mp(9999)
	check(boss.can_afford(move("arc_spark")) and boss.mp == 0, "Infinite MP bypasses costs without depletion")
	check(boss.hp == 1500 and boss.stats.offense == 110 and boss.stats.defense == 130 and boss.stats.speed == 60, "Approved boss stats")
	check(boss.stats.animations.get_frame_count("idle") == 4 and boss.stats.animations.get_animation_loop("idle"), "Idle frames loop")
	check(boss.stats.animations.get_frame_count("death") == 5 and not boss.stats.animations.get_animation_loop("death"), "Death frames play once")
	battle.free()
	var encounter = load("res://scenes/Battle.tscn").instantiate()
	encounter.set_script(load("res://scripts/tests/quiet_battle.gd"))
	encounter.damage_variance = 0.0
	root.add_child(encounter)
	var torchy := fighter("torchy")
	var bramble := fighter("bramble")
	encounter.party.assign([torchy, bramble])
	var second_boss := Battler.new(boss.stats, true)
	encounter.enemies.assign([boss, second_boss])
	await encounter._use_skill(torchy, move("burning_resolve"), torchy)
	await encounter._use_skill(torchy, move("furnace_burst"), boss)
	check(boss.hp == 1398 and second_boss.hp == 1398, "Charge doubles damage to every area target")
	check(torchy.mp == 24 and not torchy.charged, "Area skill costs MP once and consumes charge")
	await encounter._use_skill(bramble, move("charged_guard"), bramble)
	await encounter._use_skill(boss, move("rat_attack"), bramble)
	check(bramble.hp == 271 and boss.hp == 1391, "Charged Guard halves damage and counters once")
	bramble.begin_turn()
	check(not bramble.counter_ready, "Counter ends at next turn")
	await encounter._use_skill(boss, move("fortified_attack"), torchy)
	check(boss.fortified and not torchy.fortified, "Fortified Attack protects its user")
	await encounter._use_skill(torchy, move("blazing_horns"), boss)
	check(not boss.fortified and boss.hp == 1334, "Next hit consumes fortification")
	var oozui := fighter("oozui")
	await encounter._use_skill(oozui, move("corrosive_slime"), boss)
	check(is_equal_approx(boss.effective_stat("defense"), 91.0), "Corrosion reduces defense")
	var healer := fighter("kelly")
	await encounter._use_skill(healer, move("rally"), healer)
	check(healer.mp == 40 and healer.effects.has("offense_up"), "Rally applies its buff for zero MP")
	var owl := fighter("crystowl")
	encounter.party.assign([healer, owl, torchy])
	torchy.hp = 100
	await encounter._use_skill(healer, move("second_wind"), torchy)
	check(torchy.hp == 160 and healer.mp == 36, "Second Wind heals 60 HP for 4 MP")
	await encounter._use_skill(owl, move("soothing_snow"), torchy)
	check(torchy.hp == 280 and owl.mp == 32, "Soothing Snow heals 120 HP for 8 MP")
	healer.hp = 250
	await encounter._use_skill(healer, move("second_wind"), healer)
	check(healer.hp == 300, "Second Wind can heal self and caps at maximum HP")
	torchy.hp = 0
	check(not encounter._targets_for(healer, move("second_wind")).has(torchy), "Healing excludes knocked-out allies")
	encounter.free()
	print("Battle rules checks: %d failures" % failures)
	quit(1 if failures else 0)
