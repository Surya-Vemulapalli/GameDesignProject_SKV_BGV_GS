extends Node
## Global state that survives scene changes. Registered as the GameState autoload.
##
## To start a fight from anywhere (e.g. an overworld encounter):
##     GameState.start_battle([preload("res://assets/battle/enemies/rat_conglomerate.tres")])
## Story progress is stored as named flags and written into each save by SaveManager.

const BATTLE_SCENE := "res://scenes/Battle.tscn"
const DEFAULT_RETURN_SCENE := "res://scenes/Overworld.tscn"

const MAX_PARTY_SIZE := 4

## Current party, in battle order. Use add_party_member() so the size limit is respected.
var party: Array[FighterStats] = [preload("res://assets/battle/characters/hero.tres")]

# Set by start_battle() and read by the battle scene.
var pending_enemies: Array[FighterStats] = []
var pending_party: Array[FighterStats] = []
var retry_party: Array[FighterStats] = []
var retry_enemies: Array[FighterStats] = []
var retry_can_run := true
var retry_return_scene := DEFAULT_RETURN_SCENE
var can_run := true
var return_scene := DEFAULT_RETURN_SCENE
var flags: Dictionary = {}


## Returns false (and doesn't add them) if the party is already full.
func add_party_member(member: FighterStats) -> bool:
	if party.size() >= MAX_PARTY_SIZE:
		return false
	party.append(member)
	return true


func start_battle(enemies: Array[FighterStats], allow_run := true) -> void:
	pending_party.clear()
	pending_enemies = enemies
	can_run = allow_run
	var current := get_tree().current_scene
	if current and current.scene_file_path != "":
		return_scene = current.scene_file_path
	else:
		return_scene = DEFAULT_RETURN_SCENE
	get_tree().change_scene_to_file(BATTLE_SCENE)


func remember_encounter(members: Array[FighterStats], foes: Array[FighterStats], allow_run: bool) -> void:
	retry_party.assign(members)
	retry_enemies.assign(foes)
	retry_can_run = allow_run
	retry_return_scene = return_scene


func retry_battle() -> void:
	if retry_enemies.is_empty():
		return
	pending_party.assign(retry_party)
	pending_enemies.assign(retry_enemies)
	can_run = retry_can_run
	return_scene = retry_return_scene
	get_tree().change_scene_to_file(BATTLE_SCENE)


func clear_retry() -> void:
	retry_party.clear()
	retry_enemies.clear()
	pending_party.clear()
	pending_enemies.clear()


func has_flag(flag: String) -> bool:
	return flags.get(flag, false)


func set_flag(flag: String) -> void:
	flags[flag] = true


## Clears all progress, for a new game.
func reset() -> void:
	flags = {}
