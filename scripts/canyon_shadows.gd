class_name CanyonShadows
extends Node2D
## Soft shadows that give the canyon some depth. Add as the last child of a canyon's World/Ground
## node: it draws over the ground (and under props and characters).
##  - Every cliff face (a "Wall..." sibling) casts a shadow that fades out on the ground below it.
##  - The left and right sides of raised ground ("Plateau...", "Mesa..." and "Cliff" siblings)
##    cast a shadow sideways wherever the ground next to them is lower.
##  - Every solid prop (a "Prop..." shape under World/Collision) gets a small shadow at its base.
##  - Every exit (a SceneDoor under the scene's "Doorways") darkens the ground leading out of the
##    map, so it reads as a passage into the distance.

@export var shadow_color := Color(0.18, 0.06, 0.04)
## Opacity of a cliff shadow right at the foot of the wall; it fades to nothing further down.
@export_range(0.0, 1.0) var cliff_shadow_alpha := 0.6
## How far a cliff shadow reaches below the wall, in the World's (unscaled) pixels.
@export var cliff_shadow_length := 28.0
## How far a shadow reaches sideways from the side of raised ground, in World pixels.
@export var side_shadow_length := 18.0
## Opacity of the shadow under each solid prop.
@export_range(0.0, 1.0) var prop_shadow_alpha := 0.3
## Prop shadow width relative to the prop's collision footprint.
@export var prop_shadow_width := 1.4
## Opacity of an exit's shadow right at the map edge.
@export_range(0.0, 1.0) var exit_shadow_alpha := 0.6
## How far an exit's shadow reaches into the map, in the World's (unscaled) pixels.
@export var exit_shadow_depth := 48.0
## Extra width on each side of the exit's doorway, faded out softly.
@export var exit_shadow_margin := 24.0

## Doors further than this from the map edge (World pixels) aren't edge exits.
const EDGE_DISTANCE := 40.0
## Raised-ground rectangles overhang their visible edge by this much on each side.
const RAISED_INSET := 6.0

var _cliffs: Array[Rect2] = []
## Each side shadow: [edge x, top y, bottom y, outward direction (-1 left, 1 right)].
var _sides: Array = []
var _props: Array[Rect2] = []
## Each exit: [doorway span along its edge (Rect2), inward direction (Vector2)].
var _exits: Array = []


func _ready() -> void:
	for sibling in get_parent().get_children():
		if sibling is Control and sibling.name.begins_with("Wall"):
			_cliffs.append(Rect2(sibling.position, sibling.size))
	var collision := get_parent().get_parent().get_node_or_null("Collision")
	if collision:
		for shape_node in collision.get_children():
			if shape_node is CollisionShape2D and shape_node.name.begins_with("Prop") and shape_node.shape is RectangleShape2D:
				var size: Vector2 = shape_node.shape.size
				_props.append(Rect2(shape_node.position - size / 2.0, size))
	_find_exits()
	_find_sides()
	queue_redraw()


## Finds the left/right edges of raised ground that drop down to lower ground.
func _find_sides() -> void:
	var raised: Array[Rect2] = []
	for sibling in get_parent().get_children():
		if not sibling is Control or "Fill" in sibling.name:
			continue  # Skip the "...Fill" texture layers drawn on top of each area.
		if sibling.name.begins_with("Plateau") or sibling.name.begins_with("Mesa") or sibling.name == "Cliff":
			raised.append(Rect2(sibling.position, sibling.size).grow(-RAISED_INSET))
	var scene := owner if owner else get_tree().current_scene
	var map := _map_rect(scene) if scene else Rect2()
	for area in raised:
		var level := _level_at(area.get_center(), raised)
		# The side runs down past the area's bottom edge to the foot of its cliff face, if any.
		# The cliff face also shows the area's true width (some textures don't fill their box).
		var bottom := area.end.y
		var left := INF
		var right := -INF
		for wall in _cliffs:
			if wall.position.x < area.end.x and wall.end.x > area.position.x and absf(wall.position.y - area.end.y) <= 12.0:
				bottom = maxf(bottom, wall.end.y)
				left = minf(left, wall.position.x)
				right = maxf(right, wall.end.x)
		if left == INF:
			left = area.position.x
			right = area.end.x
		for side in [-1, 1]:
			var x := left if side == -1 else right
			if map.size != Vector2.ZERO and (x <= map.position.x + 1.0 or x >= map.end.x - 1.0):
				continue  # The map border; nothing beyond it.
			# A bigger area with the same edge already casts this shadow.
			if raised.any(func(other: Rect2) -> bool: return other != area and other.encloses(area) and absf((other.position.x if side == -1 else other.end.x) - x) < 1.0):
				continue
			# Sample the ground just outside both the visible edge and the area's box.
			var outer := minf(x, area.position.x) if side == -1 else maxf(x, area.end.x)
			var beside := Vector2(outer + side * 2.0, area.get_center().y)
			if _level_at(beside, raised) < level:
				_sides.append([x, area.position.y, bottom, side])


## How high the ground is at a point: how many raised areas it is inside (0 = canyon floor).
func _level_at(point: Vector2, raised: Array[Rect2]) -> int:
	return raised.filter(func(area: Rect2) -> bool: return area.has_point(point)).size()


## Finds each doorway's rectangle (in this node's coordinates) and which map edge it is on.
func _find_exits() -> void:
	var scene := owner if owner else get_tree().current_scene
	var doorways := scene.get_node_or_null("Doorways") if scene else null
	var floor_rect := _map_rect(scene)
	if doorways == null or floor_rect.size == Vector2.ZERO:
		return
	for door in doorways.get_children():
		if not door is SceneDoor:
			continue
		for shape_node in door.get_children():
			if not (shape_node is CollisionShape2D and shape_node.shape is RectangleShape2D):
				continue
			var half: Vector2 = shape_node.shape.size / 2.0
			var rect := Rect2(to_local(shape_node.global_position - half), half * 2.0 / global_scale)
			var center := rect.get_center()
			var gaps := {
				Vector2.DOWN: center.y - floor_rect.position.y,
				Vector2.UP: floor_rect.end.y - center.y,
				Vector2.RIGHT: center.x - floor_rect.position.x,
				Vector2.LEFT: floor_rect.end.x - center.x,
			}
			var inward: Vector2 = gaps.keys().reduce(func(a, b): return a if gaps[a] <= gaps[b] else b)
			# Doors inside the map (like a cave mouth) already look like exits.
			if gaps[inward] <= EDGE_DISTANCE:
				_exits.append([rect, inward, floor_rect])


## The playable area: the camera limits, in this node's coordinates.
func _map_rect(scene: Node) -> Rect2:
	var camera := scene.get_node_or_null("Player/Camera2D") as Camera2D
	if camera == null:
		return Rect2()
	var top_left := to_local(Vector2(camera.limit_left, camera.limit_top))
	return Rect2(top_left, to_local(Vector2(camera.limit_right, camera.limit_bottom)) - top_left)


func _draw() -> void:
	var dark := Color(shadow_color, cliff_shadow_alpha)
	var clear := Color(shadow_color, 0.0)
	for wall in _cliffs:
		var top := wall.end.y
		var bottom := top + cliff_shadow_length
		draw_polygon(
			PackedVector2Array([Vector2(wall.position.x, top), Vector2(wall.end.x, top),
				Vector2(wall.end.x, bottom), Vector2(wall.position.x, bottom)]),
			PackedColorArray([dark, dark, clear, clear]))
	for side in _sides:
		var x: float = side[0]
		var out: float = x + side[3] * side_shadow_length
		draw_polygon(
			PackedVector2Array([Vector2(x, side[1]), Vector2(out, side[1]), Vector2(out, side[2]), Vector2(x, side[2])]),
			PackedColorArray([dark, clear, clear, dark]))
	for footprint in _props:
		_draw_ellipse(footprint.get_center() + Vector2(0, footprint.size.y * 0.3),
			Vector2(footprint.size.x * prop_shadow_width, maxf(footprint.size.y * 1.4, 5.0)) / 2.0,
			Color(shadow_color, prop_shadow_alpha))
	for exit in _exits:
		_draw_exit(exit[0], exit[1], exit[2])


## A shadow that is darkest at the map edge and fades inward, with softly faded sides.
func _draw_exit(door: Rect2, inward: Vector2, map: Rect2) -> void:
	var dark := Color(shadow_color, exit_shadow_alpha)
	var clear := Color(shadow_color, 0.0)
	var along := Vector2(inward.y, inward.x).abs()  # The direction the edge runs.
	# Point on the map edge under the doorway's center, and the doorway's span along that edge.
	var center := door.get_center()
	var edge := center
	if inward == Vector2.DOWN: edge.y = map.position.y
	elif inward == Vector2.UP: edge.y = map.end.y
	elif inward == Vector2.RIGHT: edge.x = map.position.x
	else: edge.x = map.end.x
	var half_span := (door.size * along).length() / 2.0
	var a := edge - along * half_span
	var b := edge + along * half_span
	var depth := inward * exit_shadow_depth
	var margin := along * exit_shadow_margin
	draw_polygon(PackedVector2Array([a, b, b + depth, a + depth]),
		PackedColorArray([dark, dark, clear, clear]))
	draw_polygon(PackedVector2Array([a - margin, a, a + depth, a - margin + depth]),
		PackedColorArray([clear, dark, clear, clear]))
	draw_polygon(PackedVector2Array([b, b + margin, b + margin + depth, b + depth]),
		PackedColorArray([dark, clear, clear, clear]))


func _draw_ellipse(center: Vector2, radius: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in 20:
		var angle := TAU * i / 20.0
		points.append(center + Vector2(cos(angle) * radius.x, sin(angle) * radius.y))
	draw_colored_polygon(points, color)
