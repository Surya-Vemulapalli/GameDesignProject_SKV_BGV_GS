extends Node2D
## A scene of the null realm (Chapter 3): a magenta-and-black void with a cracked, glowing island
## to walk on, pink crystals growing out of it, and pieces of Remi Town floating in the dark around
## it. Portals (the SceneDoors under "Rifts") lead to the next and previous scenes; the first
## scene has no way back to the town. The scenery is made here when the scene loads; the island's
## shape, holes, crystals and debris are set in the Inspector.
## TODO: the null realm's strong enemies and Cortexa.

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
## Where pink crystal clusters stand (screen pixels, where they touch the ground). They're solid.
@export var crystals: PackedVector2Array = PackedVector2Array()
## Seed for the cracks, debris bobbing and crystal shapes, so each scene looks the same every visit.
@export var scenery_seed := 11
## The scene's size in screen pixels (match the player's bounds and camera limits).
@export var realm_size := Vector2(2304, 1296)
## How many glowing cracks to try to draw per million square pixels of scene.
@export var cracks_per_megapixel := 5.0
## The void around the islands, tiled (from the team's Void Realm tileset).
@export var void_tile: Texture2D = preload("res://assets/images/null_realm/void_tile.png")
## The islands' ground, tiled (from the team's Void Realm tileset).
@export var ground_tile: Texture2D = preload("res://assets/images/null_realm/ground_tile.png")
## The portals on the rifts between scenes (from the team's Void Realm tileset).
@export var portal_tile: Texture2D = preload("res://assets/images/null_realm/portal_tile.png")
## How many screen pixels each tile pixel takes up.
@export var tile_scale := 2.0
## Tints the ground tile; darker keeps the crystals, cracks and rifts easy to see.
@export var ground_tint := Color(0.55, 0.5, 0.55)
## The inside of the holes in the islands.
@export var void_color := Color(0.0, 0.0, 0.0)
@export var glow_color := Color(1.0, 0.2, 0.85)
@export var crystal_color := Color(1.0, 0.45, 0.8)

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	var music := SceneMusic.new()
	music.stream = preload("res://assets/audio/Pristine_Null.mp3")
	music.volume_db = -10.0
	add_child(music)

	_rng.seed = scenery_seed
	var back := TextureRect.new()
	back.texture = void_tile
	back.stretch_mode = TextureRect.STRETCH_TILE
	back.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	back.position = Vector2(-800, -800)
	back.size = (realm_size + Vector2(1600, 1600)) / tile_scale
	back.scale = Vector2.ONE * tile_scale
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
	ground.texture = ground_tile
	ground.texture_scale = Vector2.ONE / tile_scale
	ground.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	ground.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ground.color = ground_tint
	floor_layer.add_child(ground)
	var rim := _glow_line(floor_layer, island, 10.0)
	rim.closed = true
	var bounds := Rect2(island[0], Vector2.ZERO)
	for p in island:
		bounds = bounds.expand(p)
	for i in roundi(cracks_per_megapixel * realm_size.x * realm_size.y / 1000000.0):
		var from := Vector2(_rng.randf_range(bounds.position.x, bounds.end.x), _rng.randf_range(bounds.position.y, bounds.end.y))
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
	for at in crystals:
		_crystal(solid, at)
	var rifts := get_node_or_null("Rifts")
	if rifts:
		for rift in rifts.get_children():
			_rift(rift)


func _specks() -> void:
	var specks := CPUParticles2D.new()
	specks.position = realm_size / 2
	specks.amount = roundi(120 * realm_size.x * realm_size.y / (2304.0 * 1296.0))
	specks.lifetime = 6.0
	specks.preprocess = 6.0
	specks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	specks.emission_rect_extents = realm_size / 2 + Vector2(150, 110)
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


## A cluster of glowing pink shards standing at `at`, with a small solid base.
func _crystal(body: StaticBody2D, at: Vector2) -> void:
	var cluster := Node2D.new()
	cluster.position = at
	add_child(cluster)
	DepthSort.apply(cluster, 0.0)
	var halo := Sprite2D.new()
	var glow := Gradient.new()
	glow.set_color(0, Color(crystal_color, 0.45))
	glow.set_color(1, Color(crystal_color, 0.0))
	var light := GradientTexture2D.new()
	light.gradient = glow
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(0.5, 0.5)
	light.fill_to = Vector2(1.0, 0.5)
	light.width = 128
	light.height = 128
	halo.texture = light
	halo.position = Vector2(0, -24)
	halo.scale = Vector2(1.3, 1.0)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	halo.material = add
	cluster.add_child(halo)
	var shards := _rng.randi_range(3, 5)
	for i in shards:
		var lean := _rng.randf_range(-0.45, 0.45) + (i - (shards - 1) / 2.0) * 0.25
		var tall := _rng.randf_range(34.0, 66.0)
		var wide := _rng.randf_range(9.0, 14.0)
		var foot := Vector2(_rng.randf_range(-16.0, 16.0), _rng.randf_range(-3.0, 3.0))
		var up := Vector2.from_angle(-PI / 2 + lean)
		var side := up.orthogonal()
		var tip := foot + up * tall
		var shard := Polygon2D.new()
		shard.polygon = PackedVector2Array([foot - side * wide / 2, foot - side * wide / 2 + up * tall * 0.75, tip, foot + side * wide / 2 + up * tall * 0.75, foot + side * wide / 2])
		shard.color = crystal_color.darkened(_rng.randf_range(0.0, 0.25))
		cluster.add_child(shard)
		var facet := Polygon2D.new()
		facet.polygon = PackedVector2Array([foot, foot + up * tall * 0.75, tip, foot + side * wide / 2 + up * tall * 0.75, foot + side * wide / 2])
		facet.color = crystal_color.lightened(0.45)
		cluster.add_child(facet)
	var pulse := cluster.create_tween().set_loops()
	var time := _rng.randf_range(1.4, 2.4)
	pulse.tween_property(halo, "modulate:a", 0.5, time).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(halo, "modulate:a", 1.0, time).set_trans(Tween.TRANS_SINE)
	var base := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(44, 16)
	base.shape = shape
	base.position = at + Vector2(0, -4)
	body.add_child(base)


## The portal (from the team's Void Realm tileset) standing on a SceneDoor, so the way onward
## (or back) is easy to see. Kelly steps into its base to go through.
func _rift(door: Node2D) -> void:
	var look := Sprite2D.new()
	look.texture = portal_tile
	look.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	look.centered = false
	look.scale = Vector2.ONE * tile_scale
	# Stand the portal's bottom edge on the door.
	var used := portal_tile.get_image().get_used_rect()
	look.offset = -Vector2(used.get_center().x, used.end.y)
	door.add_child(look)
	DepthSort.apply(look, 0.0)
	var throb := look.create_tween().set_loops()
	throb.tween_property(look, "modulate", Color(1.3, 1.3, 1.3), 0.9).set_trans(Tween.TRANS_SINE)
	throb.tween_property(look, "modulate", Color.WHITE, 0.9).set_trans(Tween.TRANS_SINE)
