class_name BattleEffects
extends Node2D
## Symbol choreography is presentation only. A whole action animates before resolving damage.

const SYMBOLS := {
	"stat_up": preload("res://assets/sprites/battle/elements/stat_up.png"),
	"stat_down": preload("res://assets/sprites/battle/elements/stat_down.png"),
	"neutral": preload("res://assets/sprites/battle/elements/neutral.png"),
	"fire": preload("res://assets/sprites/battle/elements/fire.png"),
	"water": preload("res://assets/sprites/battle/elements/water.png"),
	"poison": preload("res://assets/sprites/battle/elements/poison.png"),
	"electric": preload("res://assets/sprites/battle/elements/electric.png"),
	"ice": preload("res://assets/sprites/battle/elements/ice.png"),
	"heal": preload("res://assets/sprites/battle/elements/heal.png"),
	"boom": preload("res://assets/sprites/battle/elements/boom.png"),
}

@export_range(0.25, 2.0) var duration_scale := 1.0
var _finish_time := 0.0

func symbol_for(skill: Skill) -> String:
	if skill.kind == Skill.Kind.HEAL:
		return "heal"
	if skill.animation_style == &"basic_attack":
		return "boom"
	return skill.element if SYMBOLS.has(skill.element) else "neutral"


func play(skill: Skill, origin: Vector2, targets: Array[Vector2]) -> void:
	var layer := Node2D.new()
	layer.z_index = 20
	add_child(layer)
	_finish_time = 0.0
	var source := to_local(origin)
	for point in targets:
		_choreograph(layer, skill, source, to_local(point))
	await get_tree().create_timer(maxf(_finish_time, 0.1) * duration_scale).timeout
	layer.queue_free()


func stat_symbol_for(effect: String) -> String:
	if effect in ["offense_up", "defense_up", "speed_up"]:
		return "stat_up"
	if effect in ["offense_down", "defense_down", "speed_down"]:
		return "stat_down"
	return ""


func play_stat_change(effect: String, target: Vector2) -> void:
	var key := stat_symbol_for(effect)
	if key.is_empty():
		return
	var layer := Node2D.new()
	layer.z_index = 20
	add_child(layer)
	_finish_time = 0.0
	var center := to_local(target)
	var direction := -1.0 if key == "stat_up" else 1.0
	for i in range(3):
		var start := center + Vector2((i - 1) * 34, -direction * 30)
		_symbol(layer, key, start, start + Vector2(0, direction * 70),
			0.65, i * 0.07, 0.42, 0.58)
	await get_tree().create_timer(_finish_time * duration_scale).timeout
	layer.queue_free()


func _symbol(layer: Node2D, key: String, start: Vector2, finish: Vector2,
		duration := 0.5, delay := 0.0, size := 0.4, end_size := 0.4,
		arc := 0.0, spin := 0.0) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = SYMBOLS[key]
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = start
	sprite.scale = Vector2.ONE * size
	sprite.visible = false
	layer.add_child(sprite)
	var tween := sprite.create_tween()
	if delay > 0.0:
		tween.tween_interval(delay * duration_scale)
	tween.tween_callback(sprite.show)
	tween.tween_method(func(progress: float) -> void:
		sprite.position = start.lerp(finish, progress) + Vector2(0, -sin(progress * PI) * arc)
		var pulse := 1.0 + sin(progress * PI) * 0.65
		sprite.scale = Vector2.ONE * lerpf(size, end_size, progress) * pulse
		var rotation_amount := spin if not is_zero_approx(spin) else (0.5 if key in ["fire", "water", "heal"] else PI)
		sprite.rotation = 0.0 if key in ["stat_up", "stat_down"] else rotation_amount * progress
		sprite.modulate.a = minf(1.0, (1.0 - progress) * 5.0)
	, 0.0, 1.0, duration * duration_scale)
	tween.tween_callback(sprite.queue_free)
	_finish_time = maxf(_finish_time, delay + duration + 0.05)


func _ring(layer: Node2D, key: String, center: Vector2, count: int,
		start_radius: float, end_radius: float, delay := 0.0, twist := 0.0) -> void:
	for i in range(count):
		var angle := TAU * i / count
		_symbol(layer, key, center + Vector2.from_angle(angle) * start_radius,
			center + Vector2.from_angle(angle + twist) * end_radius,
			0.65, delay + i * 0.015, 0.24, 0.4, 0.0, twist)


func _stream(layer: Node2D, key: String, source: Vector2, target: Vector2,
		count: int, spread: float, arc := 0.0, size := 0.35) -> void:
	for i in range(count):
		var offset := (float(i) / maxf(count - 1, 1) - 0.5) * spread
		_symbol(layer, key, source + Vector2(0, offset * 0.12),
			target + Vector2(0, offset), 0.5, i * 0.045, size, size * 1.4, arc)


func _choreograph(layer: Node2D, skill: Skill, source: Vector2, target: Vector2) -> void:
	var key := symbol_for(skill)
	var direction := 1.0 if target.x >= source.x else -1.0
	# Healing always uses Heal, including older prototype healing resources.
	if skill.kind == Skill.Kind.HEAL:
		for i in range(7):
			var x := (i - 3) * 15.0
			_symbol(layer, "heal", target + Vector2(x, 50), target + Vector2(x, -60),
				0.85, absf(i - 3) * 0.07, 0.2, 0.4)
		_ring(layer, "heal", target, 6, 50, 25, 0.15)
		return
	match skill.animation_style:
		&"gnaw", &"frenzied_bite", &"snap_shut":
			var count := 3 if skill.animation_style == &"gnaw" else 5
			for i in count:
				var offset := Vector2((i - count / 2.0) * 15, 0)
				_symbol(layer, key, target + offset + Vector2(0, -40), target + offset, 0.3, i * 0.07, 0.2, 0.45)
				_symbol(layer, key, target + offset + Vector2(0, 40), target + offset, 0.3, i * 0.07, 0.2, 0.45)
		&"lock_tight", &"hold_formation":
			_ring(layer, key, target, 8, 70, 35, 0.0)
		&"venom_fang", &"sludge_spit":
			_stream(layer, key, source, target, 5, 20, 30)
			_ring(layer, key, target, 5, 10, 40, 0.3)
		&"dive_bite":
			_stream(layer, key, source + Vector2(0, -80), target, 5, 15, 40)
		&"disorienting_screech", &"intimidate":
			for i in 3:
				_ring(layer, key, target, 7, 15, 65, i * 0.15)
		&"veterans_strike":
			_stream(layer, key, source, target + Vector2(25 * direction, 0), 7, 8)
		&"basic_attack":
			var offsets := [Vector2(-24, -18), Vector2(23, 10), Vector2(0, -5)]
			for i in offsets.size():
				var position: Vector2 = target + offsets[i]
				_symbol(layer, key, position, position, 0.45, i * 0.1, 0.08, 0.55)
		&"piercing_strike":
			_stream(layer, "neutral", source, target + Vector2(30 * direction, 0), 5, 0)
			_symbol(layer, key, target, target, 0.45, 0.4, 0.2, 1.1)
		&"sweeping_strike":
			for i in range(8):
				_symbol(layer, key, target + Vector2(-80 * direction, 30 - i * 8),
					target + Vector2(80 * direction, -30 + i * 8), 0.45, i * 0.04, 0.25, 0.35, 35)
		&"rally":
			for i in range(5):
				_symbol(layer, key, target + Vector2((i - 2) * 18, 40),
					target + Vector2((i - 2) * 30, -65), 0.7, i * 0.06, 0.2, 0.45)
		&"flame_breath":
			_stream(layer, key, source, target, 11, 100, 0, 0.32)
		&"water_jet":
			_stream(layer, key, source, target, 10, 12, 0, 0.3)
			_ring(layer, key, target, 6, 10, 55, 0.5)
		&"frost_breath":
			_stream(layer, key, source, target, 8, 115, 35, 0.3)
			_ring(layer, key, target, 6, 55, 30, 0.45, 0.4)
		&"arc_spark", &"static_counter":
			for i in range(9):
				var point := source.lerp(target, float(i) / 8.0) + Vector2(0, 16 if i % 2 == 0 else -16)
				_symbol(layer, key, point, point + Vector2(0, -10), 0.25, i * 0.045, 0.32, 0.48)
		&"venom_breath":
			_stream(layer, key, source, target, 7, 65, 50, 0.4)
			_ring(layer, key, target, 8, 20, 60, 0.4, 0.8)
		&"blazing_horns":
			for side in [-1, 1]:
				for i in range(5):
					_symbol(layer, key, source + Vector2(0, side * 30),
						target + Vector2(0, side * 8), 0.4, i * 0.055, 0.3, 0.55, side * 30)
			_ring(layer, key, target, 6, 5, 60, 0.4)
		&"furnace_burst":
			for i in range(9):
				_symbol(layer, key, target + Vector2((i - 4) * 12, 65),
					target + Vector2((i - 4) * 18, -65), 0.65, i * 0.04, 0.2, 0.6)
		&"burning_resolve":
			_ring(layer, key, target, 12, 80, 10, 0, 1.3)
			_symbol(layer, key, target, target + Vector2(0, -20), 0.4, 0.6, 0.4, 0.9)
		&"pressure_lance":
			for i in range(8):
				_symbol(layer, key, source + Vector2(-i * 10 * direction, 0),
					target + Vector2(40 * direction, 0), 0.45, i * 0.025, 0.48 - i * 0.035, 0.4)
		&"undertow":
			_ring(layer, key, target + Vector2(0, 25), 10, 70, 8, 0, -1.6)
			_stream(layer, key, target, target + Vector2(-50 * direction, 35), 4, 20)
		&"tidal_sweep":
			for i in range(10):
				_symbol(layer, key, target + Vector2(-90 * direction, 40),
					target + Vector2(90 * direction, 15), 0.65, i * 0.035, 0.35, 0.5, 25 + i * 4)
		&"toxic_glob":
			_symbol(layer, key, source, target, 0.6, 0, 0.65, 0.75, 95)
			_ring(layer, key, target, 7, 0, 65, 0.55)
		&"corrosive_slime":
			for i in range(7):
				_symbol(layer, key, target + Vector2((i - 3) * 16, -70),
					target + Vector2((i - 3) * 13, 55), 0.7, i * 0.055, 0.3, 0.2)
		&"slime_shield":
			_ring(layer, key, target, 12, 10, 65, 0, 0.25)
			_ring(layer, key, target, 12, 65, 65, 0.45, 0.5)
		&"ice_shard":
			for i in range(3):
				_symbol(layer, key, source + Vector2(0, (i - 1) * 20), target,
					0.38, i * 0.15, 0.5, 0.5, 0, PI * 0.5)
		&"winter_gust":
			for i in range(12):
				_symbol(layer, key, target + Vector2(-90 * direction, (i - 6) * 12),
					target + Vector2(90 * direction, (i - 6) * 8), 0.7, i * 0.03, 0.25, 0.35, 25, PI)
		&"thunder_quill":
			for i in range(5):
				_symbol(layer, key, source + Vector2(-i * 12 * direction, 30 - i * 15),
					target, 0.35, i * 0.07, 0.4, 0.5)
		&"static_field":
			for i in range(9):
				var offset := Vector2((i % 3 - 1) * 42, (i / 3 - 1) * 42)
				_symbol(layer, key, target + offset, target + offset * 0.8,
					0.5, i * 0.04, 0.2, 0.5)
		&"charged_guard":
			_ring(layer, key, target, 8, 65, 45, 0, PI * 0.5)
			_ring(layer, key, target, 8, 45, 65, 0.4, -PI * 0.5)
		&"rat_attack":
			_stream(layer, key, source, target, 6, 45, -15, 0.25)
		&"supreme_arm":
			_symbol(layer, key, target + Vector2(0, -100), target, 0.5, 0, 0.5, 1.3)
			_ring(layer, key, target, 7, 10, 85, 0.45)
		&"fortified_attack":
			_stream(layer, key, source, target, 3, 20, 0, 0.3)
			_ring(layer, key, source, 8, 65, 45, 0.35)
		&"sewer_storm":
			for i in range(12):
				_symbol(layer, key, target + Vector2((i - 6) * 15, -95),
					target + Vector2((i - 6) * 12 - 20 * direction, 45), 0.55, i * 0.04, 0.2, 0.4)
		_:
			_stream(layer, key, source, target, 3, 16)
