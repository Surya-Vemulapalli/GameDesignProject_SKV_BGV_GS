class_name SewerJorgan
extends Node2D
## Sewer level 5: Jorgan and his gang block the walkway to the ladder down.
## 1. Walking up to them (past trigger_x): Jorgan's reveal, then a fight against his 6 goons.
## 2. Back from winning: the goons are gone, Jorgan calls in 3 henchmen (they walk in from the
##    right), then a fight against Jorgan and the henchmen.
## 3. Back from winning that: Jorgan, knocked out, explains the scrapped military experiment, and
##    the way to the ladder is clear.
## Neither fight can be fled (the enemies block retreat), so coming back to this level means Kelly
## won. Losing goes to Game Over, whose Try Again replays the same fight.

## Kelly sets the scene off when his position passes this x.
@export var trigger_x: float = 560.0
## Seconds the henchmen take to walk in.
@export var henchmen_walk_time: float = 1.4
## Half the width of each character's solid feet area, in pixels.
@export var feet_half_width: float = 20.0

const FRAME_FACE_LEFT := 2
const FRAME_KNOCKED_OUT := 5

var _busy := false
var _block_shape := RectangleShape2D.new()
var _block: CollisionShape2D

@onready var jorgan: Sprite2D = $Jorgan
@onready var goons: Array[Node] = $Goons.get_children()
@onready var henchmen: Array[Node] = $Henchmen.get_children()


func _ready() -> void:
	_make_block()
	for henchman in henchmen:
		henchman.hide()
	await get_tree().physics_frame  # Let the player be placed (spawn point / back from a fight).
	if GameState.has_flag(Chapter1Intro.JORGAN_DEFEATED):
		_show_beaten()
	elif GameState.has_flag(Chapter1Intro.JORGAN_FIGHT_STARTED):
		_after_jorgan_fight()
	elif GameState.has_flag(Chapter1Intro.GOONS_FIGHT_STARTED):
		_after_goons_fight()
	else:
		_update_block()


func _physics_process(_delta: float) -> void:
	if _busy or GameState.has_flag(Chapter1Intro.JORGAN_MET):
		return
	var player := _player()
	if player and player.global_position.x >= trigger_x:
		_start_confrontation()


## Jorgan's reveal, then the fight against the 6 goons.
func _start_confrontation() -> void:
	_busy = true
	GameState.set_flag(Chapter1Intro.JORGAN_MET)
	var player := _player()
	player.can_move = false
	player.facing = "right"
	await DialogueBox.show_lines(Chapter1Intro.LINES.jorgan_reveal)
	GameState.set_flag(Chapter1Intro.GOONS_FIGHT_STARTED)
	var enemies: Array[FighterStats] = []
	for i in goons.size():
		enemies.append(Chapter1Intro.JORGAN_GOON)
	_fight(enemies)


## Back from beating the goons: Jorgan calls in his henchmen and fights alongside them.
func _after_goons_fight() -> void:
	_busy = true
	GameState.set_flag(Chapter1Intro.GOONS_DEFEATED)
	for goon in goons:
		goon.hide()
	_update_block()
	var player := _player()
	player.can_move = false
	player.facing = "right"
	await DialogueBox.show_lines(Chapter1Intro.LINES.jorgan_after_goons)
	player.can_move = false
	await _henchmen_walk_in()
	GameState.set_flag(Chapter1Intro.JORGAN_FIGHT_STARTED)
	var enemies: Array[FighterStats] = [Chapter1Intro.JORGAN_SEWERS]
	for i in henchmen.size():
		enemies.append(Chapter1Intro.JORGAN_HENCHMAN)
	_fight(enemies)


## Back from beating Jorgan and the henchmen: he explains, knocked out, and the way is clear.
func _after_jorgan_fight() -> void:
	_busy = true
	GameState.set_flag(Chapter1Intro.JORGAN_DEFEATED)
	_show_beaten()
	var player := _player()
	player.can_move = false
	player.facing = "right"
	await DialogueBox.show_lines(Chapter1Intro.LINES.jorgan_explains)
	_busy = false


## Only Jorgan is left, knocked out beside the ladder.
func _show_beaten() -> void:
	for member in goons + henchmen:
		member.hide()
	jorgan.frame = FRAME_KNOCKED_OUT
	_update_block()


func _henchmen_walk_in() -> void:
	var tween := create_tween().set_parallel(true)
	for henchman: Sprite2D in henchmen:
		var spot := henchman.position
		henchman.position.x += 600.0
		henchman.frame = FRAME_FACE_LEFT
		henchman.show()
		tween.tween_property(henchman, "position", spot, henchmen_walk_time)
	await tween.finished
	_update_block()


func _fight(enemies: Array[FighterStats]) -> void:
	var party: Array[FighterStats] = []
	party.assign(Chapter1Intro.SEWER_PARTY)
	GameState.start_battle(enemies, false, party)


func _player() -> Node2D:
	return get_tree().get_first_node_in_group("player") as Node2D


## One solid box along the walkway covering every gang member who's standing there, so Kelly
## can't walk into or past them.
func _make_block() -> void:
	var body := StaticBody2D.new()
	body.name = "GangBlock"
	_block = CollisionShape2D.new()
	_block.shape = _block_shape
	body.add_child(_block)
	add_child(body)


func _update_block() -> void:
	var xs: Array[float] = []
	for member: Sprite2D in [jorgan] + goons + henchmen:
		if member.visible:
			xs.append(member.global_position.x)
	if xs.is_empty():
		_block.disabled = true
		return
	var left: float = xs.min() - feet_half_width
	var right: float = xs.max() + feet_half_width
	_block_shape.size = Vector2(right - left, 48.0)
	_block.global_position = Vector2((left + right) / 2.0, jorgan.global_position.y + 36.0)
	_block.disabled = false
