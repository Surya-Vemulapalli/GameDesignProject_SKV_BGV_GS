extends Node
## Random encounters while walking through a sewer level. Sewer levels 1-5 each have one;
## level 6, the deepest, has none.
## Every step_length pixels Kelly walks on the ground, there's a chance_per_step chance of a fight
## with 1-3 random enemies from enemy_pool. The first safe_distance pixels after arriving in the
## level (or coming back from a fight) never start one.

## Pixels of walking that count as one step.
@export var step_length: float = 32.0
## Chance per step. 0.028 averages about one fight per screen-width (36 steps) walked.
@export_range(0.0, 1.0, 0.001) var chance_per_step: float = 0.028
## Walking distance after arriving before encounters can happen.
@export var safe_distance: float = 256.0
@export var min_enemies: int = 1
@export var max_enemies: int = 3
## Enemies an encounter is drawn from (looties only come out of rusted loot boxes).
@export var enemy_pool: Array[FighterStats] = [
	preload("res://assets/battle/enemies/sewer_rat.tres"),
	preload("res://assets/battle/enemies/sewer_bat.tres"),
	preload("res://assets/battle/enemies/sludge_snake.tres"),
]
## Who fights: the story's sewer party.
@export var party: Array[FighterStats] = [
	preload("res://assets/battle/characters/kelly.tres"),
	preload("res://assets/battle/characters/torchy.tres"),
	preload("res://assets/battle/characters/elementa.tres"),
]

var _player: CharacterBody2D
var _last_x := 0.0
var _walked := 0.0
var _since_step := 0.0
var _started := false


func _ready() -> void:
	await get_tree().physics_frame  # Let the player be placed (spawn point / back from a fight).
	_player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	if _player:
		_last_x = _player.global_position.x


func _physics_process(_delta: float) -> void:
	if _player == null or _started:
		return
	var moved := absf(_player.global_position.x - _last_x)
	_last_x = _player.global_position.x
	if not _player.is_on_floor() or ("can_move" in _player and not _player.can_move):
		return
	_walked += moved
	if _walked < safe_distance:
		return
	_since_step += moved
	while _since_step >= step_length:
		_since_step -= step_length
		if randf() < chance_per_step:
			_start_encounter()
			return


func _start_encounter() -> void:
	if enemy_pool.is_empty():
		return
	_started = true
	var enemies: Array[FighterStats] = []
	for i in randi_range(min_enemies, max_enemies):
		enemies.append(enemy_pool.pick_random())
	GameState.start_battle(enemies, true, party)
