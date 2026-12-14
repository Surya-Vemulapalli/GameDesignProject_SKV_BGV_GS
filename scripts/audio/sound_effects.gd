extends Node
## Reusable one-shot sounds: SoundEffects.play("coin") or SoundEffects.play("footstep_grass").
## Single fixed variant per cue; music is managed separately by scene players.

const CUES := {
	&"ui_move": preload("res://assets/audio/sfx/pixel_combat/ui_move.wav"),
	&"ui_confirm": preload("res://assets/audio/sfx/pixel_combat/ui_confirm.wav"),
	&"ui_cancel": preload("res://assets/audio/sfx/pixel_combat/ui_cancel.wav"),
	&"ui_denied": preload("res://assets/audio/sfx/pixel_combat/ui_denied.wav"),
	&"neutral": preload("res://assets/audio/sfx/pixel_combat/neutral.wav"),
	&"hit": preload("res://assets/audio/sfx/pixel_combat/hit.wav"),
	&"boom": preload("res://assets/audio/sfx/pixel_combat/boom.wav"),
	&"fire": preload("res://assets/audio/sfx/pixel_combat/fire.wav"),
	&"water": preload("res://assets/audio/sfx/pixel_combat/water.wav"),
	&"ice": preload("res://assets/audio/sfx/pixel_combat/ice.wav"),
	&"electric": preload("res://assets/audio/sfx/pixel_combat/electric.wav"),
	&"poison": preload("res://assets/audio/sfx/pixel_combat/poison.wav"),
	&"heal": preload("res://assets/audio/sfx/pixel_combat/heal.wav"),
	&"buff": preload("res://assets/audio/sfx/pixel_combat/buff.wav"),
	&"debuff": preload("res://assets/audio/sfx/pixel_combat/debuff.wav"),
	&"guard": preload("res://assets/audio/sfx/pixel_combat/guard.wav"),
	&"knockout": preload("res://assets/audio/sfx/pixel_combat/knockout.wav"),
	&"success": preload("res://assets/audio/sfx/pixel_combat/success.wav"),
	&"failure": preload("res://assets/audio/sfx/pixel_combat/failure.wav"),
	&"movement": preload("res://assets/audio/sfx/pixel_combat/movement.wav"),
	&"item_pickup": preload("res://assets/audio/sfx/pixel_combat/item_pickup.wav"),
	&"item_use": preload("res://assets/audio/sfx/pixel_combat/item_use.wav"),
	&"coin": preload("res://assets/audio/sfx/pixel_combat/coin.wav"),
	&"equip": preload("res://assets/audio/sfx/pixel_combat/equip.wav"),
	&"interact": preload("res://assets/audio/sfx/pixel_combat/interact.wav"),
	&"footstep_ground": preload("res://assets/audio/sfx/pixel_combat/footstep_ground.wav"),
	&"footstep_grass": preload("res://assets/audio/sfx/pixel_combat/footstep_grass.wav"),
	&"footstep_stone": preload("res://assets/audio/sfx/pixel_combat/footstep_stone.wav"),
	&"click": preload("res://assets/audio/sfx/click.wav"),  # Advancing dialogue.
}
const VOICE_COUNT := 8
const UI_COOLDOWN_MS := 80
const QUIET_CUES := {&"ui_move": -10.0, &"ui_confirm": -6.0, &"ui_cancel": -6.0,
	&"ui_denied": -6.0, &"hit": -6.0, &"guard": -4.0, &"debuff": -6.0,
	&"footstep_ground": -8.0, &"footstep_grass": -8.0, &"footstep_stone": -8.0}

@export_range(-40.0, 0.0) var volume_db := -10.0
@export var muted := false:
	set(value):
		muted = value
		if muted:
			for voice in _voices:
				voice.stop()
var _voices: Array[AudioStreamPlayer] = []
var _cursor := 0
var _last_navigation_ms := -UI_COOLDOWN_MS

func _ready() -> void:
	if AudioServer.get_bus_index("SFX") == -1:
		AudioServer.bus_count = AudioServer.bus_count + 1
		var index := AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, "SFX")
		AudioServer.set_bus_send(index, "Master")
		AudioServer.add_bus_effect(index, AudioEffectLimiter.new())
	for i in range(VOICE_COUNT):
		var voice := AudioStreamPlayer.new()
		voice.bus = &"SFX"
		add_child(voice)
		_voices.append(voice)


func play(cue: StringName, gain_db := 0.0, pitch := 1.0) -> void:
	if muted:
		return
	if not CUES.has(cue):
		push_warning("Unknown sound cue: %s" % cue)
		return
	if cue == &"ui_move":
		var now := Time.get_ticks_msec()
		if now - _last_navigation_ms < UI_COOLDOWN_MS:
			return
		_last_navigation_ms = now
	# Prefer an idle voice. Only steal the next voice when every slot is busy.
	var voice := _voices[_cursor]
	for candidate in _voices:
		if not candidate.playing:
			voice = candidate
			break
	_cursor = (_voices.find(voice) + 1) % VOICE_COUNT
	voice.stop()
	voice.stream = CUES[cue]
	voice.pitch_scale = pitch
	voice.volume_db = volume_db + QUIET_CUES.get(cue, 0.0) + gain_db
	voice.play()


func cue_for_skill(skill: Skill) -> StringName:
	if skill.kind == Skill.Kind.HEAL:
		return &"heal"
	if skill.kind == Skill.Kind.UTILITY:
		return &"guard" if skill.effect in ["shield", "counter", "fortify"] else &"buff"
	return StringName(skill.element) if CUES.has(StringName(skill.element)) else &"neutral"


func impact_cue(skill: Skill, guarded: bool) -> StringName:
	if guarded:
		return &"guard"
	if skill.element == "neutral" and skill.power >= 1.4:
		return &"boom"
	return &"hit"
