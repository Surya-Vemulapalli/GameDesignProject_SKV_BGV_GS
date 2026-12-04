class_name Npc
extends Node2D
## A character the player can talk to. Attach to the character's Sprite2D or AnimatedSprite2D.
## The player talks to the nearest Npc within its talk_distance by pressing "interact".

## Which character this is; Chapter1Intro picks the dialogue by this id.
@export var npc_id := ""

## Distance in screen pixels from this character's position down to its feet. Used to draw it
## in front of / behind the player (see DepthSort) and to place its feet collision.
@export var feet_offset: float = 30.0
## Size in screen pixels of the solid area, centred on the character's feet, that the player
## can't walk through. Set to zero to let the player walk through this character.
@export var feet_size := Vector2(28, 24)

## Frame order of the character sprite sheets (Wife.png, Kid_boy.png, Kid_girl.png).
const DIRECTION_FRAMES := ["down", "right", "left", "up"]


func _ready() -> void:
	add_to_group("npc")
	if Chapter1Intro.has_left(npc_id):
		queue_free()
		return
	_add_feet_collision()
	# When Dahlia has come downstairs after the seed talk, start the walk to the front door.
	if npc_id == "wife" and GameState.has_flag("dahlia_going_downstairs") and not GameState.has_flag("family_left_house"):
		_start_exit_walk()
	if npc_id in ["son", "daughter"] and GameState.has_flag("dahlia_going_downstairs") and not GameState.has_flag("family_left_house"):
		_start_exit_walk()


func _process(_delta: float) -> void:
	# Recruitment happens in this same town scene, after the farm NPC's _ready().
	if npc_id == "elementa" and Chapter1Intro.has_left(npc_id):
		hide()
		queue_free()
		return
	DepthSort.apply(self, feet_offset)


## Adds a small solid box at the character's feet so the player bumps into them.
func _add_feet_collision() -> void:
	if feet_size.x <= 0.0 or feet_size.y <= 0.0:
		return
	# Sizes are in screen pixels; undo any parent scaling (the Overworld's World node is 2x).
	var scale_factor := global_scale.abs()
	var rect := RectangleShape2D.new()
	rect.size = feet_size / scale_factor
	var shape := CollisionShape2D.new()
	shape.shape = rect
	shape.position = Vector2(0, feet_offset) / scale_factor
	var body := StaticBody2D.new()
	body.name = "FeetCollision"
	body.add_child(shape)
	add_child(body)


## Called on Dahlia and the kids when they appear downstairs after the seed talk.
func _start_exit_walk() -> void:
	const TILE_SIZE := 32.0
	const STEP_DURATION := 0.18
	var front_door_pos := Vector2(476, 624)
	var offset := Vector2.ZERO
	if npc_id == "son":
		offset = Vector2(-32, 0)
	elif npc_id == "daughter":
		offset = Vector2(32, 0)
	
	var destination := front_door_pos + offset
	
	while global_position.distance_to(destination) > 1.0:
		var diff := destination - global_position
		var step := Vector2.ZERO
		
		if absf(diff.x) >= absf(diff.y):
			step.x = minf(TILE_SIZE, absf(diff.x)) * signf(diff.x)
		else:
			step.y = minf(TILE_SIZE, absf(diff.y)) * signf(diff.y)
		
		var next_pos := global_position + step
		_face_toward(next_pos)
		
		var tween := create_tween()
		tween.tween_property(self, "global_position", next_pos, STEP_DURATION)
		await tween.finished
	
	if npc_id == "wife":
		GameState.set_flag("family_left_house")
	queue_free()


func interact() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player:
		_face_toward(player.global_position)
	Chapter1Intro.talk_to(self)


## Turns the NPC to face toward a world position.
## Picks a direction from the four cardinals and applies it to whatever
## sprite child the NPC has (AnimatedSprite2D or Sprite2D).
func _face_toward(target: Vector2) -> void:
	var diff := target - global_position
	var dir: String
	if absf(diff.x) >= absf(diff.y):
		dir = "right" if diff.x > 0.0 else "left"
	else:
		dir = "down" if diff.y > 0.0 else "up"

	# AnimatedSprite2D: play directional idle if it exists, otherwise leave as-is.
	var anim_sprite := _find_sprite_node("AnimatedSprite2D")
	if anim_sprite:
		var anim_name := "idle_" + dir
		if anim_sprite.sprite_frames and anim_sprite.sprite_frames.has_animation(anim_name):
			anim_sprite.play(anim_name)
		else:
			# No directional animation — at least flip left/right.
			anim_sprite.flip_h = (dir == "left")
		return

	# Sprite2D: a 4-frame sheet (down, right, left, up) shows the matching frame;
	# a single image just flips horizontally for left/right.
	var sprite := _find_sprite_node("Sprite2D") as Sprite2D
	if sprite:
		if sprite.hframes == DIRECTION_FRAMES.size():
			sprite.frame = DIRECTION_FRAMES.find(dir)
		else:
			sprite.flip_h = (dir == "left")


func _find_sprite_node(type_name: String) -> Node:
	# Check if this node itself is the requested sprite type. Going through a plain Node
	# variable lets the check happen at runtime: the script is typed as Node2D, but it's
	# attached to Sprite2D / AnimatedSprite2D nodes.
	var this_node: Node = self
	if type_name == "Sprite2D":
		if this_node is Sprite2D:
			return this_node
	elif type_name == "AnimatedSprite2D":
		if this_node is AnimatedSprite2D:
			return this_node
	
	# Otherwise look for a child of that type.
	for child in get_children():
		if type_name == "Sprite2D" and child is Sprite2D:
			return child
		if type_name == "AnimatedSprite2D" and child is AnimatedSprite2D:
			return child
	return null
