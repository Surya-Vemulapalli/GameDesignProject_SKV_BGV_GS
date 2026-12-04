extends Node
## Global state that survives scene changes. Registered as the GameState autoload.
##
## To start a fight from anywhere (e.g. an overworld encounter):
##     GameState.start_battle([preload("res://assets/battle/enemies/rat_conglomerate.tres")])

const BATTLE_SCENE := "res://scenes/Battle.tscn"
const DEFAULT_RETURN_SCENE := "res://scenes/Overworld.tscn"

const MAX_PARTY_SIZE := 4

## Current party, in battle order. Use add_party_member() so the size limit is respected.
var party: Array[FighterStats] = [preload("res://assets/battle/characters/hero.tres")]

# Set by start_battle() and read by the battle scene.
var pending_enemies: Array[FighterStats] = []
var can_run := true
var return_scene := DEFAULT_RETURN_SCENE


## Returns false (and doesn't add them) if the party is already full.
func add_party_member(member: FighterStats) -> bool:
	if party.size() >= MAX_PARTY_SIZE:
		return false
	party.append(member)
	return true


func start_battle(enemies: Array[FighterStats], allow_run := true) -> void:
	pending_enemies = enemies
	can_run = allow_run
	var current := get_tree().current_scene
	if current and current.scene_file_path != "":
		return_scene = current.scene_file_path
	else:
		return_scene = DEFAULT_RETURN_SCENE
	get_tree().change_scene_to_file(BATTLE_SCENE)
