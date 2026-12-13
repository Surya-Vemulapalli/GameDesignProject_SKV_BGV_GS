class_name IcePatch
extends Area2D
## Slippery ice: once the player starts moving on it, they slide in that direction and can't stop
## or turn until they leave the ice. Bumping into something stops the slide, so they can push off
## in a new direction (see overworld_player.gd).
## Puzzle ice (puzzle_cell set) is a grid of square cells starting at this node's position: slides
## only go straight along the grid, lined up with the cell centres, so a slide always ends in the
## same place. Random encounters don't happen on puzzle ice.

## Size of the puzzle grid's cells in this node's units (0 = ordinary ice, no grid).
@export var puzzle_cell: float = 0.0


func _ready() -> void:
	add_to_group("ice")
	body_entered.connect(func(body: Node) -> void: _update(body))
	body_exited.connect(func(body: Node) -> void: _update(body))


## The ice patch the body is standing on, or null.
static func under(body: Node2D) -> IcePatch:
	for ice: IcePatch in body.get_tree().get_nodes_in_group("ice"):
		if ice.overlaps_body(body):
			return ice
	return null


func _update(body: Node) -> void:
	if not body.is_in_group("player") or not "on_ice" in body:
		return
	body.on_ice = IcePatch.under(body) != null


## Called when the player starts a slide in direction on this ice; returns the direction to slide.
## On puzzle ice the slide goes straight along one axis, with the player's feet centred in their
## row or column of cells.
func start_slide(player: Node2D, direction: Vector2) -> Vector2:
	if puzzle_cell <= 0.0 or direction == Vector2.ZERO:
		return direction
	var axis := Vector2(signf(direction.x), 0) if absf(direction.x) >= absf(direction.y) else Vector2(0, signf(direction.y))
	var feet_node := player.get_node_or_null("Feet") as Node2D
	var feet_offset := feet_node.position if feet_node else Vector2.ZERO
	var feet := player.global_position + feet_offset
	var origin := global_position
	var cell := puzzle_cell * global_scale.x
	if axis.x != 0.0:
		feet.y = origin.y + (floorf((feet.y - origin.y) / cell) + 0.5) * cell
	else:
		feet.x = origin.x + (floorf((feet.x - origin.x) / cell) + 0.5) * cell
	player.global_position = feet - feet_offset
	return axis
