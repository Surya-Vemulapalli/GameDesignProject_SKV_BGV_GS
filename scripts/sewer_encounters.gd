extends Node
## Random encounters on sewer levels 1-5; the final room is reserved for the rescue.
## A fresh random step interval is chosen on arrival and after every battle.
@export var step_length: float = 32.0
@export_range(1, 100) var min_steps: int = 8
@export_range(1, 100) var max_steps: int = 32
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
var _steps_remaining := 8
var _since_step := 0.0
var _started := false


func _ready() -> void:
	_steps_remaining = randi_range(min_steps, maxi(min_steps, max_steps))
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
	var story := get_parent().get_node_or_null("Story")
	if story and (story.busy or (_player.position.x >= story.trigger_x - 40 and not GameState.has_flag("jorgan_sewer_explained")) or (story.stage == "rescue" and _player.position.x >= story.trigger_x - 40)):
		return
	_since_step += moved
	while _since_step >= step_length:
		_since_step -= step_length
		_steps_remaining -= 1
		if _steps_remaining <= 0:
			_start_encounter()
			return


func _start_encounter() -> void:
	if enemy_pool.is_empty():
		return
	_started = true
	var enemies: Array[FighterStats] = []
	for i in randi_range(min_enemies, max_enemies):
		enemies.append(enemy_pool.pick_random())
	GameState.start_battle(enemies, true, party, "", true)
