extends Node2D
## The end of the game (Chapter 3), in Cortexa's arena right after the final battle. The whole squad
## gathers around Kelly and celebrates; a bright door appears and they head for it, thinking it
## leads home, but each one turns to dust as they reach it. A voice tells Kelly the truth about his
## world, the world fades away, and then Kelly fades as the voice says goodbye. The End follows.
## Plays whenever the scene loads with Cortexa beaten.

const THE_END := "res://scenes/TheEnd.tscn"

## The squad, in the order they stand around Kelly and cheer (all six, not just the battle party).
const SQUAD := ["elementa", "torchy", "crystowl", "bramble", "laminar", "oozui"]

const LINES := {
	"cheer": [
		["Torchy", "We did it! That thing is finished!"],
		["Oozui", "No more corruption. No more fading."],
		["Laminar", "I'm glad I ended up on the right side of this."],
		["Crystowl", "We can bring everyone back. I know it!"],
		["Bramble", "Hah! Nothing can stop us now!"],
		["Elementa", "Kelly, we can finally go home!"],
		["Kelly", "Thank you. All of you. Let's go home."],
	],
	"door": [
		["Kelly", "A door...? It's so bright."],
		["Torchy", "That has to be the way back. Come on, everyone!"],
	],
	"alone": [
		["Kelly", "Wait... What's happening to them?"],
		["Kelly", "No... NO!"],
	],
	"truth": [
		["???", "Kelly."],
		["???", "You can stop fighting now."],
		["???", "None of this was real. Not Remi Town, not your farm, not the friends who stood beside you."],
		["???", "It was a dream. Your dream."],
		["???", "You have been dreaming all of this while lying on a battlefield, slowly dying from your wounds."],
		["???", "Your friend did not die in that war, Kelly. You did."],
		["???", "Jorgan betrayed the army. He was the one who killed you."],
		["???", "Your mind held on for as long as it could. But the dream is ending, because you are."],
		["Kelly", "Dahlia... Michael... Michelle..."],
	],
	"goodbye": [
		["???", "Goodbye Kelly."],
	],
}

## Where the bright door appears.
@export var door_position := Vector2(2300, 820)
@export var door_color := Color(1.0, 0.92, 0.55)
## How far from Kelly the squad stands while celebrating.
@export var ring_radius := 110.0
## Seconds: the squad walking to the door, each one turning to dust, the world fading, Kelly fading.
@export var walk_time := 2.2
@export var dust_time := 1.0
@export var world_fade_time := 3.0
@export var kelly_fade_time := 3.0
@export var dust_color := Color(1.0, 0.85, 0.6)

var _player: CharacterBody2D
var _squad: Array[AnimatedSprite2D] = []
var _door: Node2D


func _ready() -> void:
	if not GameState.has_flag(CortexaBoss.BOSS_WON):
		return
	await get_tree().process_frame
	_player = get_tree().get_first_node_in_group("player")
	var objective := get_parent().get_node_or_null("Objective")
	if objective:
		objective.queue_free()
	PartyFollowers.held_back = true  # The whole squad stands with Kelly here instead.
	_play()


func _process(_delta: float) -> void:
	if is_instance_valid(_player):
		_player.can_move = false


func _play() -> void:
	await get_tree().create_timer(0.6).timeout
	var kelly := _player.global_position + Vector2(0, 26)
	for i in SQUAD.size():
		var angle := PI / 2 + TAU * i / SQUAD.size()
		_squad.append(_companion(SQUAD[i], kelly + Vector2(cos(angle), sin(angle) * 0.6) * ring_radius))
	# Celebrate: everyone hops while they cheer.
	var hops: Array[Tween] = []
	for i in _squad.size():
		hops.append(_hop(_squad[i], i * 0.12))
	await DialogueBox.show_lines(LINES.cheer)
	for hop in hops:
		hop.kill()
	# The bright door.
	_door = _make_door()
	var glow := create_tween()
	_door.modulate.a = 0.0
	glow.tween_property(_door, "modulate:a", 1.0, 1.2)
	await glow.finished
	await DialogueBox.show_lines(LINES.door)
	# They head for it; each turns to dust on reaching it.
	for i in _squad.size():
		_walk_to_door(_squad[i], i * 0.35)
	await get_tree().create_timer(walk_time + dust_time + 0.35 * _squad.size()).timeout
	await DialogueBox.show_lines(LINES.alone)
	_face(_player, "up")
	await DialogueBox.show_lines(LINES.truth)
	# The world fades away, leaving Kelly alone in the dark.
	var dark := ColorRect.new()
	dark.color = Color.BLACK
	dark.position = Vector2(-2000, -2000)
	dark.size = Vector2(10000, 8000)
	dark.z_as_relative = false
	dark.z_index = -200
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dark)
	var world := create_tween().set_parallel()
	for child in get_parent().get_children():
		if child is CanvasItem and child != _player and child != self:
			world.tween_property(child, "modulate:a", 0.0, world_fade_time)
	world.tween_property(_door, "modulate:a", 0.0, world_fade_time)
	await world.finished
	await get_tree().create_timer(0.8).timeout
	# Kelly fades as the voice says goodbye.
	var sprite := _player.get_node("AnimatedSprite2D") as CanvasItem
	var fade := create_tween()
	fade.tween_property(sprite, "modulate:a", 0.0, kelly_fade_time)
	await DialogueBox.show_lines(LINES.goodbye)
	if fade.is_running():
		await fade.finished
	await get_tree().create_timer(1.0).timeout
	PartyFollowers.held_back = false
	get_tree().change_scene_to_file(THE_END)


## One of the squad, standing at `at` (feet position), facing Kelly.
func _companion(id: String, at: Vector2) -> AnimatedSprite2D:
	var look: Array = PartyFollowers.LOOKS[id]
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = look[0]
	sprite.scale = Vector2.ONE * float(look[1])
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position = at - Vector2(0, 26)
	sprite.set_meta("id", id)
	add_child(sprite)
	_face(sprite, "up" if at.y > _player.global_position.y + 26 else "down")
	DepthSort.apply(sprite, 30)
	return sprite


## Plays a facing's idle (or walk) animation; art without facings turns left or right instead.
func _face(sprite_owner: Node, facing: String, walking := false) -> void:
	var sprite := (sprite_owner.get_node("AnimatedSprite2D") if sprite_owner is CharacterBody2D else sprite_owner) as AnimatedSprite2D
	if sprite_owner is CharacterBody2D and "facing" in sprite_owner:
		sprite_owner.facing = facing
	var animation := ("walk_" if walking else "idle_") + facing
	if not sprite.sprite_frames.has_animation(animation):
		animation = "idle_" + facing
	if sprite.sprite_frames.has_animation(animation):
		sprite.play(animation)
		return
	sprite.play("fly" if walking and sprite.sprite_frames.has_animation("fly") else "idle")
	var id := str(sprite.get_meta("id", ""))
	if facing in ["left", "right"]:
		sprite.flip_h = facing == ("left" if id in PartyFollowers.ART_FACES_RIGHT else "right")


func _hop(sprite: AnimatedSprite2D, delay: float) -> Tween:
	var base := sprite.position.y
	var hop := create_tween().set_loops()
	hop.tween_interval(delay)
	hop.tween_property(sprite, "position:y", base - 18.0, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	hop.tween_property(sprite, "position:y", base, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	hop.tween_interval(0.25)
	return hop


func _walk_to_door(sprite: AnimatedSprite2D, delay: float) -> void:
	await get_tree().create_timer(delay).timeout
	var target := door_position + Vector2(0, -26 + 20)
	var dx := target.x - sprite.position.x
	_face(sprite, ("right" if dx > 0 else "left") if absf(dx) > absf(target.y - sprite.position.y) else "up", true)
	var walk := create_tween()
	walk.tween_property(sprite, "position", target, walk_time)
	await walk.finished
	_dust(sprite.position + Vector2(0, 10))
	var gone := create_tween()
	gone.tween_property(sprite, "modulate", Color(dust_color, 0.0), dust_time)


func _make_door() -> Node2D:
	var door := Node2D.new()
	door.position = door_position
	add_child(door)
	DepthSort.apply(door, 0.0)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var halo := Sprite2D.new()
	var light := GradientTexture2D.new()
	var fade := Gradient.new()
	fade.set_color(0, Color(door_color, 0.8))
	fade.set_color(1, Color(door_color, 0.0))
	light.gradient = fade
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(0.5, 0.5)
	light.fill_to = Vector2(1.0, 0.5)
	halo.texture = light
	halo.material = add
	halo.position = Vector2(0, -60)
	halo.scale = Vector2(3.0, 3.6)
	door.add_child(halo)
	var frame := Polygon2D.new()
	frame.polygon = PackedVector2Array([Vector2(-42, 0), Vector2(-42, -110), Vector2(-30, -128), Vector2(30, -128), Vector2(42, -110), Vector2(42, 0)])
	frame.color = door_color.darkened(0.2)
	door.add_child(frame)
	var light_inside := Polygon2D.new()
	light_inside.polygon = PackedVector2Array([Vector2(-32, 0), Vector2(-32, -104), Vector2(-24, -116), Vector2(24, -116), Vector2(32, -104), Vector2(32, 0)])
	light_inside.color = Color(1.0, 1.0, 0.95)
	door.add_child(light_inside)
	var pulse := door.create_tween().set_loops()
	pulse.tween_property(halo, "modulate:a", 0.6, 1.0).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(halo, "modulate:a", 1.0, 1.0).set_trans(Tween.TRANS_SINE)
	return door


func _dust(at: Vector2) -> void:
	var dust := CPUParticles2D.new()
	dust.position = at
	dust.amount = 48
	dust.lifetime = 1.6
	dust.one_shot = true
	dust.explosiveness = 0.6
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(16, 26)
	dust.direction = Vector2(0, -1)
	dust.spread = 50.0
	dust.initial_velocity_min = 20.0
	dust.initial_velocity_max = 60.0
	dust.gravity = Vector2(0, -20)
	dust.scale_amount_min = 2.0
	dust.scale_amount_max = 4.0
	dust.color = dust_color
	dust.z_index = 4000
	dust.z_as_relative = false
	dust.emitting = true
	add_child(dust)
