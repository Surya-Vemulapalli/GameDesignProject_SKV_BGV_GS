class_name GardenPlot
extends Node2D
## An empty garden plot Kelly can plant a seed packet in, once he has explained planting in the
## kitchen talk with Dahlia (Chapter1Intro.PLANTING_STARTED). Standing next to it and pressing "interact" asks which seeds to
## plant; the plot then shows a sprout. What's planted is saved in GameState.

## Which plot this is; each plot in the garden needs a different number.
@export var plot_index := 0
## Sprout picture for each seed kind (regions of Outdoor_Decor_Free.png).
const SPROUTS := {
	"carrot": Rect2(48, 16, 16, 16),
	"wheat": Rect2(80, 16, 16, 16),
}

@onready var sprout: Sprite2D = $Sprout


func _ready() -> void:
	add_to_group("interactable")
	_refresh()


func can_interact() -> bool:
	return GameState.has_flag(Chapter1Intro.PLANTING_STARTED) and Chapter1Intro.planted_in(plot_index).is_empty()


func interact() -> void:
	if not can_interact():
		return
	var kinds: Array = Chapter1Intro.SEED_PACKETS.keys()
	var options: Array = []
	var disabled: Array = []
	for i in kinds.size():
		var left := Chapter1Intro.seeds_left(kinds[i])
		options.append("%s (%d left)" % [Chapter1Intro.SEED_NAMES[kinds[i]], left])
		if left <= 0:
			disabled.append(i)
	options.append("Cancel")
	var picked := await DialogueBox.choose(Chapter1Intro.LINES.plant_which, options, disabled)
	if picked < 0 or picked >= kinds.size():
		return
	Chapter1Intro.plant(plot_index, kinds[picked])
	_refresh()


func _refresh() -> void:
	var kind := Chapter1Intro.planted_in(plot_index)
	sprout.visible = SPROUTS.has(kind)
	if sprout.visible:
		sprout.region_rect = SPROUTS[kind]
