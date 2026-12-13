extends Node2D
## The null realm's entrance (Chapter 3): a magenta-and-black void with a cracked, glowing island
## to walk on, and pieces of Remi Town floating in the dark around it. There's no way back.
## The scenery is made here when the scene loads; the island's shape and the debris are set in the
## Inspector. TODO: the rest of the null realm (strong enemies, the Nightmare Dragon, Nexora).

## The walkable island's outline (screen pixels). Kelly can't step off it.
@export var island: PackedVector2Array = PackedVector2Array([Vector2(420, 260), Vector2(760, 170), Vector2(1150, 210), Vector2(1520, 150), Vector2(1900, 250), Vector2(2080, 520), Vector2(1960, 860), Vector2(2000, 1080), Vector2(1560, 1180), Vector2(1150, 1120), Vector2(720, 1190), Vector2(330, 1050), Vector2(250, 720), Vector2(300, 470)])
## Holes in the island (screen pixels): solid, like the ones in Remi Town.
@export var holes: Array[Rect2] = [Rect2(560, 420, 300, 170), Rect2(1380, 360, 360, 190), Rect2(1500, 760, 260, 160)]
## Pieces of Remi Town floating in the void: [texture, position, scale, rotation in degrees].
@export var debris: Array = [
	[preload("res://assets/images/town/House_Hay_1.png"), Vector2(150, 160), 1.0, -12.0],
	[preload("res://assets/images/town/House_Hay_2_Purple.png"), Vector2(2190, 140), 0.9, 9.0],
	[preload("res://assets/images/town/House_Hay_4_Brown.png"), Vector2(2200, 1150), 1.0, -6.0],
	[preload("res://assets/images/town/House_Hay_3.png"), Vector2(110, 1180), 0.8, 14.0],
	[preload("res://assets/images/town/House_Hay_2.png"), Vector2(1150, 40), 0.7, 4.0],
	[preload("res://assets/images/Oak_Tree.png"), Vector2(2230, 640), 1.2, 20.0],
	[preload("res://assets/images/Oak_Tree.png"), Vector2(80, 620), 1.0, -25.0],
]
@export var void_color := Color(0.05, 0.01, 0.08)
@export var ground_color := Color(0.17, 0.06, 0.21)
@export var glow_color := Color(1.0, 0.2, 0.85)

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = 11
	var back := ColorRect.new()
	back.color = void_color
	back.position = Vector2(-800, -800)
	back.size = Vector2(4000, 3000)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.z_index = -100
	add_child(back)
	_specks()
	for piece in debris:
		_debris(piece[0], piece[1], piece[2], piece[3])
	var floor_layer := Node2D.new()
	floor_layer.z_index = -50
	add_child(floor_layer)
	var ground := Polygon2D.new()
	ground.polygon = island
	ground.color = ground_color
	floor_layer.add_child(ground)
	var rim := _glow_line(floor_layer, island, 10.0)
	rim.closed = true
	for i in 14:
		var from := Vector2(_rng.randf_range(450, 1900), _rng.randf_range(300, 1050))
		if Geometry2D.is_point_in_polygon(from, island):
			_crack(floor_layer, from, _rng.randf() * TAU, 10)
	var solid := StaticBody2D.new()
	solid.name = "Edges"
	add_child(solid)
	var edge := CollisionPolygon2D.new()
	edge.build_mode = CollisionPolygon2D.BUILD_SEGMENTS
	var loop := island.duplicate()
	loop.append(island[0])
	edge.polygon = loop
	solid.add_child(edge)
	for rect in holes:
		_hole(floor_layer, solid, rect)


func _specks() -> void:
	var specks := CPUParticles2D.new()
	specks.position = Vector2(1152, 648)
	specks.amount = 120
	specks.lifetime = 6.0
	specks.preprocess = 6.0
	specks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	specks.emission_rect_extents = Vector2(1300, 760)
	specks.direction = Vector2(0, -1)
	specks.spread = 180.0
	specks.initial_velocity_min = 4.0
	specks.initial_velocity_max = 16.0
	specks.gravity = Vector2.ZERO
	specks.scale_amount_min = 2.0
	specks.scale_amount_max = 5.0
	var fade := Gradient.new()
	fade.set_color(0, Color(glow_color, 0.0))
	fade.add_point(0.5, Color(glow_color, 0.6))
	fade.set_color(1, Color(glow_color, 0.0))
	specks.color_ramp = fade
	specks.z_index = -90
	add_child(specks)


func _debris(texture: Texture2D, at: Vector2, size: float, degrees: float) -> void:
	var s := Sprite2D.new()
	s.texture = texture
	s.position = at
	s.scale = Vector2(size, size)
	s.rotation_degrees = degrees
	s.modulate = Color(0.85, 0.55, 0.95, 0.85)
	s.z_index = -80
	add_child(s)
	var bob := create_tween().set_loops()
	var drift := _rng.randf_range(10.0, 22.0)
	var time := _rng.randf_range(2.2, 3.6)
	bob.tween_property(s, "position:y", at.y - drift, time).set_trans(Tween.TRANS_SINE)
	bob.tween_property(s, "position:y", at.y, time).set_trans(Tween.TRANS_SINE)


func _glow_line(parent: Node, points: PackedVector2Array, width: float) -> Line2D:
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var line := Line2D.new()
	line.points = points
	line.width = width
	line.default_color = glow_color
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	line.material = add
	parent.add_child(line)
	return line


func _crack(parent: Node, from: Vector2, angle: float, segments: int) -> void:
	var points := PackedVector2Array([from])
	var at := from
	for i in segments:
		angle += _rng.randf_range(-0.6, 0.6)
		var next := at + Vector2.from_angle(angle) * _rng.randf_range(22.0, 44.0)
		if not Geometry2D.is_point_in_polygon(next, island):
			break
		at = next
		points.append(at)
	if points.size() > 1:
		_glow_line(parent, points, 6.0)


func _hole(parent: Node, body: StaticBody2D, rect: Rect2) -> void:
	var at := rect.get_center()
	var edge := PackedVector2Array()
	for i in 32:
		var a := TAU * i / 32
		edge.append(at + Vector2(cos(a) * rect.size.x / 2, sin(a) * rect.size.y / 2) * _rng.randf_range(0.86, 1.0))
	var pit := Polygon2D.new()
	pit.polygon = edge
	pit.color = void_color
	parent.add_child(pit)
	var rim := _glow_line(parent, edge, 6.0)
	rim.closed = true
	var shape := CollisionPolygon2D.new()
	var inner := PackedVector2Array()
	for p in edge:
		inner.append(at + (p - at) * 0.9)
	shape.polygon = inner
	body.add_child(shape)
