class_name WalkGrid
extends RefCounted
## The walkable ground of a scene, built from the same collision shapes that block the player, so
## scripted characters (cutscene movers that aren't physics bodies) can find a way around
## buildings, trees and fences instead of sliding through them. Positions are feet positions.

var _astar := AStarGrid2D.new()
var _area: Rect2


## area: the region to cover (e.g. the player's bounds). feet_size: the mover's footprint.
## exclude: bodies that shouldn't count as obstacles (e.g. the player, or the mover's own feet).
## passable: collision shape nodes the mover can get past anyway (e.g. a fence it climbs over).
func _init(world: Node2D, area: Rect2, exclude: Array[RID] = [], passable: Array[Node] = [], feet_size := Vector2(20, 8), cell_size := 16.0, mask := 1) -> void:
	_area = area
	_astar.region = Rect2i(0, 0, ceili(area.size.x / cell_size), ceili(area.size.y / cell_size))
	_astar.cell_size = Vector2(cell_size, cell_size)
	_astar.offset = area.position + Vector2(cell_size, cell_size) / 2.0
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()
	var shape := RectangleShape2D.new()
	shape.size = feet_size
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = mask
	query.collide_with_areas = false
	query.exclude = exclude
	var space := world.get_world_2d().direct_space_state
	for y in _astar.region.size.y:
		for x in _astar.region.size.x:
			query.transform = Transform2D(0.0, _astar.get_point_position(Vector2i(x, y)))
			for hit in space.intersect_shape(query, 8):
				if not _shape_node(hit) in passable:
					_astar.set_point_solid(Vector2i(x, y))
					break


## A walkable route from from to to, as points to walk through in order. If to can't be reached
## (inside something solid, or fenced off), the route ends at the closest point that can.
func find_path(from: Vector2, to: Vector2) -> PackedVector2Array:
	var start := _cell(from)
	var end := _cell(to)
	var start_was_solid := _astar.is_point_solid(start)
	_astar.set_point_solid(start, false)  # Don't get stuck if standing right against something.
	var cells := _astar.get_id_path(start, end, true)
	_astar.set_point_solid(start, start_was_solid)
	var path := PackedVector2Array([from])
	# Keep only the corners, so movement runs smoothly along straight stretches.
	for i in range(1, cells.size() - 1):
		if cells[i] - cells[i - 1] != cells[i + 1] - cells[i]:
			path.append(_astar.get_point_position(cells[i]))
	if cells.size() > 1:
		var last := cells[cells.size() - 1]
		path.append(to if last == end and _area.has_point(to) else _astar.get_point_position(last))
	return path


## Moves node (whose feet are feet_offset below its position) along a route to target at speed
## (pixels per second). Await it to wait until the walk is done.
static func walk(node: Node2D, grid: WalkGrid, target: Vector2, speed: float, feet_offset := Vector2.ZERO) -> void:
	var path := grid.find_path(node.global_position + feet_offset, target + feet_offset)
	var tween := node.create_tween()
	var at := node.global_position
	for i in range(1, path.size()):
		var next := path[i] - feet_offset
		tween.tween_property(node, "global_position", next, at.distance_to(next) / maxf(speed, 1.0))
		at = next
	if path.size() < 2:
		tween.tween_interval(0.0)
	await tween.finished


func _shape_node(hit: Dictionary) -> Node:
	var body := hit.collider as CollisionObject2D
	if body == null:
		return null
	return body.shape_owner_get_owner(body.shape_find_owner(hit.shape)) as Node


func _cell(point: Vector2) -> Vector2i:
	var local := (point - _area.position) / _astar.cell_size
	return Vector2i(clampi(floori(local.x), 0, _astar.region.size.x - 1), clampi(floori(local.y), 0, _astar.region.size.y - 1))


## For debugging: the grid as text, # for solid.
func dump() -> String:
	var text := ""
	for y in _astar.region.size.y:
		for x in _astar.region.size.x:
			text += "#" if _astar.is_point_solid(Vector2i(x, y)) else "."
		text += "\n"
	return text
