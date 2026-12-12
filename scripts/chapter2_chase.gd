extends Node2D
## Chapter 2 in the outskirts east of town (see Chapter2Intro). The first time Kelly arrives after
## the thieves ran off, he sees them just ahead on the road; they run into the house at the end of
## the road, and he can follow them in. When he comes back out after the fight with Harold, Torchy
## calls him. Random encounters are handled by the Encounters node.

## Where the pair are when Kelly arrives, and how fast they run to the house (pixels per second).
@export var thieves_start := Vector2(560, 320)
@export var run_speed: float = 420.0
## Where the pair's feet are, below Crystowl's position, for finding their way around things.
@export var thieves_feet := Vector2(0, 14)

var busy := false
var _player: CharacterBody2D
var _objective: Label

## The pair: the Thieves node is Crystowl's position; Bramble runs just behind her.
@onready var thieves: Node2D = $Thieves
@onready var crystowl: AnimatedSprite2D = $Thieves/Crystowl
@onready var bramble: AnimatedSprite2D = $Thieves/Bramble
@onready var house_door: Area2D = $"../Doorways/HouseDoor"


func _ready() -> void:
	thieves.hide()
	if not Chapter2Intro.is_active():
		set_process(false)
		return
	_objective = Chapter2Intro.add_objective_label(self)
	await get_tree().process_frame
	_player = get_tree().get_first_node_in_group("player")
	if GameState.has_flag(Chapter2Intro.THIEVES_FOUND) and not GameState.has_flag(Chapter2Intro.THIEVES_IN_HOUSE):
		_thieves_run_inside()
	elif GameState.has_flag(Chapter2Intro.SQUAD_JOINED) and not GameState.has_flag(Chapter2Intro.TORCHY_CALLED):
		_torchy_calls()


func _process(_delta: float) -> void:
	if busy and is_instance_valid(_player):
		_player.can_move = false
	_objective.text = Chapter2Intro.objective()
	_objective.visible = not busy and not DialogueBox.is_open()
	if thieves.visible:
		DepthSort.apply(thieves, 30)  # Trees and the house cover them like they do Kelly.


## Torchy calls about the hostile takeover in Remi Town.
func _torchy_calls() -> void:
	busy = true
	await get_tree().create_timer(0.5).timeout
	await DialogueBox.show_lines(Chapter2Intro.LINES.ch2_torchy_call)
	GameState.set_flag(Chapter2Intro.TORCHY_CALLED)
	busy = false
	_player.can_move = true


## Kelly sees the pair ahead; they run along the road and into the house.
func _thieves_run_inside() -> void:
	busy = true
	thieves.global_position = thieves_start
	crystowl.flip_h = false  # Her art faces right, the way they run.
	bramble.flip_h = true  # His stand-in art faces left.
	crystowl.play(&"fly")
	thieves.show()
	await DialogueBox.show_lines(Chapter2Intro.LINES.ch2_outskirts)
	var grid := WalkGrid.new(self, _player.bounds, [_player.get_rid()])
	await WalkGrid.walk(thieves, grid, house_door.global_position, run_speed, thieves_feet)
	thieves.hide()
	GameState.set_flag(Chapter2Intro.THIEVES_IN_HOUSE)
	busy = false
	_player.can_move = true
