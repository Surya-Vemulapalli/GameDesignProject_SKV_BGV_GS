extends SceneTree
# Temporary: builds the desert scenes (Desert1-6 and DesertBoss). Delete after use.

const D := "res://assets/images/desert tileset/"
const S := "res://assets/images/DesertTomb_FreeSampler/tiles/"
const TRAIL_WIDTH := 64.0
const RING_SOFT := Rect2(0, 96, 96, 96)   # Ragged-edged ring in Glionox's terrain sheets.
const RING_CRISP := Rect2(0, 0, 96, 96)   # Crisp-edged ring.
const FILL := Rect2(0, 0, 48, 48)          # One of the seamless _3x3 fills.

var CACTI := []
var SMALL_CACTI := []
var BUSHES := []
var IRISES := []
var REMAINS := []
var STONES_BIG := []
var STONES_SMALL := []
var PALMS := []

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


func _nine(tex: String, region: Rect2, rect: Rect2, margin: int, node_name: String, parent: Node = null) -> NinePatchRect:
	var n := NinePatchRect.new()
	n.name = node_name
	n.texture = load(tex)
	n.region_rect = region
	for side in 4:
		n.set_patch_margin(side, margin)
	n.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	n.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.position = rect.position
	n.size = rect.size
	(parent if parent else ground).add_child(n)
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


## A doorway on an edge of the scene (world units for at), plus the spawn just inside it.
func _edge_door(door_name: String, spawn_name: String, edge: String, at: float, target: String, target_spawn: String) -> void:
	var door := Area2D.new()
	door.name = door_name
	door.set_script(load("res://scripts/scene_door.gd"))
	door.target_scene = target
	door.spawn_point = target_spawn
	door.locked_lines = ""
	var size := Vector2(40, 192)
	var spawn := Vector2.ZERO
	match edge:
		"west":
			door.position = Vector2(12, at * 2)
			spawn = Vector2(90, at * 2)
			door.arrival_facing = "left"
		"east":
			door.position = Vector2(W * 2 - 12, at * 2)
			spawn = Vector2(W * 2 - 90, at * 2)
			door.arrival_facing = "right"
		"north":
			door.position = Vector2(at * 2, 12)
			spawn = Vector2(at * 2, 100)
			size = Vector2(192, 40)
			door.arrival_facing = "up"
		"south":
			door.position = Vector2(at * 2, H * 2 - 12)
			spawn = Vector2(at * 2, H * 2 - 100)
			size = Vector2(192, 40)
			door.arrival_facing = "down"
	if not target.is_empty():
		sroot.get_node("Doorways").add_child(door)
		_box(door, "CollisionShape2D", Rect2(-size / 2, size))
	else:
		door.free()
	_marker(spawn_name, spawn)


func _sprite(tex: String, base: Vector2, solid := false, trunk := false, scale_by := 1.0) -> Sprite2D:
	var t: Texture2D = load(tex)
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
		var w := sz.x * (0.3 if trunk else 0.7)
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


func _scatter(list: Array, count: int, solid := false, trunk := false, area := Rect2()) -> Array:
	if area.size == Vector2.ZERO:
		area = Rect2(0, 0, W, H)
	var bases := []
	var tries := 0
	while bases.size() < count and tries < 5000:
		tries += 1
		var tex: String = list[_rng.randi() % list.size()]
		var sz: Vector2 = load(tex).get_size()
		var base := Vector2(_rng.randf_range(area.position.x, area.end.x), _rng.randf_range(area.position.y + sz.y * 0.5, area.end.y))
		var fh := minf(sz.y, 20.0)
		var foot := Rect2(base.x - sz.x * 0.55, base.y - fh, sz.x * 1.1, fh)
		if _free(foot):
			blocked.append(foot.grow(2))
			_sprite(tex, base, solid, trunk)
			bases.append(base)
	return bases


func _trail(points: Array, terrain: String, ring := RING_SOFT, width := TRAIL_WIDTH) -> void:
	var rects: Array[Rect2] = []
	var half := width / 2
	for i in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var lo := Vector2(minf(a.x, b.x), minf(a.y, b.y)) - Vector2(half, half)
		var hi := Vector2(maxf(a.x, b.x), maxf(a.y, b.y)) + Vector2(half, half)
		rects.append(Rect2(lo, hi - lo))
	for i in rects.size():
		_nine(D + terrain + ".png", ring, rects[i], 32, "Trail%d" % _n)
		_n += 1
		blocked.append(rects[i].grow(8))
	for i in rects.size():
		_nine(D + terrain + "_3x3.png", FILL, rects[i].grow(-9), 0, "TrailFill%d" % _n)
		_n += 1


## A patch of another ground (dunes, slate...), walkable.
func _patch(rect: Rect2, terrain: String, ring := RING_SOFT) -> void:
	_nine(D + terrain + ".png", ring, rect, 32, "Patch%d" % _n)
	_nine(D + terrain + "_3x3.png", FILL, rect.grow(-9), 0, "PatchFill%d" % _n)
	_n += 1


## An impassable rock mass: a sandstone top with a cliff face along its south side.
func _mesa(rect: Rect2, face := true) -> void:
	var top := Rect2(rect.position, Vector2(rect.size.x, rect.size.y - (32 if face else 0)))
	_nine(D + "sandstone.png", RING_CRISP, top.grow(6), 32, "Mesa%d" % _n)
	_nine(D + "sandstone_3x3.png", FILL, top.grow(-4), 0, "MesaFill%d" % _n)
	if face:
		_nine(S + "sandstone_wall.png", Rect2(0, 0, 16, 16), Rect2(rect.position.x, top.end.y, rect.size.x, 32), 0, "MesaFace%d" % _n)
	_box(collision, "Mesa%d" % _n, rect)
	blocked.append(rect.grow(10))
	_n += 1


func _lake(rect: Rect2) -> void:
	var water := ColorRect.new()
	water.name = "Lake%d" % _n
	water.color = Color(0.22, 0.56, 0.68)
	water.position = rect.position
	water.size = rect.size
	water.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.add_child(water)
	_nine(D + "sand_to_water.png", RING_CRISP, rect.grow(16), 32, "Shore%d" % _n)
	_box(collision, "Lake%d" % _n, rect.grow(-6))
	blocked.append(rect.grow(18))
	_n += 1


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


func _begin(scene_name: String, w: float, h: float, base := "sand") -> void:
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
	_nine(D + base + "_3x3.png", FILL, Rect2(0, 0, W, H), 0, "Sand")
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
		var pool: Array[FighterStats] = [load("res://assets/battle/enemies/desert_placeholder.tres")]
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


func _decor(cacti: int, bushes: int, stones: int, remains: int, palms: int) -> void:
	_scatter(PALMS, palms, true, true)
	_scatter(CACTI, cacti, true)
	_scatter(SMALL_CACTI, cacti / 2, true)
	_scatter(STONES_BIG, stones / 3, true)
	_scatter(STONES_SMALL, stones)
	_scatter(BUSHES, bushes)
	_scatter(REMAINS, remains)


func _initialize() -> void:
	await process_frame
	for i in range(1, 6):
		for tint in ["", "_pink", "_white"]:
			CACTI.append(D + "decor_cactus%d%s.png" % [i, tint])
	for i in range(1, 3):
		for tint in ["", "_pink", "_white"]:
			SMALL_CACTI.append(D + "decor_cactus_small%d%s.png" % [i, tint])
	for i in range(1, 5):
		BUSHES.append(D + "decor_dead_bush%d.png" % i)
		REMAINS.append(D + "decor_remains%d.png" % i)
		STONES_SMALL.append(D + "decor_stone_small%d.png" % i)
	BUSHES.append(D + "decor_dead_bush_small.png")
	for i in range(1, 9):
		IRISES.append(D + "decor_iris%d.png" % i)
		PALMS.append(D + "tree_palm%d.png" % i)
	STONES_BIG = [D + "decor_stone_large1.png", D + "decor_stone_large2.png", D + "decor_stone_medium1.png", D + "decor_stone_medium2.png"]
	_template = load("res://scenes/Outskirts.tscn").instantiate()
	var P := "res://scenes/Desert%d.tscn"
	var v := func(x: float, y: float) -> Vector2: return Vector2(x, y)

	# 1: A long east-west strip of dunes; the trail winds east.
	_begin("Desert1", 1728, 324)
	for r in [Rect2(60, 20, 260, 90), Rect2(560, 200, 300, 110), Rect2(1000, 30, 240, 90), Rect2(1440, 220, 260, 96)]:
		_patch(r, "sandstone")
	_trail([v.call(-40, 210), v.call(380, 210), v.call(380, 110), v.call(820, 110), v.call(820, 240), v.call(1300, 240), v.call(1300, 150), v.call(1770, 150)], "dry_dirt")
	_edge_door("ToPrev", "FromPrev", "west", 210, "", "")
	_edge_door("ToNext", "FromNext", "east", 150, P % 2, "FromPrev")
	_decor(26, 22, 18, 7, 4)
	_finish(P % 1, "FromPrev")

	# 2: A tall north-south canyon between sandstone walls; climb north.
	_begin("Desert2", 576, 972)
	_mesa(Rect2(0, 0, 150, 972))
	_mesa(Rect2(426, 0, 150, 972))
	_mesa(Rect2(150, 300, 110, 90))
	_mesa(Rect2(320, 600, 106, 100))
	_patch(Rect2(160, 60, 250, 160), "slate")
	_trail([v.call(288, 1010), v.call(288, 860), v.call(220, 860), v.call(220, 520), v.call(340, 520), v.call(340, 200), v.call(288, 200), v.call(288, -40)], "dry_dirt")
	_edge_door("ToPrev", "FromPrev", "south", 288, P % 1, "FromNext")
	_edge_door("ToNext", "FromNext", "north", 288, P % 3, "FromPrev")
	_decor(10, 18, 26, 6, 0)
	_finish(P % 2, "FromPrev")

	# 3: A big square of open dunes with a ruined plaza in the middle.
	_begin("Desert3", 900, 900)
	for r in [Rect2(40, 60, 300, 160), Rect2(620, 640, 240, 200), Rect2(80, 380, 200, 180)]:
		_patch(r, "sandstone")
	var plaza := Rect2(520, 400, 240, 200)
	_patch(plaza, "cobbled_sandstone", RING_CRISP)
	blocked.append(plaza.grow(6))
	for corner in [plaza.position + Vector2(16, 24), Vector2(plaza.end.x - 16, plaza.position.y + 24), Vector2(plaza.position.x + 16, plaza.end.y - 4), plaza.end - Vector2(16, 4)]:
		_sprite(S + "obelisk.png", corner, true, false, 2.0)
	_sprite(S + "sarcophagus.png", plaza.get_center() + Vector2(0, 16), true, false, 2.0)
	_trail([v.call(200, 940), v.call(200, 640), v.call(450, 640), v.call(450, 250), v.call(940, 250)], "dry_dirt")
	_edge_door("ToPrev", "FromPrev", "south", 200, P % 2, "FromNext")
	_edge_door("ToNext", "FromNext", "east", 250, P % 4, "FromPrev")
	_scatter(PALMS, 7, true, true, Rect2(40, 40, 300, 200))
	_decor(34, 30, 24, 10, 3)
	_finish(P % 3, "FromPrev")

	# 4: An L-shaped turn around a big mesa that fills the north-west.
	_begin("Desert4", 1152, 648)
	_mesa(Rect2(0, 0, 820, 380))
	_mesa(Rect2(420, 580, 160, 68))
	_trail([v.call(-40, 514), v.call(986, 514), v.call(986, -40)], "dry_dirt")
	_edge_door("ToPrev", "FromPrev", "west", 514, P % 3, "FromNext")
	_edge_door("ToNext", "FromNext", "north", 986, P % 5, "FromPrev")
	_patch(Rect2(860, 120, 260, 150), "slate")
	_decor(22, 20, 20, 8, 3)
	_finish(P % 4, "FromPrev")

	# 5: A winding pass: two sandstone walls force an S-shaped route.
	_begin("Desert5", 1152, 648)
	_mesa(Rect2(220, 150, 240, 498))
	_mesa(Rect2(640, 0, 240, 500))
	_trail([v.call(110, 690), v.call(110, 75), v.call(550, 75), v.call(550, 575), v.call(1016, 575), v.call(1016, 110), v.call(1190, 110)], "dry_dirt")
	_edge_door("ToPrev", "FromPrev", "south", 110, P % 4, "FromNext")
	_edge_door("ToNext", "FromNext", "east", 110, P % 6, "FromPrev")
	_decor(14, 18, 24, 8, 0)
	_finish(P % 5, "FromPrev")

	# 6: An oasis basin: a lake ringed by palms inside cliff walls, with a gap in the east cliff.
	_begin("Desert6", 1152, 648)
	_mesa(Rect2(0, 0, 1152, 40), false)
	_mesa(Rect2(0, 180, 60, 468))
	_mesa(Rect2(0, 600, 1152, 48), false)
	_mesa(Rect2(1080, 40, 72, 250))
	_mesa(Rect2(1080, 370, 72, 230))
	# The gap: a dark crack in the east cliff, flanked by obelisks.
	var crack := ColorRect.new()
	crack.name = "Gap"
	crack.color = Color(0.08, 0.05, 0.03)
	crack.position = Vector2(1090, 290)
	crack.size = Vector2(62, 80)
	crack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground.add_child(crack)
	blocked.append(Rect2(1000, 270, 152, 120))
	_sprite(S + "obelisk.png", Vector2(1064, 296), true, false, 2.0)
	_sprite(S + "obelisk.png", Vector2(1064, 380), true, false, 2.0)
	var lake := Rect2(420, 220, 320, 200)
	_lake(lake)
	_trail([v.call(-40, 110), v.call(300, 110), v.call(300, 520), v.call(900, 520), v.call(900, 330), v.call(1110, 330)], "dry_dirt")
	_edge_door("ToPrev", "FromPrev", "west", 110, P % 5, "FromNext")
	var gap_door := Area2D.new()
	gap_door.name = "ToNext"
	gap_door.set_script(load("res://scripts/scene_door.gd"))
	gap_door.target_scene = "res://scenes/DesertBoss.tscn"
	gap_door.spawn_point = "FromPrev"
	gap_door.arrival_facing = "right"
	gap_door.locked_lines = ""
	gap_door.position = Vector2(1124 * 2, 330 * 2)
	sroot.get_node("Doorways").add_child(gap_door)
	_box(gap_door, "CollisionShape2D", Rect2(-30, -70, 60, 140))
	_marker("FromNext", Vector2(1020 * 2, 330 * 2))
	for i in 14:  # Palms ring the lake.
		var a := TAU * i / 14.0
		var p := lake.get_center() + Vector2(cos(a) * (lake.size.x / 2 + 50), sin(a) * (lake.size.y / 2 + 44))
		var foot := Rect2(p.x - 14, p.y - 12, 28, 12)
		if _free(foot):
			blocked.append(foot)
			_sprite(PALMS[i % PALMS.size()], p, true, true)
	_scatter(IRISES, 22, false, false, lake.grow(80))
	_decor(10, 10, 10, 3, 4)
	_finish(P % 6, "FromPrev")

	# Boss chamber inside the gap: a sandstone tomb with pools, lit by the water's glow.
	_begin("DesertBoss", 576, 324, "cobbled_sandstone")
	_nine(S + "sandstone_wall.png", Rect2(0, 0, 16, 16), Rect2(0, 0, 576, 64), 0, "BackWall")
	_box(collision, "BackWall", Rect2(0, 0, 576, 64))
	blocked.append(Rect2(0, 0, 576, 70))
	for pool in [Rect2(150, 100, 96, 64), Rect2(150, 220, 96, 64)]:
		var water := ColorRect.new()
		water.name = "Pool%d" % _n
		water.color = Color(0.2, 0.6, 0.72)
		water.position = pool.position
		water.size = pool.size
		water.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ground.add_child(water)
		_nine(D + "cobbled_sandstone_to_water.png", RING_CRISP, pool.grow(16), 32, "PoolRim%d" % _n)
		_box(collision, "Pool%d" % _n, pool.grow(-4))
		blocked.append(pool.grow(20))
		_light(pool.get_center(), Color(0.3, 0.9, 1.0), 0.8, 0.6)
		_n += 1
	for p in [Vector2(40, 110), Vector2(40, 300), Vector2(320, 110), Vector2(320, 300)]:
		_sprite(S + "obelisk.png", p, true, false, 2.0)
		blocked.append(Rect2(p - Vector2(20, 30), Vector2(40, 34)))
	for p in [Vector2(90, 120), Vector2(90, 300)]:
		_sprite(S + "sarcophagus.png", p, true, false, 2.0)
	_sprite(S + "treasure_chest.png", Vector2(540, 120), true, false, 2.0)
	_scatter(STONES_SMALL, 8)
	_scatter(REMAINS, 4)
	var boss := Sprite2D.new()
	boss.name = "Boss"
	boss.texture = load("res://assets/images/DesertTomb_FreeSampler/icons/scarab.png")
	boss.scale = Vector2(8, 8)  # TODO: placeholder art (the sampler's scarab icon).
	boss.position = Vector2(860, 340)
	boss.set_script(load("res://scripts/depth_sort.gd"))
	boss.base_offset = 60
	sroot.add_child(boss)
	var talk := Node2D.new()
	talk.name = "Talk"
	talk.position = Vector2(-6, 6)
	talk.set_script(load("res://scripts/chapter1_story_interactable.gd"))
	talk.kind = "aquatic_scarab"
	boss.add_child(talk)
	var body := StaticBody2D.new()
	body.name = "BossCollision"
	sroot.add_child(body)
	_box(body, "CollisionShape2D", Rect2(810, 360, 100, 40))
	_light(Vector2(430, 170), Color(0.35, 0.95, 1.0), 1.3, 0.8)
	var mood := CanvasModulate.new()
	mood.name = "Mood"
	mood.color = Color(0.55, 0.5, 0.45)
	sroot.add_child(mood)
	_edge_door("ToPrev", "FromPrev", "west", 176, P % 6, "FromNext")
	sroot.set_script(load("res://scripts/desert_boss.gd"))
	sroot.boss_stats = load("res://assets/battle/enemies/aquatic_scarab.tres")
	_finish("res://scenes/DesertBoss.tscn", "FromPrev", false)
	quit()
