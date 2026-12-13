class_name AreaTeleport
extends Node2D
## A glowing teleport point (Chapter 3); interact with it to travel.
## In an area's last scene before the boss (area_id set, see Chapter3Intro.AREAS) it sends Kelly
## back to the fork, and reaching it lets the fork's teleport point send him here later.
## At the fork (area_id empty) it lists the areas whose teleport point Kelly has reached.
## Kelly arrives at the Marker2D named arrival_spawn under the destination's "Spawns".

## Which area this point is in; leave empty for the fork's point.
@export var area_id := ""
@export var arrival_spawn := "FromTeleport"
## The glow's colour and size (radius in pixels).
@export var glow_color := Color(0.55, 0.85, 1.0)
@export var radius: float = 26.0

var _time := 0.0


func _ready() -> void:
	add_to_group("interactable")
	if not area_id.is_empty():
		GameState.set_flag(Chapter3Intro.warp_flag(area_id))


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_time * 3.0)
	for i in 4:
		var t := float(i) / 3.0
		var color := glow_color
		color.a = lerpf(0.5, 0.12, t) * (0.7 + 0.3 * pulse)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.5))  # Flattened onto the ground.
		draw_circle(Vector2.ZERO, radius * lerpf(0.4, 1.0, t) * (0.92 + 0.08 * pulse), color)
	draw_set_transform(Vector2.ZERO)
	draw_circle(Vector2(0, -6 - 4 * pulse), 4.0, Color(1, 1, 1, 0.8))


func can_interact() -> bool:
	return visible and not DialogueBox.is_open()


func interact() -> void:
	if not area_id.is_empty():
		SceneDoor.travel(get_tree(), Chapter3Intro.CROSSROADS, arrival_spawn, "down")
		return
	var ids: Array[String] = []
	var names: Array[String] = []
	for id: String in Chapter3Intro.AREAS:
		if GameState.has_flag(Chapter3Intro.warp_flag(id)):
			ids.append(id)
			names.append(Chapter3Intro.AREAS[id].name)
	if ids.is_empty():
		DialogueBox.show_lines([["Kelly", "It's glowing, but it doesn't lead anywhere yet."]])
		return
	var choice := await ChoiceMenu.pick(get_tree(), "Teleport to...", names)
	if choice >= 0:
		SceneDoor.travel(get_tree(), Chapter3Intro.AREAS[ids[choice]].warp_scene, arrival_spawn, "down")
