extends Node2D
## Chapter 2 in the Overworld (see Chapter2Intro): the townsfolk Kelly asks about the thefts,
## the objective text, and the night camp-out where Crystowl and Bramble steal from the garden.
## Does nothing until Chapter 2 has started.

## Night tint for the camp-out.
@export var night_color := Color(0.38, 0.42, 0.7)
## Where the thieves come over the fence and where they head (a garden plot), in screen pixels.
@export var thieves_enter := Vector2(430, 340)
@export var thieves_target := Vector2(352, 500)
## Walking speeds (pixels per second). All movement goes around buildings, trees and other solid
## things (see WalkGrid), except that the pair climb over the backyard fence (fence_shapes).
@export var sneak_speed: float = 70.0
@export var flee_speed: float = 560.0
## How far they run to the right (east, toward the edge of town) when Kelly spots them.
@export var flee_distance: float = 900.0
## The backyard fence's collision shapes, which the pair climb over on the camp-out night.
@export var fence_shapes: Array[NodePath] = [^"../World/Collision/FenceTop", ^"../World/Collision/FenceLeft", ^"../World/Collision/FenceRight", ^"../World/Collision/FenceBottomLeft", ^"../World/Collision/FenceBottomRight"]
## Where the pair's feet are, below Crystowl's position, for finding their way around things.
@export var thieves_feet := Vector2(0, 14)
## How far behind Crystowl Bramble follows along her path, in screen pixels.
@export var follow_gap: float = 52.0
## After the camp-out the pair hide at each of these spots in turn: first behind the oak north of
## the road, then behind the oak west of the bar. When Kelly gets within found_distance they run
## east (chase_flee_distance at chase_flee_speed) and move on to the next spot.
@export var hideouts: Array[Vector2] = [Vector2(495, 45), Vector2(1180, 690)]
@export var found_distance: float = 120.0
## While hiding, Bramble tucks in this close behind Crystowl so the oak hides them both.
@export var hiding_gap: float = 28.0
## The Varkle that attacks after the thieves escape: where it charges in from (relative to Kelly),
## where it stops (relative to Kelly; it stops short if something's in the way), and how fast it
## charges (pixels per second).
@export var varkle_charge_from := Vector2(520, 0)
@export var varkle_stop_at := Vector2(70, 0)
@export var varkle_charge_speed: float = 560.0
@export var chase_flee_distance: float = 1400.0
@export var chase_flee_speed: float = 640.0
## The crop they take (hidden from then on).
@export var stolen_crop: NodePath = ^"../World/Crops/Carrot1"

const STOLEN_CROP_FLAG := "ch2_crop_stolen"

var busy := false
var _player: CharacterBody2D
var _objective: Label
var _veil: ColorRect
var _night: CanvasModulate
## Where Crystowl has been, newest last; Bramble walks along it follow_gap behind her.
var _trail: Array[Vector2] = []
var _line_active := false
## Walkable ground (see WalkGrid), built when first needed: everything solid, and the same but with
## the backyard fence passable.
var _grid: WalkGrid
var _fence_grid: WalkGrid

@onready var camp_spot: Node2D = $CampSpot
## The pair: the Thieves node is Crystowl's position (she leads); Bramble trails behind her.
@onready var thieves: Node2D = $Thieves
## TODO: crystowl_flap.png is a placeholder (frames made by folding the wing of her battle sprite).
@onready var crystowl: AnimatedSprite2D = $Thieves/Crystowl
@onready var bramble: AnimatedSprite2D = $Thieves/Bramble
## Attacks Kelly right after the thieves' first escape (see Chapter2Intro.VARKLE_WON).
@onready var varkle: Sprite2D = $Varkle
## The way out east to the outskirts (open once the thieves have run off that way).
@onready var outskirts_door: Area2D = $ToOutskirts


func _ready() -> void:
	thieves.hide()
	varkle.hide()
	if not Chapter2Intro.is_active():
		for child in get_children():
			child.queue_free()
		set_process(false)
		return
	_build_overlays()
	if GameState.has_flag(STOLEN_CROP_FLAG):
		_hide_stolen_crop()
	if _waiting_at_hideout():
		_place_at_hideout()
	await get_tree().process_frame
	_player = get_tree().get_first_node_in_group("player")
	if _varkle_in_the_way():
		_varkle_attacks()  # Back without having beaten it (e.g. a loaded save): it attacks again.


func _process(_delta: float) -> void:
	if busy and is_instance_valid(_player):
		_player.can_move = false
	if _objective:
		_objective.text = Chapter2Intro.objective()
		_objective.visible = not busy and not DialogueBox.is_open()
	if _line_active:
		_update_line()
	crystowl.play(&"fly" if _line_active else &"idle")  # Flaps while the pair are on the move.
	if varkle.visible:
		DepthSort.apply(varkle, 0)
	if thieves.visible:
		# Drawn in depth order, so trees and buildings cover them like they do Kelly, whether they're
		# hiding behind the oak or running past.
		DepthSort.apply(thieves, 30)
	if _waiting_at_hideout() and not busy and is_instance_valid(_player):
		if not _varkle_in_the_way() and _player.global_position.distance_to(current_hideout()) <= found_distance:
			_thieves_found()


func _varkle_in_the_way() -> bool:
	return _waiting_at_hideout() and not GameState.has_flag(Chapter2Intro.VARKLE_WON)


## A Varkle charges in from the right and attacks: a fight, Kelly alone, no running away.
## Coming back from the battle means he won.
func _varkle_attacks() -> void:
	busy = true
	var start := _player.global_position + varkle_charge_from
	var stop := _player.global_position + varkle_stop_at
	varkle.global_position = start
	varkle.flip_h = stop.x > start.x  # Enemy art faces left.
	varkle.show()
	_player.facing = "right" if stop.x > _player.global_position.x else "left"
	await WalkGrid.walk(varkle, _walk_grid(false), stop, varkle_charge_speed)
	await _say(Chapter2Intro.LINES.ch2_varkle)
	var enemies: Array[FighterStats] = [Chapter2Intro.VARKLE]
	var party: Array[FighterStats] = [Chapter2Intro.KELLY]
	GameState.start_battle(enemies, false, party, Chapter2Intro.VARKLE_WON)


## How many hiding spots Kelly has found them at so far.
func _hideouts_found() -> int:
	var count := 0
	while count < hideouts.size() and GameState.has_flag(Chapter2Intro.hideout_flag(count)):
		count += 1
	return count


## Where the pair are hiding now.
func current_hideout() -> Vector2:
	return hideouts[mini(_hideouts_found(), hideouts.size() - 1)]


func _waiting_at_hideout() -> bool:
	return GameState.has_flag(Chapter2Intro.THIEVES_SPOTTED) and not GameState.has_flag(Chapter2Intro.THIEVES_FOUND)


## The pair at their current hiding spot, single file, Crystowl in front (to the right, the way
## they'll run).
func _place_at_hideout() -> void:
	var spot := current_hideout()
	thieves.global_position = spot
	_start_line(Vector2.RIGHT)
	_line_active = false
	bramble.global_position = spot + Vector2(-hiding_gap, 14)
	thieves.show()


## Kelly finds them; they bolt to the right, east. Off-screen they hide at the next spot; after the
## last spot the chase east begins.
func _thieves_found() -> void:
	busy = true
	var index := _hideouts_found()
	await _say(Chapter2Intro.LINES["ch2_thieves_found" if index == 0 else "ch2_thieves_found_%d" % (index + 1)])
	# Bramble starts from where he's tucked in and falls back to the usual gap as they run.
	_trail = [bramble.global_position - Vector2(0, 14), thieves.global_position]
	_line_active = true
	await WalkGrid.walk(thieves, _walk_grid(false), thieves.global_position + Vector2(chase_flee_distance, 0), chase_flee_speed, thieves_feet)
	_line_active = false
	thieves.hide()
	GameState.set_flag(Chapter2Intro.hideout_flag(index))
	if index + 1 >= hideouts.size():
		GameState.set_flag(Chapter2Intro.THIEVES_FOUND)
	else:
		_place_at_hideout()  # Already at the next spot, out of sight.
	busy = false
	_player.can_move = true


## Starts the pair walking in a line heading in direction: Bramble just behind Crystowl.
func _start_line(direction: Vector2) -> void:
	var head := thieves.global_position
	_trail = [head - direction.normalized() * follow_gap, head]
	_line_active = true
	_face(crystowl, direction.x)
	_face(bramble, direction.x)
	_update_line()


## Keeps Bramble follow_gap behind Crystowl along the path she took, both facing the way they go.
func _update_line() -> void:
	var head := thieves.global_position
	var last: Vector2 = _trail.back()
	var moved := head - last
	if moved.length() > 0.5:
		_trail.append(head)
		_face(crystowl, moved.x)
	var spot := head
	var remaining := follow_gap
	for i in range(_trail.size() - 1, -1, -1):
		var step := spot.distance_to(_trail[i])
		if step >= remaining:
			spot = spot.move_toward(_trail[i], remaining)
			remaining = 0.0
			break
		remaining -= step
		spot = _trail[i]
	var bramble_moved := spot.x - bramble.global_position.x
	if absf(bramble_moved) > 0.1:
		_face(bramble, bramble_moved)
	bramble.global_position = spot + Vector2(0, 14)  # He's shorter; keep their feet level.
	while _trail.size() > 200:
		_trail.remove_at(0)


## Turns a sprite to face its direction of travel. Crystowl's art (a party portrait) faces right;
## Bramble's stand-in (an enemy sprite) faces left.
func _face(sprite: CanvasItem, dx: float) -> void:
	if absf(dx) <= 0.1:
		return
	var art_faces_right := sprite == crystowl
	sprite.flip_h = (dx < 0.0) if art_faces_right else (dx > 0.0)


## Called by the camp spot (group "interactable").
func start_camp_out() -> void:
	if busy:
		return
	busy = true
	await _say(Chapter2Intro.LINES.ch2_camp_start)
	await _fade(func() -> void:
		_night.color = night_color
		_night.visible = true
		_player.global_position = camp_spot.global_position + Vector2(0, 10)
		_player.facing = "up"
		_player.get_node("Camera2D").reset_smoothing()
	)
	await get_tree().create_timer(1.0).timeout
	# Crystowl and Bramble sneak over the fence to the garden, single file with Crystowl leading.
	thieves.global_position = thieves_enter
	_start_line(thieves_target - thieves_enter)
	thieves.show()
	await WalkGrid.walk(thieves, _walk_grid(true), thieves_target, sneak_speed, thieves_feet)
	await get_tree().create_timer(0.6).timeout
	GameState.set_flag(STOLEN_CROP_FLAG)
	_hide_stolen_crop()
	SoundEffects.play(&"item_pickup")
	await _say(Chapter2Intro.LINES.ch2_thieves_spotted)
	# They turn to run right: Bramble steps round behind Crystowl so she still leads the line.
	_line_active = false
	_face(crystowl, 1.0)
	_face(bramble, 1.0)
	var regroup := create_tween()
	regroup.tween_property(bramble, "global_position", thieves.global_position + Vector2(-follow_gap, 14), 0.3)
	await regroup.finished
	_start_line(Vector2.RIGHT)
	# Then off to the right, over the side fence and east out of town; the chase starts here.
	await WalkGrid.walk(thieves, _walk_grid(true), thieves.global_position + Vector2(flee_distance, 0), flee_speed, thieves_feet)
	_line_active = false
	thieves.hide()
	GameState.set_flag(Chapter2Intro.CAMPED)
	GameState.set_flag(Chapter2Intro.THIEVES_SPOTTED)
	await _say(Chapter2Intro.LINES.ch2_after_spotted)
	# Then a Varkle attacks. After the battle Overworld reloads in daylight with the pair hiding
	# behind the oak north of the road (see _ready).
	_varkle_attacks()


## The walkable ground, with the backyard fence passable or not. Kelly himself isn't an obstacle.
func _walk_grid(fence_passable: bool) -> WalkGrid:
	if fence_passable and _fence_grid == null:
		var fence: Array[Node] = []
		for path in fence_shapes:
			if has_node(path):
				fence.append(get_node(path))
		_fence_grid = WalkGrid.new(self, _player.bounds, [_player.get_rid()], fence)
	elif not fence_passable and _grid == null:
		_grid = WalkGrid.new(self, _player.bounds, [_player.get_rid()])
	return _fence_grid if fence_passable else _grid


func _say(lines: Array) -> void:
	await DialogueBox.show_lines(lines)
	_player.can_move = false


func _fade(change: Callable) -> void:
	var fade := create_tween()
	fade.tween_property(_veil, "color:a", 1.0, 0.4)
	await fade.finished
	change.call()
	await get_tree().create_timer(0.2).timeout
	var reveal := create_tween()
	reveal.tween_property(_veil, "color:a", 0.0, 0.4)
	await reveal.finished


func _hide_stolen_crop() -> void:
	var crop := get_node_or_null(stolen_crop) as CanvasItem
	if crop:
		crop.hide()


func _build_overlays() -> void:
	_night = CanvasModulate.new()
	_night.visible = false
	add_child(_night)
	var fade_layer := CanvasLayer.new()
	fade_layer.layer = 90
	add_child(fade_layer)
	_veil = ColorRect.new()
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.color = Color(0, 0, 0, 0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(_veil)
	var hud := CanvasLayer.new()
	add_child(hud)
	_objective = Label.new()
	_objective.position = Vector2(24, 16)
	_objective.add_theme_font_override("font", preload("res://assets/fonts/Tiny5.ttf"))
	_objective.add_theme_font_size_override("font_size", 25)
	_objective.add_theme_color_override("font_shadow_color", Color.BLACK)
	_objective.add_theme_constant_override("shadow_offset_x", 2)
	_objective.add_theme_constant_override("shadow_offset_y", 2)
	hud.add_child(_objective)
