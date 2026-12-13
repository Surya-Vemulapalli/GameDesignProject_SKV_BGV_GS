extends Node2D
## The end of Chapter 2 (Part 2), in the living room: after beating the criminal group's leader,
## Kelly comes home to Dahlia and the kids. They greet him, then Michael and Michelle start fading
## in and out, calling "Mom, Dad, help me!", and dissolve into magenta dust right in front of him.
## The next morning Chapter 3 begins (Chapter3Intro.begin). Does nothing at any other time.

## Where Dahlia stands with the kids (the kids are the room's Son and Daughter Npcs).
@export var dahlia_spot := Vector2(220, 220)
## Where Kelly walks to, in front of his family.
@export var kelly_spot := Vector2(160, 330)
## Kelly's walking speed during the scene (pixels per second).
@export var walk_speed: float = 160.0
## The colour the kids glow and turn to dust in.
@export var fade_color := Color(1.0, 0.25, 0.85)
## How long the kids keep fading in and out after calling for help, and how long the final fade
## takes (seconds).
@export var flicker_time: float = 1.2
@export var fade_time: float = 1.2

var _player: CharacterBody2D
var _veil: ColorRect


static func is_pending() -> bool:
	return Chapter2Intro.is_active() and not Chapter3Intro.is_active() \
		and GameState.has_flag(Chapter2Intro.P2_BOSS_WON) and not GameState.has_flag(Chapter2Intro.P2_ENDING_DONE)


func _ready() -> void:
	if not is_pending():
		return
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_veil = ColorRect.new()
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.color = Color(0, 0, 0, 0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_veil)
	await get_tree().process_frame
	_player = get_tree().get_first_node_in_group("player")
	_play()


func _process(_delta: float) -> void:
	if is_instance_valid(_player):
		_player.can_move = false


func _kid(npc_id: String) -> Sprite2D:
	for npc in get_tree().get_nodes_in_group("npc"):
		if npc.npc_id == npc_id and owner.is_ancestor_of(npc):
			return npc
	return null


func _play() -> void:
	var son := _kid("son")
	var daughter := _kid("daughter")
	var dahlia := Sprite2D.new()
	dahlia.texture = preload("res://assets/sprites/Wife.png")
	dahlia.hframes = 4
	dahlia.scale = Vector2(2, 2)
	dahlia.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	dahlia.position = dahlia_spot
	add_child(dahlia)
	DepthSort.apply(dahlia, 30)
	await get_tree().create_timer(0.4).timeout
	# Kelly walks up to his family.
	var grid := WalkGrid.new(owner, _player.bounds, [_player.get_rid()])
	_player.animated_sprite.play("walk_left")
	await WalkGrid.walk(_player, grid, kelly_spot, walk_speed, Vector2(0, 26))
	_player.facing = "up"
	_player.animated_sprite.play("idle_up")
	for person in [son, daughter, dahlia]:
		if person:
			person.frame = 0  # Facing down, toward Kelly.
	await DialogueBox.show_lines(Chapter2Intro.LINES.ch2_p2_home)
	await get_tree().create_timer(0.5).timeout
	# The kids start fading in and out, glowing magenta, and call for help...
	var kids: Array[Sprite2D] = []
	for kid in [son, daughter]:
		if kid:
			kids.append(kid)
	var flicker := create_tween().set_loops()
	for kid in kids:
		flicker.parallel().tween_property(kid, "modulate", Color(fade_color, 0.15), 0.35)
	flicker.chain()
	for kid in kids:
		flicker.parallel().tween_property(kid, "modulate", Color.WHITE, 0.35)
	await get_tree().create_timer(0.8).timeout
	await DialogueBox.show_lines([["Michael", "Mom, Dad, help me!"], ["Michelle", "Mom, Dad, help me!"]])
	await get_tree().create_timer(flicker_time).timeout
	flicker.kill()
	# ...then fade away into magenta dust.
	for kid in kids:
		_dust(kid.global_position)
		var fade := create_tween()
		fade.tween_property(kid, "modulate", Color(fade_color, 0.0), fade_time)
	await get_tree().create_timer(fade_time + 0.4).timeout
	for kid in kids:
		kid.hide()
	GameState.set_flag(Chapter2Intro.P2_ENDING_DONE)
	await DialogueBox.show_lines([["Dahlia", "Michael? Michelle?"], ["Kelly", "No..."]])
	var dark := create_tween()
	dark.tween_property(_veil, "color:a", 1.0, 1.2)
	await dark.finished
	await get_tree().create_timer(0.8).timeout
	Chapter3Intro.begin(get_tree())  # The next morning, under a pink sky.


func _dust(at: Vector2) -> void:
	var dust := CPUParticles2D.new()
	dust.position = at
	dust.amount = 48
	dust.lifetime = 1.6
	dust.one_shot = true
	dust.explosiveness = 0.6
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(16, 28)
	dust.direction = Vector2(0, -1)
	dust.spread = 50.0
	dust.initial_velocity_min = 20.0
	dust.initial_velocity_max = 60.0
	dust.gravity = Vector2(0, -20)
	dust.scale_amount_min = 2.0
	dust.scale_amount_max = 4.0
	dust.color = fade_color
	dust.z_index = 50
	dust.emitting = true
	add_child(dust)
