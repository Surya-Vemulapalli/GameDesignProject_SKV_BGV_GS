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

var _attention_v: Label


func _ready() -> void:
	add_to_group("npc")
	if npc_id == "wife_home":
		var scene := get_tree().current_scene
		if scene and scene.scene_file_path == "res://scenes/Kitchen.tscn" and GameState.has_flag(Chapter2Intro.P2_BOSS_WON) and not Chapter3Intro.is_active():
			queue_free()
			return
		if scene and scene.scene_file_path == "res://scenes/Kitchen.tscn" and GameState.has_flag(Chapter1Intro.PLANTING_DONE):
			if not Chapter2Intro.is_active():
				queue_free()
				return
		if scene and scene.scene_file_path == "res://scenes/House.tscn" and (Chapter2Intro.is_active() or not GameState.has_flag(Chapter1Intro.PLANTING_DONE)):
			var p2_homecoming := Chapter2Intro.is_active() and GameState.has_flag(Chapter2Intro.P2_BOSS_WON) and not GameState.has_flag(Chapter2Intro.P2_ENDING_DONE)
			if not p2_homecoming:
				queue_free()
				return
	if Chapter1Intro.has_left(npc_id):
		queue_free()
		return
	_add_feet_collision()
	if npc_id == "elementa" and not GameState.has_flag("talked_elementa") and not Chapter2Intro.is_active():
		_add_attention_v()
	# When Dahlia has come downstairs after the seed talk, start the walk to the front door.
	if npc_id == "wife" and GameState.has_flag("dahlia_going_downstairs") and not GameState.has_flag("family_left_house"):
		_start_exit_walk()
	if npc_id in ["son", "daughter"] and GameState.has_flag("dahlia_going_downstairs") and not GameState.has_flag("family_left_house") and not Chapter2Intro.is_active():
		_start_exit_walk()


func _process(_delta: float) -> void:
	# Recruitment happens in this same town scene, after the farm NPC's _ready().
	if npc_id == "elementa" and Chapter1Intro.has_left(npc_id):
		hide()
		queue_free()
		return
	if is_instance_valid(_attention_v):
		_attention_v.visible = not GameState.has_flag("talked_elementa") and not Chapter2Intro.is_active() and not Chapter3Intro.is_active() and not DialogueBox.is_open()
	DepthSort.apply(self, feet_offset)


func _add_attention_v() -> void:
	_attention_v = Label.new()
	_attention_v.name = "AttentionV"
	_attention_v.text = "v"
	_attention_v.position = Vector2(-5, -34)
	var marker_font := FontFile.new()
	marker_font.load_bitmap_font("res://assets/fonts/ShinyPeaberry.fnt")
	_attention_v.add_theme_font_override("font", marker_font)
	_attention_v.add_theme_font_size_override("font_size", 24)
	_attention_v.scale = Vector2(0.5, 0.5)
	_attention_v.add_theme_color_override("font_color", Color("fff0b5"))
	_attention_v.z_index = 2
	add_child(_attention_v)
	var base_y := _attention_v.position.y
	var bob := create_tween().set_loops()
	bob.tween_property(_attention_v, "position:y", base_y - 3, 0.45)
	bob.tween_property(_attention_v, "position:y", base_y, 0.45)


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
	var offset_x := 0.0
	if npc_id == "son":
		offset_x = -32.0
	elif npc_id == "daughter":
		offset_x = 32.0
	await Chapter1Intro.walk_to_front_door(self, offset_x)
	if not is_inside_tree():
		return  # The scene changed mid-walk; it'll be freed with it.
	if npc_id == "wife":
		GameState.set_flag("family_left_house")
	queue_free()


## Walks to destination one 32px tile at a time (along whichever axis is farther first), facing
## the way it walks. If the next bit of movement would make its feet touch the player's, it
## waits until the player steps aside, so it never walks into or through the player.
## Furniture doesn't block it.
func walk_to(destination: Vector2) -> void:
	const TILE_SIZE := 32.0
	const SPEED := TILE_SIZE / 0.18  # One tile every 0.18 seconds.
	while global_position.distance_to(destination) > 0.5:
		var diff := destination - global_position
		var step_target := global_position
		if absf(diff.x) >= absf(diff.y):
			step_target.x += minf(TILE_SIZE, absf(diff.x)) * signf(diff.x)
		else:
			step_target.y += minf(TILE_SIZE, absf(diff.y)) * signf(diff.y)
		_face_toward(step_target)
		while global_position.distance_to(step_target) > 0.5:
			if not is_inside_tree():
				return  # The scene changed mid-walk.
			await get_tree().physics_frame
			if not is_inside_tree():
				return
			var next := global_position.move_toward(step_target, SPEED * get_physics_process_delta_time())
			if not _would_touch_player(next):
				global_position = next
		global_position = step_target


## True if this character's feet box, moved to position_to_check, would touch the player's.
func _would_touch_player(position_to_check: Vector2) -> bool:
	if feet_size.x <= 0.0 or feet_size.y <= 0.0:
		return false
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var player_feet := player.get_node_or_null("Feet") as CollisionShape2D if player else null
	if player_feet == null or not player_feet.shape is RectangleShape2D:
		return false
	var size: Vector2 = player_feet.shape.size
	var player_box := player_feet.get_global_transform() * Rect2(-size / 2.0, size)
	var my_box := Rect2(position_to_check + Vector2(0, feet_offset) - feet_size / 2.0, feet_size)
	return my_box.grow(1.0).intersects(player_box)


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
