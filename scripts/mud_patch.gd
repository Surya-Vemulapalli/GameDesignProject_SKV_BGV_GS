class_name MudPatch
extends Area2D
## Thick mud: while the player's feet are in it, they walk slower and random encounters
## (field_encounters.gd) come more often.

## Player speed in the mud, as a fraction of normal speed.
@export_range(0.1, 1.0, 0.05) var speed_multiplier: float = 0.5
## How much faster encounters come per distance walked in the mud (1.2 = 20% more often).
@export var encounter_multiplier: float = 1.2


func _ready() -> void:
	add_to_group("mud")
	body_entered.connect(func(body: Node) -> void: _update(body))
	body_exited.connect(func(body: Node) -> void: _update(body))


## The mud patch the body is standing in, or null.
static func under(body: Node2D) -> MudPatch:
	for mud: MudPatch in body.get_tree().get_nodes_in_group("mud"):
		if mud.overlaps_body(body):
			return mud
	return null


func _update(body: Node) -> void:
	if not body.is_in_group("player") or not "speed_scale" in body:
		return
	var mud := MudPatch.under(body)
	body.speed_scale = mud.speed_multiplier if mud else 1.0
