class_name DepthSort
extends Node2D
## Draws this object in front of things that stand higher up the screen and behind things lower
## down, judged by where it touches the ground. Attach to trees, buildings and other tall scenery;
## characters (Npc, the player) do the same every frame.
##
## Ground (floors, grass, roads, rugs) keeps z_index 0, so it's always drawn underneath.

## Distance in screen pixels from this node's position down to where it touches the ground.
@export var base_offset: float = 0.0


func _ready() -> void:
	DepthSort.apply(self, base_offset)


## Sets node's draw order from the screen y of its base (node position + base_offset).
static func apply(node: CanvasItem, base_offset: float) -> void:
	node.z_as_relative = false
	node.z_index = clampi(int(node.global_position.y + base_offset), 1, RenderingServer.CANVAS_ITEM_Z_MAX)
