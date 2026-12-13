extends Node2D
## Chapter 3, after Remi Town falls (Chapter3Ruins): Dahlia is still in the living room, grieving
## where the kids faded. When Kelly talks to her, she starts to fade too, says goodbye, and
## dissolves into magenta dust. Does nothing at any other point in the story.

## Where Dahlia stands (where the kids faded).
@export var dahlia_spot := Vector2(130, 220)
## The colour she glows and turns to dust in (the same as the kids).
@export var fade_color := Color(1.0, 0.25, 0.85)
## How long she flickers before she fades, and how long the fade takes (seconds).
@export var flicker_time: float = 1.4
@export var fade_time: float = 1.4

var _dahlia: Sprite2D
var _talk: Node2D
var _sob: Tween
var _player: CharacterBody2D
var _objective: Label
## True while Dahlia fades: Kelly stays put (dialogue boxes would otherwise free him in between).
var _cutscene := false


static func is_pending() -> bool:
	return Chapter3Intro.town_ruined() and not GameState.has_flag(Chapter3Intro.DAHLIA_FADED)


func _ready() -> void:
	if not is_pending():
		return
	_dahlia = Sprite2D.new()
	_dahlia.name = "Dahlia"
	_dahlia.texture = preload("res://assets/sprites/Wife.png")
	_dahlia.hframes = 4
	_dahlia.frame = 3  # Facing away, toward where the kids stood.
	_dahlia.scale = Vector2(2, 2)
	_dahlia.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_dahlia.position = dahlia_spot
	add_child(_dahlia)
	DepthSort.apply(_dahlia, 30)
	# She shakes gently as she cries.
	_sob = create_tween().set_loops()
	_sob.tween_property(_dahlia, "position:y", dahlia_spot.y + 2, 0.45).set_trans(Tween.TRANS_SINE)
	_sob.tween_property(_dahlia, "position:y", dahlia_spot.y, 0.45).set_trans(Tween.TRANS_SINE)
	_talk = Node2D.new()
	_talk.set_script(preload("res://scripts/chapter1_story_interactable.gd"))
	_talk.set("kind", "dahlia_grief")
	_talk.position = dahlia_spot
	add_child(_talk)
	_talk.interacted.connect(func(_kind: String) -> void: _goodbye())
	var body := StaticBody2D.new()
	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(28, 24)
	shape.shape = rect
	shape.position = dahlia_spot + Vector2(0, 30)
	body.add_child(shape)
	add_child(body)
	_objective = Chapter2Intro.add_objective_label(self)
	await get_tree().process_frame
	_player = get_tree().get_first_node_in_group("player")


func _process(_delta: float) -> void:
	if _objective:
		_objective.text = Chapter3Intro.objective()
		_objective.visible = not DialogueBox.is_open()
	if _cutscene and is_instance_valid(_player):
		_player.can_move = false


func _goodbye() -> void:
	_talk.set("enabled", false)
	_cutscene = true
	_dahlia.frame = 0  # She turns to Kelly.
	await DialogueBox.show_lines(Chapter3Intro.LINES.ch3_dahlia_grief)
	_sob.kill()
	# She starts to fade, like the kids did...
	var flicker := create_tween().set_loops()
	flicker.tween_property(_dahlia, "modulate", Color(fade_color, 0.2), 0.35)
	flicker.tween_property(_dahlia, "modulate", Color.WHITE, 0.35)
	await DialogueBox.show_lines(Chapter3Intro.LINES.ch3_dahlia_fading)
	await get_tree().create_timer(flicker_time).timeout
	flicker.kill()
	# ...and is gone.
	_dust(_dahlia.global_position)
	var fade := create_tween()
	fade.tween_property(_dahlia, "modulate", Color(fade_color, 0.0), fade_time)
	await fade.finished
	_dahlia.hide()
	for child in get_children():
		if child is StaticBody2D:
			child.queue_free()
	GameState.set_flag(Chapter3Intro.DAHLIA_FADED)
	await get_tree().create_timer(0.6).timeout
	await DialogueBox.show_lines(Chapter3Intro.LINES.ch3_dahlia_gone)
	_cutscene = false
	if is_instance_valid(_player):
		_player.can_move = true


func _dust(at: Vector2) -> void:
	var dust := CPUParticles2D.new()
	dust.position = at
	dust.amount = 56
	dust.lifetime = 1.8
	dust.one_shot = true
	dust.explosiveness = 0.6
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = Vector2(16, 30)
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
