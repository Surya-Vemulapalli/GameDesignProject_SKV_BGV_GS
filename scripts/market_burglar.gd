class_name MarketBurglar
extends Sprite2D
## The burglar at the seed stall.
## - During the seed purchase, walk_in() has him walk in from the right to the stand, next to Kelly.
## - Right after Kelly wins the fight, he stands there, says his line and runs back off to the
##   right; then the slime vendor thanks Kelly and gives him 3 free packets of wheat seeds.
## Hidden the rest of the time, and gone for good once the fight is won.

const GROUP := &"market_burglar"

## Frames of Troublemaker.png.
const FRAME_FACE_RIGHT := 1
const FRAME_FACE_LEFT := 2
const FRAME_KNIFE := 4  # Facing left, knife out.

## Dialogue pose names (third entry of a Chapter1Intro line) and the frame each one shows.
const POSES := {"knife": FRAME_KNIFE}
const SPEAKER := "Burglar"

## How far to Kelly's right the burglar stands, in screen pixels.
@export var distance_from_player: float = 56.0
## How far (screen pixels) off to the right he walks in from / runs off to.
@export var offscreen_distance: float = 640.0
## Speeds (pixels per second) to walk in and to run away. He goes around buildings and other solid
## things on the way (see WalkGrid).
@export var walk_in_speed: float = 400.0
@export var run_speed: float = 640.0
## Distance from his position down to his feet, for drawing order (see DepthSort).
@export var feet_offset: float = 30.0
## Solid area at his feet (screen pixels), like other characters' (see Npc). Only solid while he's
## visible, so the hidden burglar never blocks the stall.
@export var feet_size := Vector2(28, 24)

var _feet: CollisionShape2D


func _ready() -> void:
	hide()
	add_to_group(GROUP)
	_add_feet_collision()
	DialogueBox.line_started.connect(_on_line_started)
	if GameState.has_flag(Chapter1Intro.MARKET_FIGHT_WON):
		queue_free()
		return
	if GameState.has_flag("market_battle_won"):
		await get_tree().process_frame  # Let the player be put back where it stood.
		_play_aftermath()


## On his own lines, shows the line's pose; without one he just stands facing Kelly.
func _on_line_started(speaker: String, pose: String) -> void:
	if not visible or speaker != SPEAKER:
		return
	frame = POSES.get(pose, FRAME_FACE_LEFT)


func _process(_delta: float) -> void:
	DepthSort.apply(self, feet_offset)


func _add_feet_collision() -> void:
	# Sizes are in screen pixels; undo the World node's 2x scale.
	var scale_factor := global_scale.abs()
	var rect := RectangleShape2D.new()
	rect.size = feet_size / scale_factor
	_feet = CollisionShape2D.new()
	_feet.shape = rect
	_feet.position = Vector2(0, feet_offset) / scale_factor
	_feet.disabled = true
	var body := StaticBody2D.new()
	body.name = "FeetCollision"
	body.add_child(_feet)
	add_child(body)
	visibility_changed.connect(func() -> void: _feet.set_deferred("disabled", not is_visible_in_tree()))


## Walks in from off-screen right to stand next to Kelly at the stand, facing him.
func walk_in() -> void:
	var player := _player()
	if player == null:
		return
	player.can_move = false
	var spot := player.global_position + Vector2(distance_from_player, 0)
	global_position = spot + Vector2(offscreen_distance, 0)
	frame = FRAME_FACE_LEFT
	show()
	global_position = _walk_grid(player).find_path(spot + Vector2(0, feet_offset), global_position + Vector2(0, feet_offset))[-1] - Vector2(0, feet_offset)  # A spot he can walk from.
	await WalkGrid.walk(self, _walk_grid(player), spot, walk_in_speed, Vector2(0, feet_offset))


func _play_aftermath() -> void:
	GameState.set_flag(Chapter1Intro.MARKET_FIGHT_WON)
	var player := _player()
	if player:
		player.can_move = false
		global_position = player.global_position + Vector2(distance_from_player, 0)
	frame = FRAME_FACE_LEFT
	show()
	await DialogueBox.show_lines(Chapter1Intro.LINES.burglar_flees)

	if player:
		player.can_move = false
	frame = FRAME_FACE_RIGHT
	if player:
		await WalkGrid.walk(self, _walk_grid(player), global_position + Vector2(offscreen_distance, 0), run_speed, Vector2(0, feet_offset))
	hide()

	var vendor := _find_vendor()
	if vendor and player:
		vendor._face_toward(player.global_position)
	GameState.set_flag(Chapter1Intro.GOT_FREE_WHEAT_SEEDS)
	await DialogueBox.show_lines(Chapter1Intro.LINES.slime_vendor_thanks)
	queue_free()


## The walkable ground; neither Kelly nor the burglar himself counts as an obstacle.
func _walk_grid(player: Node2D) -> WalkGrid:
	return WalkGrid.new(self, player.bounds, [player.get_rid(), (get_node("FeetCollision") as StaticBody2D).get_rid()], [], feet_size)


func _player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D


func _find_vendor() -> Node:
	for npc in get_tree().get_nodes_in_group("npc"):
		if npc.npc_id == "slime_vendor":
			return npc
	return null
