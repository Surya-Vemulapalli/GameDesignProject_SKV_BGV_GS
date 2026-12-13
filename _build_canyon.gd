extends SceneTree
# Temporary: builds the canyon scenes (Canyon1-6 and CanyonBoss). Delete after use.

const D := "res://assets/images/desert tileset/"
const T := "res://assets/images/terracotta-canyon-tileset-pixilart.png"
const PLANTS := "res://assets/images/green_plants-pixilart(32x32).png"
const BRIDGE := "res://assets/images/Bridge_Wood.png"
const RING_SOFT := Rect2(0, 96, 96, 96)
const RING_CRISP := Rect2(0, 0, 96, 96)
const FILL := Rect2(0, 0, 48, 48)
const FLOOR_TINT := Color(1.0, 0.72, 0.62)
const TRAIL_TINT := Color(1.0, 0.84, 0.8)
const ROCK_TINT := Color(1.0, 0.66, 0.56)
# Terracotta pieces (16px tiles on an 18px grid).
const CLAY := Rect2(92, 2, 16, 16)
const LIP := Rect2(2, 100, 16, 8)
const WALL := Rect2(2, 110, 16, 16)
const ARCH := Rect2(2, 128, 34, 34)
const BRIDGE_V := Rect2(58, 21, 28, 38)
const FACE := 40.0

var TWIGS := []
var BUSHES := []
var GRASS := []
var WEEDS := []
var MOUNDS := []
var ROCKS := []
var GREEN := [Rect2(0, 0, 32, 32), Rect2(34, 0, 32, 32), Rect2(0, 34, 32, 32), Rect2(34, 34, 32, 32)]
var STONES := []
var REMAINS := []

var _atlases := {}
var _template: Node
var _rng := RandomNumberGenerator.new()
var blocked: Array[Rect2] = []
var sroot: Node2D
var world: Node2D
var ground: Node2D
var props: Node2D
var collision: StaticBody2D
var W := 0.0
var H := 0.0
var _n := 0


func _atlas(tex: String, region: Rect2) -> Texture2D:
	if region.size == Vector2.ZERO:
		return load(tex)
	var key := tex + str(region)
	if not _atlases.has(key):
		var a := AtlasTexture.new()
		a.atlas = load(tex)
		a.region = region
		_atlases[key] = a
	return _atlases[key]


func _nine(tex: String, region: Rect2, rect: Rect2, margin: int, node_name: String, tint := Color.WHITE, margins := Vector4i(-1, -1, -1, -1)) -> NinePatchRect:
	var n := NinePatchRect.new()
	n.name = node_name
	n.texture = load(tex)
	n.region_rect = region
	for side in 4:
		n.set_patch_margin(side, margin if margins.x < 0 else margins[side])
	n.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	n.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.position = rect.position
	n.size = rect.size
	n.self_modulate = tint
	ground.add_child(n)
	return n


func _box(parent: Node, node_name: String, rect: Rect2) -> void:
	var shape := CollisionShape2D.new()
	shape.name = node_name
	var r := RectangleShape2D.new()
	r.size = rect.size
	shape.shape = r
	shape.position = rect.get_center()
	parent.add_child(shape)


func _marker(node_name: String, pos: Vector2) -> void:
	var m := Marker2D.new()
	m.name = node_name
	m.position = pos
	sroot.get_node("Spawns").add_child(m)


func _door_area(door_name: String, pos: Vector2, size: Vector2, target: String, target_spawn: String, facing: String) -> void:
	var door := Area2D.new()
	door.name = door_name
	door.set_script(load("res://scripts/scene_door.gd"))
	door.target_scene = target
	door.spawn_point = target_spawn
	door.arrival_facing = facing
	door.locked_lines = ""
	door.position = pos
	sroot.get_node("Doorways").add_child(door)
	_box(door, "CollisionShape2D", Rect2(-size / 2, size))


## A doorway on an edge of the scene (world units for at), plus the spawn just inside it.
func _edge_door(door_name: String, spawn_name: String, edge: String, at: float, target: String, target_spawn: String) -> void:
	var pos := Vector2.ZERO
	var size := Vector2(40, 192)
	var spawn := Vector2.ZERO
	var facing := ""
	match edge:
		"west":
			pos = Vector2(12, at * 2)
			spawn = Vector2(90, at * 2)
			facing = "left"
		"east":
			pos = Vector2(W * 2 - 12, at * 2)
			spawn = Vector2(W * 2 - 90, at * 2)
			facing = "right"
		"north":
			# Taller: the player is kept 32px inside the edge, and its feet are 26px lower.
			pos = Vector2(at * 2, 40)
			spawn = Vector2(at * 2, 130)
			size = Vector2(192, 64)
			facing = "up"
		"south":
			pos = Vector2(at * 2, H * 2 - 12)
			spawn = Vector2(at * 2, H * 2 - 100)
			size = Vector2(192, 40)
			facing = "down"
	if not target.is_empty():
		_door_area(door_name, pos, size, target, target_spawn, facing)
	_marker(spawn_name, spawn)


func _sprite(tex: String, region: Rect2, base: Vector2, solid := false, scale_by := 1.0) -> Sprite2D:
	var t := _atlas(tex, region)
	var sz := t.get_size() * scale_by
	var s := Sprite2D.new()
	s.name = "Prop%d" % _n
	s.texture = t
	s.scale = Vector2(scale_by, scale_by)
	s.position = base - Vector2(0, sz.y / 2)
	s.set_script(load("res://scripts/depth_sort.gd"))
	s.base_offset = sz.y - 2
	props.add_child(s)
	if solid:
		var w := sz.x * 0.7
		_box(collision, "Prop%d" % _n, Rect2(base.x - w / 2, base.y - 6, w, 6))
	_n += 1
	return s


func _free(rect: Rect2) -> bool:
	if rect.position.x < 4 or rect.end.x > W - 4 or rect.position.y < 0 or rect.end.y > H + 4:
		return false
	for b in blocked:
		if b.intersects(rect):
			return false
	return true


## list entries are [texture, region] (region zero = whole texture).
func _scatter(list: Array, count: int, solid := false) -> Array:
	var bases := []
	var tries := 0
	while bases.size() < count and tries < 5000:
		tries += 1
		var def: Array = list[_rng.randi() % list.size()]
		var sz: Vector2 = _atlas(def[0], def[1]).get_size()
		var base := Vector2(_rng.randf_range(0, W), _rng.randf_range(sz.y * 0.5, H))
		var fh := minf(sz.y, 18.0)
		var foot := Rect2(base.x - sz.x * 0.55, base.y - fh, sz.x * 1.1, fh)
		if _free(foot):
			blocked.append(foot.grow(2))
			_sprite(def[0], def[1], base, solid)
			bases.append(base)
	return bases


func _trail(points: Array, width := 64.0) -> void:
	var rects: Array[Rect2] = []
	var half := width / 2
	for i in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2(half, half)
		var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2(half, half)
		rects.append(Rect2(lo, hi - lo))
	for r in rects:
		_nine(D + "sand.png", RING_SOFT, r, 32, "Trail%d" % _n, TRAIL_TINT)
		_n += 1
		blocked.append(r.grow(8))
	for r in rects:
		_nine(D + "sand_3x3.png", FILL, r.grow(-9), 0, "TrailFill%d" % _n, TRAIL_TINT)
		_n += 1


## A terracotta cliff face: the clay lip along the top and the dark wall below it.
func _face(x: float, y: float, w: float, h: float) -> void:
	_nine(T, LIP, Rect2(x, y, w, 8), 0, "Lip%d" % _n)
	_nine(T, WALL, Rect2(x, y + 8, w, h - 8), 0, "Wall%d" % _n)
	_n += 1


## Raised rock: a red rock top with a terracotta cliff face along its south side.
func _mesa(rect: Rect2, face := true) -> void:
	var top := Rect2(rect.position, Vector2(rect.size.x, rect.size.y - (FACE if face else 0.0)))
	_nine(D + "slate.png", RING_CRISP, top.grow(6), 32, "Mesa%d" % _n, ROCK_TINT)
	_nine(D + "slate_3x3.png", FILL, top.grow(-4), 0, "MesaFill%d" % _n, ROCK_TINT)
	if face:
		_face(rect.position.x, top.end.y, rect.size.x, FACE)
	_box(collision, "Mesa%d" % _n, rect)
	blocked.append(rect.grow(10))
	_n += 1


## A drop into darkness; the far (north) side shows the cliff falling away.
func _chasm(rect: Rect2, gaps: Array = []) -> void:
	var dark := ColorRect.new()
	dark.name = "Chasm%d" % _n
	dark.color = Color(0.1, 0.05, 0.05)
	dark.position = rect.position
	dark.size = rect.size
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.add_child(dark)
	_face(rect.position.x, rect.position.y, rect.size.x, minf(FACE + 16, rect.size.y))
	# Collision, leaving gaps (x ranges) where bridges cross.
	var x := rect.position.x
	var spans: Array = gaps.duplicate()
	spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	for g: Vector2 in spans:
		if g.x > x:
			_box(collision, "Chasm%d_%d" % [_n, int(x)], Rect2(x, rect.position.y, g.x - x, rect.size.y))
		x = g.y
	if rect.end.x > x:
		_box(collision, "Chasm%d_%d" % [_n, int(x)], Rect2(x, rect.position.y, rect.end.x - x, rect.size.y))
	blocked.append(rect.grow(10))
	_n += 1


## A wooden bridge running north-south over a chasm.
func _bridge(x: float, y0: float, y1: float, width := 40.0) -> void:
	_nine(BRIDGE, BRIDGE_V, Rect2(x - width / 2, y0, width, y1 - y0), 0, "Bridge%d" % _n, Color.WHITE, Vector4i(0, 11, 0, 11))
	_n += 1


## Stairs: stacked clay lips over a dark backing, rect in world units.
func _stairs(rect: Rect2) -> void:
	var back := ColorRect.new()
	back.name = "StairsBack%d" % _n
	back.color = Color(0.22, 0.12, 0.1)
	back.position = rect.position
	back.size = rect.size
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.add_child(back)
	_nine(T, LIP, rect.grow_individual(-3, 0, -3, 0), 0, "Stairs%d" % _n)
	_n += 1


## A raised plateau Kelly can walk on. Its edges can't be stepped off and its south face can't be
## climbed, except by stairs: south_stairs (x centres) cut through the south face, north_stairs
## (x centres) go down over the north edge. top_tint tells levels apart.
func _plateau(rect: Rect2, south_stairs: Array, north_stairs: Array, top_tint: Color, north_open: Array = []) -> void:
	const STAIR_W := 40.0
	const WALL := 4.0
	var top := Rect2(rect.position, Vector2(rect.size.x, rect.size.y - FACE))
	_nine(D + "slate.png", RING_CRISP, top.grow(6), 32, "Plateau%d" % _n, top_tint)
	_nine(D + "slate_3x3.png", FILL, top.grow(-4), 0, "PlateauFill%d" % _n, top_tint)
	_face(rect.position.x, top.end.y, rect.size.x, FACE)
	var id := _n
	_n += 1
	# The south face: solid except the stair openings.
	var x := rect.position.x
	var cuts: Array = south_stairs.duplicate()
	cuts.sort()
	for sx: float in cuts:
		if sx - STAIR_W / 2 > x:
			_box(collision, "P%dFace%d" % [id, int(x)], Rect2(x, top.end.y, sx - STAIR_W / 2 - x, FACE))
		_stairs(Rect2(sx - STAIR_W / 2, top.end.y - 4, STAIR_W, FACE + 4))
		x = sx + STAIR_W / 2
	if rect.end.x > x:
		_box(collision, "P%dFace%d" % [id, int(x)], Rect2(x, top.end.y, rect.end.x - x, FACE))
	# The north edge: a thin wall, open where stairs go down.
	# north_open: plain openings with no stairs (e.g. into a cave mouth in a cliff behind).
	x = rect.position.x
	cuts = north_stairs + north_open
	cuts.sort()
	for sx: float in cuts:
		if sx - STAIR_W / 2 > x:
			_box(collision, "P%dNorth%d" % [id, int(x)], Rect2(x, top.position.y - WALL / 2, sx - STAIR_W / 2 - x, WALL))
		if sx in north_stairs:
			_stairs(Rect2(sx - STAIR_W / 2, top.position.y, STAIR_W, 36))
		x = sx + STAIR_W / 2
	if rect.end.x > x:
		_box(collision, "P%dNorth%d" % [id, int(x)], Rect2(x, top.position.y - WALL / 2, rect.end.x - x, WALL))
	# West and east edges.
	_box(collision, "P%dWest" % id, Rect2(rect.position.x - WALL / 2, top.position.y, WALL, top.size.y))
	_box(collision, "P%dEast" % id, Rect2(rect.end.x - WALL / 2, top.position.y, WALL, top.size.y))
	# Keep scenery off the edges and the stairs.
	for sx: float in south_stairs:
		blocked.append(Rect2(sx - 40, top.end.y - 40, 80, FACE + 80))
	for sx: float in north_stairs:
		blocked.append(Rect2(sx - 40, top.position.y - 40, 80, 120))
	blocked.append(Rect2(rect.position.x - 12, top.position.y - 12, rect.size.x + 24, 24))
	blocked.append(Rect2(rect.position.x - 12, top.end.y - 12, rect.size.x + 24, FACE + 24))
	blocked.append(Rect2(rect.position.x - 12, top.position.y, 24, top.size.y))
	blocked.append(Rect2(rect.end.x - 12, top.position.y, 24, top.size.y))


func _light(pos: Vector2, color: Color, scale_by: float, energy: float) -> void:
	var lights := world.get_node_or_null("Lights")
	if lights == null:
		lights = Node2D.new()
		lights.name = "Lights"
		world.add_child(lights)
	var tex := GradientTexture2D.new()
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	tex.gradient = g
	var l := PointLight2D.new()
	l.name = "Light%d" % _n
	_n += 1
	l.texture = tex
	l.texture_scale = scale_by
	l.color = color
	l.energy = energy
	l.position = pos
	lights.add_child(l)


func _begin(scene_name: String, w: float, h: float) -> void:
	W = w
	H = h
	_rng.seed = hash(scene_name)
	_n = 0
	blocked.clear()
	sroot = Node2D.new()
	sroot.name = scene_name
	world = Node2D.new()
	world.name = "World"
	world.scale = Vector2(2, 2)
	sroot.add_child(world)
	ground = Node2D.new()
	ground.name = "Ground"
	world.add_child(ground)
	_nine(D + "dry_dirt_3x3.png", FILL, Rect2(0, 0, W, H), 0, "Floor", FLOOR_TINT)
	collision = StaticBody2D.new()
	collision.name = "Collision"
	world.add_child(collision)
	props = Node2D.new()
	props.name = "Props"
	world.add_child(props)
	for n in ["Doorways", "Spawns"]:
		var c := Node2D.new()
		c.name = n
		sroot.add_child(c)


func _finish(path: String, start: String, encounters := true) -> void:
	if encounters:
		var enc := Node.new()
		enc.name = "Encounters"
		enc.set_script(load("res://scripts/field_encounters.gd"))
		var pool: Array[FighterStats] = [load("res://assets/battle/enemies/canyon_placeholder.tres")]
		enc.enemy_pool = pool
		sroot.add_child(enc)
	sroot.add_child(_template.get_node("AudioStreamPlayer").duplicate())
	var player: CharacterBody2D = _template.get_node("Player").duplicate()
	player.position = sroot.get_node("Spawns/" + start).position
	player.bounds = Rect2(0, 0, W * 2, H * 2)
	var cam: Camera2D = player.get_node("Camera2D")
	cam.limit_right = int(W * 2)
	cam.limit_bottom = int(H * 2)
	sroot.add_child(player)
	for c in _all(sroot):
		if c != sroot:
			c.owner = sroot
	var ps := PackedScene.new()
	print("PACK ", path, " ", ps.pack(sroot), " save ", ResourceSaver.save(ps, path), " size ", W * 2, "x", H * 2, " nodes ", _n)


func _all(n: Node) -> Array:
	var out := [n]
	for c in n.get_children():
		out.append_array(_all(c))
	return out


func _decor(dry: int, green: int, rocks: int) -> void:
	_scatter(GREEN.map(func(r: Rect2) -> Array: return [PLANTS, r]), green, true)
	_scatter(STONES, rocks / 3, true)
	_scatter(ROCKS + MOUNDS, rocks)
	_scatter(TWIGS + BUSHES + GRASS + WEEDS, dry)
	_scatter(REMAINS, dry / 6)


func _initialize() -> void:
	await process_frame
	for k in 4:
		var x := 92 + 18 * k
		TWIGS.append([T, Rect2(x, 20, 16, 16)])
		BUSHES.append([T, Rect2(x, 38, 16, 16)])
		GRASS.append([T, Rect2(x, 56, 16, 16)])
		WEEDS.append([T, Rect2(x, 74, 16, 16)])
		MOUNDS.append([T, Rect2(x, 94, 16, 16)])
		ROCKS.append([T, Rect2(x, 110, 16, 16)])
	for f in ["decor_stone_large1", "decor_stone_large2", "decor_stone_medium1", "decor_stone_medium2"]:
		STONES.append([D + f + ".png", Rect2()])
	for i in range(1, 5):
		REMAINS.append([D + "decor_remains%d.png" % i, Rect2()])
	_template = load("res://scenes/Outskirts.tscn").instantiate()
	var P := "res://scenes/Canyon%d.tscn"
	var v := func(x: float, y: float) -> Vector2: return Vector2(x, y)

	# 1: Switchbacks down a tall cliff, between ledges that jut out from alternate sides.
	_begin("Canyon1", 576, 1296)
	for r in [Rect2(0, 200, 420, 120), Rect2(156, 480, 420, 120), Rect2(0, 760, 420, 120), Rect2(156, 1040, 420, 120)]:
		_mesa(r)
	_trail([v.call(100, -40), v.call(100, 140), v.call(500, 140), v.call(500, 420), v.call(76, 420), v.call(76, 700),
		v.call(500, 700), v.call(500, 980), v.call(76, 980), v.call(76, 1220), v.call(476, 1220), v.call(476, 1340)])
	_edge_door("ToPrev", "FromPrev", "north", 100, "", "")
	_edge_door("ToNext", "FromNext", "south", 476, P % 2, "FromPrev")
	_decor(40, 6, 20)
	_finish(P % 1, "FromPrev")

	# 2: A chasm cuts across the canyon; a wooden bridge carries the trail over it.
	_begin("Canyon2", 1152, 864)
	var chasm := Rect2(-8, 400, 1168, 120)
	_chasm(chasm, [Vector2(556, 596)])
	_bridge(576, chasm.position.y - 6, chasm.end.y + 6)
	_trail([v.call(300, -40), v.call(300, 250), v.call(576, 250), v.call(576, 380)])
	_trail([v.call(576, 540), v.call(576, 680), v.call(860, 680), v.call(860, 904)])
	_mesa(Rect2(760, 60, 300, 200))
	_mesa(Rect2(60, 600, 260, 180))
	_edge_door("ToPrev", "FromPrev", "north", 300, P % 1, "FromNext")
	_edge_door("ToNext", "FromNext", "south", 860, P % 3, "FromPrev")
	_decor(40, 8, 22)
	_finish(P % 2, "FromPrev")

	# 3 (maze): Two levels of plateau. The way out is on the upper level, in the north-east.
	# Of the two stairs up from the canyon floor, the east one leads to a fenced-off dead end.
	_begin("Canyon3", 1152, 864)
	var lower := Color(1.0, 0.66, 0.56)
	var upper := Color(1.0, 0.82, 0.72)
	_plateau(Rect2(360, 0, 792, 600), [460.0, 1060.0], [], lower)
	_plateau(Rect2(560, 0, 592, 380), [640.0], [], upper)
	_mesa(Rect2(800, 380, 40, 180), false)  # The ridge that fences off the dead end.
	_mesa(Rect2(0, 0, 220, 140))
	_edge_door("ToPrev", "FromPrev", "west", 680, P % 2, "FromNext")
	_edge_door("ToNext", "FromNext", "north", 1000, P % 4, "FromPrev")
	_decor(44, 10, 24)
	_finish(P % 3, "FromPrev")

	# 4: A narrow slot canyon; jagged outcrops force the trail to weave.
	_begin("Canyon4", 1728, 324)
	_mesa(Rect2(0, 0, 1728, 70))
	_mesa(Rect2(0, 270, 1728, 54), false)
	for r in [Rect2(300, 60, 120, 90), Rect2(900, 60, 140, 100), Rect2(1400, 60, 100, 90)]:
		_mesa(r)
	for r in [Rect2(600, 180, 130, 100), Rect2(1150, 170, 140, 110)]:
		_mesa(r, false)
	_trail([v.call(-40, 200), v.call(560, 200), v.call(560, 120), v.call(860, 120), v.call(860, 215), v.call(1100, 215),
		v.call(1100, 115), v.call(1360, 115), v.call(1360, 215), v.call(1770, 215)])
	_edge_door("ToPrev", "FromPrev", "west", 200, P % 3, "FromNext")
	_edge_door("ToNext", "FromNext", "east", 215, P % 5, "FromPrev")
	_decor(28, 4, 16)
	_finish(P % 4, "FromPrev")

	# 5 (maze): A plateau stretches right across the basin. Climb it from the north and go down the
	# far side; ridges split its top, and only the eastern section has stairs down both sides.
	_begin("Canyon5", 1152, 1152)
	_plateau(Rect2(0, 420, 1152, 300), [600.0, 1060.0], [150.0, 980.0], Color(1.0, 0.66, 0.56))
	_mesa(Rect2(400, 420, 40, 260), false)
	_mesa(Rect2(760, 420, 40, 260), false)
	blocked.append(Rect2(0, 140, 140, 120))  # Keep the arrival spots clear.
	blocked.append(Rect2(840, 1040, 120, 112))
	var made := 0
	var tries := 0
	while made < 12 and tries < 3000:
		tries += 1
		var size := Vector2(_rng.randf_range(40, 72), _rng.randf_range(70, 110)).snapped(Vector2(4, 4))
		var r := Rect2(Vector2(_rng.randf_range(10, W - size.x - 10), _rng.randf_range(10, H - size.y - 10)), size)
		if _free(r.grow(14)):
			_mesa(r)
			made += 1
	print("hoodoos ", made)
	_edge_door("ToPrev", "FromPrev", "west", 200, P % 4, "FromNext")
	_edge_door("ToNext", "FromNext", "south", 900, P % 6, "FromPrev")
	_decor(40, 10, 20)
	_finish(P % 5, "FromPrev")

	# 6 (maze): The cave mouth is in a great cliff, up on a ledge. Two stairs climb to the ledge,
	# but a ridge splits it, and only the eastern stairs reach the cave.
	_begin("Canyon6", 1152, 648)
	var cliff := Rect2(300, 0, 852, 200)
	var arch_x := 760.0
	_plateau(Rect2(300, 200, 852, 200), [420.0, 1000.0], [], Color(1.0, 0.66, 0.56), [arch_x])
	_mesa(Rect2(560, 200, 40, 160), false)
	var top := Rect2(cliff.position, Vector2(cliff.size.x, cliff.size.y - FACE))
	_nine(D + "slate.png", RING_CRISP, top.grow(6), 32, "Cliff", ROCK_TINT)
	_nine(D + "slate_3x3.png", FILL, top.grow(-4), 0, "CliffFill", ROCK_TINT)
	_face(cliff.position.x, top.end.y, cliff.size.x, FACE)
	blocked.append(cliff.grow(10))
	var arch := Sprite2D.new()
	arch.name = "CaveMouth"
	arch.texture = _atlas(T, ARCH)
	arch.scale = Vector2(3, 3)
	arch.position = Vector2(arch_x, cliff.end.y - ARCH.size.y * 3 / 2)
	ground.add_child(arch)
	_box(collision, "CliffWest", Rect2(cliff.position, Vector2(arch_x - 30 - cliff.position.x, cliff.size.y)))
	_box(collision, "CliffEast", Rect2(arch_x + 30, 0, cliff.end.x - arch_x - 30, cliff.size.y))
	_box(collision, "CliffTop", Rect2(arch_x - 30, 0, 60, cliff.size.y - 30))
	_mesa(Rect2(0, 0, 160, 120))
	_chasm(Rect2(-8, 560, 1168, 96))
	_edge_door("ToPrev", "FromPrev", "north", 200, P % 5, "FromNext")
	_door_area("ToNext", Vector2(arch_x * 2, (cliff.end.y - 14) * 2), Vector2(80, 48), "res://scenes/CanyonBoss.tscn", "FromPrev", "up")
	_marker("FromNext", Vector2(arch_x * 2, (cliff.end.y + 60) * 2))
	_decor(36, 8, 20)
	_finish(P % 6, "FromPrev")

	# Boss chamber inside the cave: dark clay, glowing with heat.
	_begin("CanyonBoss", 576, 324)
	_nine(T, CLAY, Rect2(0, 0, W, H), 0, "ClayFloor")
	_face(0, 0, W, 72)
	_box(collision, "BackWall", Rect2(0, 0, W, 72))
	blocked.append(Rect2(0, 0, W, 80))
	for r in [Rect2(120, 110, 40, 80), Rect2(120, 230, 40, 70), Rect2(300, 100, 44, 76), Rect2(320, 236, 40, 70)]:
		_mesa(r)
	_scatter(ROCKS + MOUNDS, 14)
	_scatter(WEEDS + TWIGS, 8)
	var boss := AnimatedSprite2D.new()
	boss.name = "Boss"
	var frames: SpriteFrames = load("res://assets/battle/enemies/sewer_bat_frames.tres")
	boss.sprite_frames = frames
	var anim: StringName = frames.get_animation_names()[0]
	boss.animation = anim
	boss.autoplay = anim
	var tex_h := float(frames.get_frame_texture(anim, 0).get_height())
	var boss_scale := 140.0 / tex_h
	boss.scale = Vector2(boss_scale, boss_scale)
	boss.modulate = Color(1.0, 0.55, 0.25)  # TODO: placeholder art (an orange bat).
	boss.position = Vector2(860, 330)
	boss.set_script(load("res://scripts/depth_sort.gd"))
	boss.base_offset = 70
	sroot.add_child(boss)
	var talk := Node2D.new()
	talk.name = "Talk"
	talk.position = Vector2(0, 60 / boss_scale)
	talk.set_script(load("res://scripts/chapter1_story_interactable.gd"))
	talk.kind = "fiery_moth"
	boss.add_child(talk)
	var body := StaticBody2D.new()
	body.name = "BossCollision"
	sroot.add_child(body)
	_box(body, "CollisionShape2D", Rect2(810, 370, 100, 34))
	for p in [Vector2(430, 165), Vector2(240, 150), Vector2(520, 280), Vector2(60, 260)]:
		_light(p, Color(1.0, 0.5, 0.15), 1.2 if p.x == 430 else 0.6, 0.9 if p.x == 430 else 0.6)
	var mood := CanvasModulate.new()
	mood.name = "Mood"
	mood.color = Color(0.45, 0.35, 0.33)
	sroot.add_child(mood)
	_edge_door("ToPrev", "FromPrev", "west", 176, P % 6, "FromNext")
	sroot.set_script(load("res://scripts/canyon_boss.gd"))
	sroot.boss_stats = load("res://assets/battle/enemies/fiery_moth.tres")
	_finish("res://scenes/CanyonBoss.tscn", "FromPrev", false)
	quit()
