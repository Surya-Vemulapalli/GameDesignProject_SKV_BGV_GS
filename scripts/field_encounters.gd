extends Node
## Random encounters for top-down areas (like sewer_encounters.gd, but counting steps in any
## direction). A fresh random step interval is chosen on arrival and after every battle.
## Steps only count while the player can move, so cutscenes never trigger a fight.

@export var step_length: float = 32.0
@export_range(1, 100) var min_steps: int = 8
@export_range(1, 100) var max_steps: int = 32
## Gentler encounter pacing once Chapter 2's first arc is complete and Kelly is returning to town.
@export_range(1, 100) var post_harold_min_steps: int = 30
@export_range(1, 100) var post_harold_max_steps: int = 48
## Multiplies the step interval during Chapter 3 (2.0 = half as many encounters).
@export_range(0.1, 10.0) var chapter3_step_multiplier: float = 2.0
@export var min_enemies: int = 1
@export var max_enemies: int = 3
## Enemies an encounter is drawn from.
@export var enemy_pool: Array[FighterStats] = []
## Who fights. Empty means the current party (GameState.party).
@export var party: Array[FighterStats] = []

var _player: CharacterBody2D
var _last_position := Vector2.ZERO
var _steps_remaining := 8
var _since_step := 0.0
var _started := false


func _ready() -> void:
	var interval := _step_interval()
	_steps_remaining = randi_range(interval.x, interval.y)
	await get_tree().physics_frame  # Let the player be placed (spawn point / back from a fight).
	_player = get_tree().get_first_node_in_group("player") as CharacterBody2D
	if _player:
		_last_position = _player.global_position


func _physics_process(_delta: float) -> void:
	if _player == null or _started:
		return
	var moved := _player.global_position.distance_to(_last_position)
	_last_position = _player.global_position
	if "can_move" in _player and not _player.can_move:
		return
	var ice := IcePatch.under(_player)
	if ice and ice.puzzle_cell > 0.0:
		return  # No fights in the middle of an ice puzzle.
	var mud := MudPatch.under(_player)
	_since_step += moved * (mud.encounter_multiplier if mud else 1.0)
	while _since_step >= step_length:
		_since_step -= step_length
		_steps_remaining -= 1
		if _steps_remaining <= 0:
			_start_encounter()
			return


func _step_interval() -> Vector2i:
	if Chapter2Intro.is_active() and GameState.has_flag(Chapter2Intro.SQUAD_JOINED) and not Chapter3Intro.is_active():
		return Vector2i(post_harold_min_steps, maxi(post_harold_min_steps, post_harold_max_steps))
	var multiplier := chapter3_step_multiplier if Chapter3Intro.is_active() else 1.0
	var low := roundi(min_steps * multiplier)
	return Vector2i(low, maxi(low, roundi(max_steps * multiplier)))


func _start_encounter() -> void:
	if enemy_pool.is_empty():
		return
	_started = true
	var enemies: Array[FighterStats] = []
	for i in randi_range(min_enemies, max_enemies):
		enemies.append(enemy_pool.pick_random())
	GameState.start_battle(enemies, true, party, "", true)
