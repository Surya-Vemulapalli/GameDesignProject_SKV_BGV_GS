class_name IcePatch
extends Area2D
## Slippery ice: once the player starts moving on it, they slide in that direction and can't stop
## or turn until they leave the ice. Bumping into something stops the slide, so they can push off
## in a new direction (see overworld_player.gd).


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
