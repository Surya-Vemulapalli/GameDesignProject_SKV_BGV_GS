extends SceneTree
var failures := 0

func check(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)

func _initialize() -> void:
	call_deferred("verify")

func verify() -> void:
	var sound = root.get_node("SoundEffects")
	check(sound.CUES.size() == 29, "Compact 29-cue catalog")
	check(sound._voices.size() == 8, "Bounded voice pool")
	check(AudioServer.get_bus_index("SFX") >= 0, "Separate SFX bus")
	var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/audio/sfx/pixel_combat/manifest.json"))
	var sources := {}
	for item in manifest.sounds:
		check(not sources.has(item.source_file), "Only one copy of each source")
		sources[item.source_file] = true
		check(item.source_file.ends_with("-001.wav"), "One selected variant")
	for cue in sound.CUES:
		var stream: AudioStreamWAV = sound.CUES[cue]
		check(stream.get_length() > 0 and stream.get_length() < 3, "Short nonempty cue: " + cue)
		check(stream.loop_mode == AudioStreamWAV.LOOP_DISABLED, "Non-looping cue: " + cue)
		sound.play(cue)
		check(sound._voices.any(func(voice): return voice.playing and voice.stream == stream), "Cue starts playback: " + cue)
	for name in ["kelly", "elementa", "torchy", "laminar", "oozui", "cristowl", "bramble"]:
		var stats: FighterStats = load("res://assets/battle/characters/%s.tres" % name)
		for skill in stats.skills:
			check(sound.CUES.has(sound.cue_for_skill(skill)), "Skill has a sound: " + skill.display_name)
	var heal: Skill = load("res://assets/battle/skills/soothing_snow.tres")
	check(sound.cue_for_skill(heal) == &"heal", "Healing cue")
	var shield: Skill = load("res://assets/battle/skills/slime_shield.tres")
	check(sound.cue_for_skill(shield) == &"guard", "Shield cue")
	var heavy: Skill = load("res://assets/battle/skills/supreme_arm.tres")
	check(sound.impact_cue(heavy, false) == &"boom", "Heavy impact cue")
	check(sound.impact_cue(heavy, true) == &"guard", "Guarded impact cue")
	sound.muted = true
	sound.play(&"fire")
	check(sound._voices.all(func(voice): return not voice.playing), "Mute suppresses playback")
	sound.muted = false
	await create_timer(0.2).timeout
	print("Sound checks: %d failures" % failures)
	quit(1 if failures else 0)
