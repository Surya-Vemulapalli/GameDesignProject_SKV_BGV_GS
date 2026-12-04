extends Control
## Shared abstract battle backdrop. Normal encounters drift; bosses rush outward.

@export_range(10, 300) var particle_count := 95
@export_range(10.0, 300.0) var travel_speed := 65.0
@export var normal_color := Color(0.25, 0.48, 0.43, 0.65)
@export var boss_color := Color(0.48, 0.28, 0.38, 0.7)

var outward := false
var direction := Vector2.RIGHT
var _positions: Array[Vector2] = []
var _depths: Array[float] = []
var _rng := RandomNumberGenerator.new()


func configure(is_boss: bool) -> void:
	outward = is_boss
	_rng.randomize()
	direction = Vector2.from_angle(_rng.randf_range(0.0, TAU))
	_positions.clear()
	_depths.clear()
	for index in particle_count:
		_positions.append(Vector2(_rng.randf(), _rng.randf()) * size)
		_depths.append(_rng.randf_range(0.4, 1.0))
	queue_redraw()


func _process(delta: float) -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return
	var center := size * 0.5
	for index in _positions.size():
		var position := _positions[index]
		if outward:
			position += (position - center) * delta * travel_speed / 70.0
			if not Rect2(Vector2.ZERO, size).has_point(position):
				position = center + Vector2.from_angle(_rng.randf_range(0.0, TAU)) * _rng.randf_range(4.0, 24.0)
		else:
			position += direction * travel_speed * _depths[index] * delta
			position = Vector2(wrapf(position.x, 0.0, size.x), wrapf(position.y, 0.0, size.y))
		_positions[index] = position
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.BLACK)
	var center := size * 0.5
	for index in _positions.size():
		var position := _positions[index]
		var depth := _depths[index]
		var motion := direction
		if outward:
			depth = clampf(position.distance_to(center) / maxf(size.length() * 0.5, 1.0), 0.08, 1.0)
			motion = (position - center).normalized()
		var width := 1.0 + floorf(depth * 3.0)
		var color := boss_color if outward else normal_color
		color.a *= depth
		draw_line(position - motion * depth * (24.0 if outward else 12.0), position, color, width)
		draw_rect(Rect2(position - Vector2.ONE * width * 0.5, Vector2.ONE * width), color.lightened(0.2))
