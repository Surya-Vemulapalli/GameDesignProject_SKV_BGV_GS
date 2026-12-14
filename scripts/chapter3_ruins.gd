extends Node2D
## Remi Town after all five bosses are beaten (Chapter 3): Kelly comes back to find most of the
## town gone. Every building except Kelly's house disappears (with the market and the people), and
## holes open in the ground with glowing magenta cracks running from them, and magenta mist drifts
## where the buildings stood.
## The first time Kelly sees it, he reacts, and heads home to Dahlia (Chapter3Grief). Does nothing
## until all five treasures are found.
## TODO: the rift into the null realm comes later.

## Buildings and other things that vanish (paths from the Overworld root), including the fence
## around Kelly's yard. Kelly's house, garden and flower bed stay, and so do the trees the holes
## don't swallow.
@export var vanishing: Array[NodePath] = [^"../Chapter1Town", ^"../World/HouseHay3", ^"../World/Label", ^"../World/SeedStall", ^"../World/Elementa", ^"../World/Doorways/BarDoor", ^"../World/Doorways/TownHallDoor", ^"../World/FenceLayer", ^"../World/Collision/FenceTop", ^"../World/Collision/FenceLeft", ^"../World/Collision/FenceRight", ^"../World/Collision/FenceBottomLeft", ^"../World/Collision/FenceBottomRight"]
## Where the cracks start (screen pixels): where the town's buildings stood.
@export var crack_origins: Array[Vector2] = [Vector2(1820, 408), Vector2(1465, 712), Vector2(850, 780), Vector2(680, 167), Vector2(1160, 167), Vector2(1460, 167), Vector2(740, 1077), Vector2(1180, 1117), Vector2(710, 470), Vector2(1910, 167), Vector2(1520, 1117), Vector2(2060, 1117)]
## Kelly's house and garden (screen pixels): cracks stop short of it.
@export var home := Rect2(200, 330, 400, 560)
## Huge holes in the ground where the town stood (screen pixels), filling the blocks between the
## roads and kept clear of the roads, Kelly's house and the sewer manhole. Kelly can't walk into
## them; trees standing where a hole opens are gone.
@export var holes: Array[Rect2] = [Rect2(320, 40, 470, 180), Rect2(850, 45, 380, 170), Rect2(1450, 35, 520, 185), Rect2(2010, 40, 250, 170), Rect2(640, 440, 580, 400), Rect2(1460, 420, 580, 420), Rect2(380, 1050, 840, 210), Rect2(1460, 1050, 800, 210)]
## The cracks' glow colour, and how far each one runs (in segments).
@export var crack_color := Color(1.0, 0.2, 0.85)
@export var crack_length: int = 14
## How many particles of mist drift up from where each building stood.
@export var mist_amount: int = 26

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	if not Chapter3Intro.town_ruined():
		return
	for path in vanishing:
		var node := get_node_or_null(path)
		if node:
			_vanish(node)
	_rng.seed = 7
	# The cracks are in the ground: drawn just above it, under the trees, fences and house.
	var world := get_node("../World")
	var cracks := Node2D.new()
	cracks.name = "Cracks"
	cracks.scale = Vector2.ONE / world.scale  # Points are in screen pixels.
	world.add_child(cracks)
	world.move_child(cracks, world.get_node("Crops").get_index())
	for origin in crack_origins:
		_crack(cracks, origin, _rng.randf() * TAU, crack_length, 9.0)
		_crack(cracks, origin, _rng.randf() * TAU, crack_length / 2, 6.0)
		_mist(origin)
	var body_holes := StaticBody2D.new()
	body_holes.name = "Holes"
	add_child(body_holes)
	for rect in holes:
		_hole(cracks, body_holes, rect)
		_swallow_trees(rect)
	var pulse := create_tween().set_loops()
	pulse.tween_property(cracks, "modulate:a", 0.65, 1.4).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(cracks, "modulate:a", 1.0, 1.4).set_trans(Tween.TRANS_SINE)
	if not GameState.has_flag(Chapter3Intro.SAW_RUINS):
		await get_tree().create_timer(0.6).timeout
		Music.slow_to_half(4.0)
		var player := get_tree().get_first_node_in_group("player")
		if player:
			player.can_move = false
		await DialogueBox.show_lines(Chapter3Intro.LINES.ch3_ruined_town)
		GameState.set_flag(Chapter3Intro.SAW_RUINS)
		if is_instance_valid(player):
			player.can_move = true


## Hides node and takes away everything solid or usable in it.
func _vanish(node: Node) -> void:
	if node is CanvasItem:
		node.hide()
	for child in node.find_children("*", "", true, false) + [node]:
		if child is CollisionShape2D or child is CollisionPolygon2D:
			child.set_deferred("disabled", true)
		elif child is Area2D:
			child.set_deferred("monitoring", false)
		if child.is_in_group("npc") or child.is_in_group("interactable"):
			child.remove_from_group("npc")
			child.remove_from_group("interactable")


## A jagged crack: a walk of short segments, wobbling and branching now and then.
func _crack(parent: Node, from: Vector2, angle: float, segments: int, width: float) -> void:
	var points := PackedVector2Array([from])
	var at := from
	for i in segments:
		angle += _rng.randf_range(-0.6, 0.6)
		var next := at + Vector2.from_angle(angle) * _rng.randf_range(22.0, 44.0)
		if home.has_point(next):
			break
		at = next
		points.append(at)
		if segments > 4 and _rng.randf() < 0.18:
			_crack(parent, at, angle + _rng.randf_range(0.7, 1.3) * (1 if _rng.randf() < 0.5 else -1), segments / 3, width * 0.6)
	# A soft glow, the bright edge, and a hot core.
	if points.size() < 2:
		return
	for layer in [[width * 2.6, Color(crack_color, 0.25)], [width, crack_color], [maxf(width * 0.3, 1.5), Color(1, 0.85, 0.97)]]:
		var line := Line2D.new()
		line.points = points
		line.width = layer[0]
		line.default_color = layer[1]
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		var glow := CanvasItemMaterial.new()
		glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		line.material = glow
		parent.add_child(line)


## A hole in the ground: a dark, ragged pit with a glowing magenta rim, and solid.
func _hole(visuals: Node, body: StaticBody2D, rect: Rect2) -> void:
	var at := rect.get_center()
	var edge := PackedVector2Array()
	var count := 40
	for i in count:
		var a := TAU * i / count
		var r := Vector2(cos(a) * rect.size.x / 2, sin(a) * rect.size.y / 2) * _rng.randf_range(0.86, 1.0)
		edge.append(at + r)
	var glow := Polygon2D.new()
	glow.polygon = _scaled(edge, at, 1.07)
	glow.color = Color(crack_color, 0.3)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = add
	visuals.add_child(glow)
	var pit := Polygon2D.new()
	pit.polygon = edge
	pit.color = Color(0.1, 0.02, 0.12)
	visuals.add_child(pit)
	var depth := Polygon2D.new()
	depth.polygon = _scaled(edge, at + Vector2(0, 12), 0.72)
	depth.color = Color(0.03, 0.0, 0.05)
	visuals.add_child(depth)
	var rim := Line2D.new()
	rim.points = edge
	rim.closed = true
	rim.width = 7.0
	rim.default_color = crack_color
	rim.material = add
	visuals.add_child(rim)
	var shape := CollisionPolygon2D.new()
	shape.polygon = _scaled(edge, at, 0.9)
	body.add_child(shape)


## Trees standing where a hole opens fall in: hidden, with their trunk collision gone.
func _swallow_trees(rect: Rect2) -> void:
	for tree: Node2D in get_node("../World/Trees").get_children():
		var foot := tree.global_position + Vector2(0, 48)
		if rect.grow(30).has_point(foot):
			tree.hide()
			var trunk := get_node_or_null("../World/Collision/" + String(tree.name)) as CollisionShape2D
			if trunk:
				trunk.set_deferred("disabled", true)


func _scaled(points: PackedVector2Array, centre: Vector2, factor: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in points:
		out.append(centre + (p - centre) * factor)
	return out


func _mist(at: Vector2) -> void:
	var mist := CPUParticles2D.new()
	mist.position = at
	mist.amount = mist_amount
	mist.lifetime = 3.5
	mist.preprocess = 3.5
	mist.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	mist.emission_rect_extents = Vector2(120, 50)
	mist.direction = Vector2(0, -1)
	mist.spread = 30.0
	mist.initial_velocity_min = 8.0
	mist.initial_velocity_max = 22.0
	mist.gravity = Vector2(0, -6)
	mist.scale_amount_min = 6.0
	mist.scale_amount_max = 14.0
	var fade := Gradient.new()
	fade.set_color(0, Color(crack_color, 0.0))
	fade.add_point(0.3, Color(crack_color, 0.35))
	fade.set_color(1, Color(crack_color, 0.0))
	mist.color_ramp = fade
	add_child(mist)
