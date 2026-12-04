class_name SewerRescue
extends Node2D
## Sewer level 6: Kelly's kids. Talking to them plays Chapter1Intro.LINES.kids_found; then the Rat
## Conglomerate forms at the slime grate (form_marker), crawls slowly toward Kelly and, when it
## reaches him, the boss fight starts. After Kelly wins, the blob is gone and the kids say
## kids_after_rescue.

## How fast the Rat Conglomerate crawls toward Kelly, in pixels per second.
@export var approach_speed: float = 35.0
## The fight starts once it's this close to Kelly (centre to centre, in pixels). The blob is about
## 96px wide either side of its centre, so this stops it just short of touching him.
@export var contact_distance: float = 130.0
## Seconds it takes the blob to form (grow and fade in).
@export var form_time: float = 1.2
## Where the blob forms.
@export var form_marker: NodePath = ^"../StoryMarkers/RatConglomerateForms"
## The walkway height, where the blob's base sits.
@export var ground_y: float = 620.0

var _busy := false

@onready var conglomerate: AnimatedSprite2D = $RatConglomerate
@onready var _full_scale := conglomerate.scale


func _ready() -> void:
	add_to_group("interactable")
	conglomerate.hide()
	# Coming back to this level after the boss fight means Kelly won it (the boss can't be fled).
	if GameState.has_flag(Chapter1Intro.RAT_FIGHT_STARTED):
		GameState.set_flag(Chapter1Intro.RAT_CONGLOMERATE_DEFEATED)


func can_interact() -> bool:
	return not _busy


func interact() -> void:
	if _busy:
		return
	if GameState.has_flag(Chapter1Intro.RAT_CONGLOMERATE_DEFEATED):
		DialogueBox.show_lines(Chapter1Intro.LINES.kids_after_rescue)
		return
	_busy = true
	await DialogueBox.show_lines(Chapter1Intro.LINES.kids_found)
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null:
		_busy = false
		return
	player.can_move = false
	player.facing = "left"  # Turn toward the grate.
	await _form()
	await DialogueBox.show_lines(Chapter1Intro.LINES.rat_conglomerate_appears)
	player.can_move = false
	await _approach(player)
	GameState.set_flag(Chapter1Intro.RAT_FIGHT_STARTED)
	var enemies: Array[FighterStats] = [Chapter1Intro.RAT_CONGLOMERATE]
	var party: Array[FighterStats] = []
	party.assign(Chapter1Intro.SEWER_PARTY)
	GameState.start_battle(enemies, false, party)


## The rats fuse into the blob at the grate: it grows out of the slime and fades in.
func _form() -> void:
	var marker := get_node_or_null(form_marker) as Node2D
	var x := marker.global_position.x if marker else global_position.x - 300.0
	conglomerate.global_position = Vector2(x, ground_y)
	conglomerate.flip_h = true  # The art faces left; it crawls right, toward Kelly.
	conglomerate.scale = _full_scale * 0.2
	conglomerate.modulate.a = 0.0
	conglomerate.show()
	conglomerate.play("idle")
	var tween := create_tween().set_parallel(true)
	tween.tween_property(conglomerate, "scale", _full_scale, form_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(conglomerate, "modulate:a", 1.0, form_time * 0.6)
	await tween.finished


## Crawls toward Kelly until it's within contact_distance.
func _approach(player: Node2D) -> void:
	while absf(player.global_position.x - conglomerate.global_position.x) > contact_distance:
		var step := approach_speed * get_process_delta_time()
		conglomerate.global_position.x = move_toward(conglomerate.global_position.x, player.global_position.x, step)
		await get_tree().process_frame
