extends Node2D
## Chapter 2 in the Overworld (see Chapter2Intro): the townsfolk Kelly asks about the thefts,
## the objective text, and the night camp-out where Crystowl and Bramble steal from the garden.
## Does nothing until Chapter 2 has started.

## Night tint for the camp-out.
@export var night_color := Color(0.38, 0.42, 0.7)
## Where the thieves come over the fence and where they head (a garden plot), in screen pixels.
@export var thieves_enter := Vector2(430, 340)
@export var thieves_target := Vector2(352, 500)
@export var sneak_time: float = 2.5
@export var flee_time: float = 1.2
## The crop they take (hidden from then on).
@export var stolen_crop: NodePath = ^"../World/Crops/Carrot1"

const STOLEN_CROP_FLAG := "ch2_crop_stolen"

var busy := false
var _player: CharacterBody2D
var _objective: Label
var _veil: ColorRect
var _night: CanvasModulate

@onready var camp_spot: Node2D = $CampSpot
@onready var thieves: Node2D = $Thieves


func _ready() -> void:
	thieves.hide()
	if not Chapter2Intro.is_active():
		for child in get_children():
			child.queue_free()
		set_process(false)
		return
	_build_overlays()
	if GameState.has_flag(STOLEN_CROP_FLAG):
		_hide_stolen_crop()
	await get_tree().process_frame
	_player = get_tree().get_first_node_in_group("player")


func _process(_delta: float) -> void:
	if busy and is_instance_valid(_player):
		_player.can_move = false
	if _objective:
		_objective.text = Chapter2Intro.objective()
		_objective.visible = not busy and not DialogueBox.is_open()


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
	# Crystowl and Bramble sneak over the fence to the garden.
	thieves.global_position = thieves_enter
	thieves.show()
	var sneak := create_tween()
	sneak.tween_property(thieves, "global_position", thieves_target, sneak_time)
	await sneak.finished
	await get_tree().create_timer(0.6).timeout
	GameState.set_flag(STOLEN_CROP_FLAG)
	_hide_stolen_crop()
	SoundEffects.play(&"item_pickup")
	await _say(Chapter2Intro.LINES.ch2_thieves_spotted)
	# They run off, back over the fence.
	var flee := create_tween()
	flee.tween_property(thieves, "global_position", thieves_enter + Vector2(260, -220), flee_time)
	await flee.finished
	thieves.hide()
	GameState.set_flag(Chapter2Intro.CAMPED)
	GameState.set_flag(Chapter2Intro.THIEVES_SPOTTED)
	await _say(Chapter2Intro.LINES.ch2_after_spotted)
	await _fade(func() -> void:
		_night.visible = false
	)
	busy = false
	_player.can_move = true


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
