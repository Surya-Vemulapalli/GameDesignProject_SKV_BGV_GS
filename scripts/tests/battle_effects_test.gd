extends SceneTree
## Smoke-test every skill's visual path, symbol selection, and cleanup.
var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var effects = load("res://scripts/battle/battle_effects.gd").new()
	root.add_child(effects)
	effects.duration_scale = 0.05
	var destinations: Array[Vector2] = [Vector2(600, 350), Vector2(850, 350)]
	var count := 0
	var styles := {}
	for file in DirAccess.get_files_at("res://assets/battle/skills"):
		if not file.ends_with(".tres"):
			continue
		var skill: Skill = load("res://assets/battle/skills/" + file)
		if skill.animation_style != &"strike":
			check(not styles.has(skill.animation_style), "Unique move choreography: " + file)
			styles[skill.animation_style] = true
		if skill.kind == Skill.Kind.HEAL:
			check(effects.symbol_for(skill) == "heal", "Healing uses Heal: " + file)
		elif skill.element == "neutral" and skill.kind == Skill.Kind.DAMAGE and skill.power >= 1.4:
			check(effects.symbol_for(skill) == "boom", "Heavy neutral damage uses Boom: " + file)
		else:
			check(effects.symbol_for(skill) == skill.element, "Correct element: " + file)
		await effects.play(skill, Vector2(200, 350), destinations)
		await process_frame
		check(effects.get_child_count() == 0, "Effects clean up: " + file)
		count += 1
	check(styles.size() == 28, "All 28 approved skills have named choreography")
	var basic := Skill.new()
	check(effects.symbol_for(basic) == "neutral", "Basic attack uses Neutral")
	await effects.play(basic, Vector2(200, 350), destinations)
	var counter := Skill.new()
	counter.element = "electric"
	counter.animation_style = &"static_counter"
	var counter_targets: Array[Vector2] = [Vector2(200, 350)]
	await effects.play(counter, Vector2(600, 350), counter_targets)
	for effect in ["offense_up", "defense_down", "speed_down", "offense_down"]:
		check(effects.stat_symbol_for(effect) == ("stat_up" if effect.ends_with("up") else "stat_down"), "Correct stat arrow")
		await effects.play_stat_change(effect, Vector2(400, 350))
		await process_frame
		check(effects.get_child_count() == 0, "Stat arrows clean up")
	for effect in ["", "poison", "shield", "charge", "counter", "fortify"]:
		check(effects.stat_symbol_for(effect).is_empty(), "No stat arrow for " + effect)
	effects.queue_free()
	await process_frame
	print("Animation checks: %d skill resources, %d failures" % [count, failures])
	quit(1 if failures else 0)
