extends Node2D
## Visual followers retrace Kelly's path; they never block collision or interaction.

var _scene: Node
var _trail: Array[Vector2] = []
var _followers: Dictionary = {}
var _last_position := Vector2.INF
var _visible_bounds: Dictionary = {}
var _frame_heights: Dictionary = {}

## How each companion looks when following Kelly: [overworld frames, scale].
const LOOKS := {
	"elementa": [preload("res://assets/sprites/elementa_frames.tres"), 2.0],
	"torchy": [preload("res://assets/sprites/torchy_bar_frames.tres"), 0.5],
	"crystowl": [preload("res://assets/sprites/crystowl_flap_frames.tres"), 0.4],
	"bramble": [preload("res://assets/battle/enemies/sewer_rat_frames.tres"), 0.12],
	"laminar": [preload("res://assets/sprites/lizard_default_frames.tres"), 2.0],
	"oozui": [preload("res://assets/sprites/slime_frames.tres"), 2.0],
}
## Companions without facing animations whose art faces right (the rest face left).
const ART_FACES_RIGHT := ["crystowl"]

## Set by cutscenes that place the companions themselves (the ending); no followers while true.
var held_back := false

func _process(delta: float) -> void:
	var scene := get_tree().current_scene
	if scene != _scene:
		for follower in _followers.values():
			follower.queue_free()
		_followers.clear()
		_trail.clear()
		_last_position = Vector2.INF
		_scene = scene
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if not is_instance_valid(player) or not is_instance_valid(scene) or not scene.is_ancestor_of(player) or scene.scene_file_path == "res://scenes/Chapter1Ending.tscn" or held_back:
		hide()
		return
	show()
	if player.global_position.distance_to(_last_position) > 300:
		_trail.clear()
		for i in 80:
			_trail.append(player.global_position)
	if player.global_position.distance_to(_last_position) >= 3:
		_trail.push_front(player.global_position)
		if _trail.size() > 100:
			_trail.resize(100)
		_last_position = player.global_position
	var in_sewer: bool = player.get_script().resource_path == "res://scripts/sewer_player.gd"
	var dahlia_enabled := (GameState.has_flag("dahlia_following") and not Chapter2Intro.is_active()) or Chapter3Intro.dahlia_follows()
	var index := 1 if dahlia_enabled else 0
	# In the null realm (Chapter 3) the whole battle party walks with Kelly.
	var squad := Chapter3Intro.squad_follows()
	var ids: Array = ["elementa", "torchy"]
	if squad:
		ids = GameState.party.map(func(m: FighterStats) -> String: return String(m.character_id)).filter(func(c: String) -> bool: return LOOKS.has(c))
	for id: String in _followers.keys():
		if id != "dahlia" and not id in ids:
			_followers[id].queue_free()
			_followers.erase(id)
	for id in ids:
		# In Chapter 2 Kelly starts out alone, so Chapter 1's companions don't follow him (nor in
		# Chapter 3 before the null realm, where the party changes at the fork's sign-post).
		if not squad and (not GameState.has_flag("recruited_" + id) or Chapter2Intro.is_active()):
			if _followers.has(id):
				_followers[id].queue_free()
				_followers.erase(id)
			continue
		index += 1
		if not _followers.has(id):
			var sprite := AnimatedSprite2D.new()
			sprite.sprite_frames = LOOKS[id][0]
			sprite.scale = Vector2.ONE * float(LOOKS[id][1])
			sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			sprite.position = player.global_position
			add_child(sprite)
			_followers[id] = sprite
		var follower: AnimatedSprite2D = _followers[id]
		var target := _trail[mini(index * 18, _trail.size() - 1)]
		var movement := target - follower.position
		var facing := str(follower.get_meta("facing", str(player.get("facing"))))
		var moving_time := maxf(0.0, float(follower.get_meta("moving_time", 0.0)) - delta)
		if movement.length() > 0.1:
			facing = ("left" if movement.x < 0 else "right") if absf(movement.x) >= absf(movement.y) else ("up" if movement.y < 0 else "down")
			if in_sewer:
				facing = ("left" if movement.x < 0 else "right") if absf(movement.x) > 0.1 else str(player.get("facing"))
			moving_time = 0.12
		follower.set_meta("moving_time", moving_time)
		follower.set_meta("facing", facing)
		var animation := ("walk_" if moving_time > 0.0 else "idle_") + facing
		if not follower.sprite_frames.has_animation(animation):
			animation = "idle_" + facing
		var flip: bool = id == "torchy" and animation in ["walk_left", "walk_right"]
		if not follower.sprite_frames.has_animation(animation):
			# No facing animations (Crystowl, Bramble): flap or idle, turned the way they're going.
			animation = "fly" if moving_time > 0.0 and follower.sprite_frames.has_animation("fly") else "idle"
			flip = facing == ("left" if id in ART_FACES_RIGHT else "right")
		follower.flip_h = flip
		follower.play(animation)
		if in_sewer:
			_align_sewer_sprite(follower, player.get_node("AnimatedSprite2D"))
		follower.position = target
		DepthSort.apply(follower, 30)
	# Dahlia follows after the barbecue-wings lunch conversation (and in Chapter 3, from the
	# morning talk to the town hall). Bar.tscn already has
	# its own placed Wife sprite, so keep this trail follower out of that scene.
	var scene_has_dahlia := scene.find_child("Wife", true, false) != null
	if not dahlia_enabled or scene_has_dahlia:
		if _followers.has("dahlia"):
			_followers["dahlia"].queue_free()
			_followers.erase("dahlia")
	else:
		var dahlia_target: Vector2 = _trail[mini(18, _trail.size() - 1)]
		if not _followers.has("dahlia"):
			var dahlia := Sprite2D.new()
			dahlia.texture = preload("res://assets/sprites/Wife.png")
			dahlia.hframes = 4
			dahlia.scale = Vector2.ONE * 2.0
			dahlia.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			# Spawn directly at her trail spot so she doesn't face backward while catching up
			# from Kelly's current position on her first frame.
			dahlia.position = dahlia_target
			var facing := str(player.get("facing"))
			var initial_facing: String = facing if facing in ["down", "up", "left", "right"] else "down"
			dahlia.set_meta("facing", initial_facing)
			dahlia.frame = {"down": 0, "right": 1, "left": 2, "up": 3}.get(initial_facing, 3)
			add_child(dahlia)
			_followers["dahlia"] = dahlia
		var dahlia_follower: Sprite2D = _followers["dahlia"]
		var dahlia_movement := dahlia_target - dahlia_follower.position
		var dahlia_facing := str(dahlia_follower.get_meta("facing", str(player.get("facing"))))
		if dahlia_movement.length() > 0.1:
			dahlia_facing = ("left" if dahlia_movement.x < 0 else "right") if absf(dahlia_movement.x) >= absf(dahlia_movement.y) else ("up" if dahlia_movement.y < 0 else "down")
		dahlia_follower.set_meta("facing", dahlia_facing)
		dahlia_follower.frame = {"down": 0, "right": 1, "left": 2, "up": 3}.get(dahlia_facing, 0)
		dahlia_follower.position = dahlia_target
		DepthSort.apply(dahlia_follower, 30)


func sewer_companions_at_ground(ground_y: float) -> bool:
	if _scene != get_tree().current_scene:
		return false
	for id in ["elementa", "torchy"]:
		if not _followers.has(id):
			return false
		var follower: AnimatedSprite2D = _followers[id]
		# Sewer sprites have their visible feet aligned 60 pixels below their origin.
		if absf(follower.global_position.y + 60.0 - ground_y) > 4.0:
			return false
	return true


func _bounds(texture: Texture2D) -> Rect2:
	if not _visible_bounds.has(texture):
		_visible_bounds[texture] = Rect2(texture.get_image().get_used_rect())
	return _visible_bounds[texture]


func _max_height(frames: SpriteFrames) -> float:
	if not _frame_heights.has(frames):
		var height := 1.0
		for animation in frames.get_animation_names():
			for frame in frames.get_frame_count(animation):
				height = maxf(height, _bounds(frames.get_frame_texture(animation, frame)).size.y)
		_frame_heights[frames] = height
	return _frame_heights[frames]


func _align_sewer_sprite(sprite: AnimatedSprite2D, leader: AnimatedSprite2D) -> void:
	# Keep one scale throughout the walk cycle, but remove each frame's bottom padding.
	# Kelly's feet are 60 pixels below his origin in every sewer room.
	var height := _max_height(leader.sprite_frames) * leader.scale.y
	var sprite_scale := height / _max_height(sprite.sprite_frames)
	sprite.scale = Vector2.ONE * sprite_scale
	var texture := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	var bottom := _bounds(texture).end.y - texture.get_height() * 0.5
	sprite.offset.y = 60.0 / sprite_scale - bottom
