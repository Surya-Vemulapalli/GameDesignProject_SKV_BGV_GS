extends Node
## Global state that survives scene changes. Registered as the GameState autoload.
##
## To start a fight from anywhere (e.g. an overworld encounter):
##     GameState.start_battle([preload("res://assets/battle/enemies/rat_conglomerate.tres")])
## Every battle opens with the pixel-shatter transition (start_battle and retry_battle play it).
## Story progress is stored as named flags and written into each save by SaveManager.

const BATTLE_SCENE := "res://scenes/Battle.tscn"
const BATTLE_TRANSITION := preload("res://scripts/battle/pixel_shatter_transition.gd")
const DEFAULT_RETURN_SCENE := "res://scenes/Overworld.tscn"

const MAX_PARTY_SIZE := 4

## Current party, in battle order. Use add_party_member() so the size limit is respected.
var party: Array[FighterStats] = [preload("res://assets/battle/characters/hero.tres")]

# Set by start_battle() and read by the battle scene.
var pending_enemies: Array[FighterStats] = []
var pending_party: Array[FighterStats] = []
var retry_party: Array[FighterStats] = []
var retry_enemies: Array[FighterStats] = []
var _random_encounter := false
var _room_entry_position: Variant = null
var _room_entry_facing := ""
var retry_can_run := true
var retry_return_scene := DEFAULT_RETURN_SCENE
var can_run := true
var return_scene := DEFAULT_RETURN_SCENE
var flags: Dictionary = {}
var battle_victory_flag := ""

# Where the player stood when the last battle started (null when there is nothing to restore).
var _return_player_position: Variant = null
var _return_player_facing := ""


## Returns false (and doesn't add them) if the party is already full.
func add_party_member(member: FighterStats) -> bool:
	if party.size() >= MAX_PARTY_SIZE:
		return false
	party.append(member)
	return true


## members: who fights for this battle only; empty uses the regular party.
func start_battle(enemies: Array[FighterStats], allow_run := true, members: Array[FighterStats] = [], victory_flag := "", random_encounter := false) -> void:
	_random_encounter = random_encounter
	battle_victory_flag = victory_flag
	pending_party.assign(members)
	pending_enemies = enemies
	can_run = allow_run
	var current := get_tree().current_scene
	if current and current.scene_file_path != "":
		return_scene = current.scene_file_path
	else:
		return_scene = DEFAULT_RETURN_SCENE
	# Remember where the player stood, so they come back to the same spot after the battle.
	var player := get_tree().get_first_node_in_group("player") as Node2D
	_return_player_position = player.global_position if player else null
	_return_player_facing = str(player.get("facing")) if player and "facing" in player else ""
	if player and "can_move" in player:
		player.can_move = false  # Hold still while the screen shatters.
	if player is CharacterBody2D:
		player.velocity = Vector2.ZERO
	var camera := player.get_node_or_null("Camera2D") as Camera2D if player else null
	if camera:
		camera.reset_smoothing()
	_play_battle_transition()


## Shatters the current screen into the battle scene, fading out whatever music is playing.
func _play_battle_transition() -> void:
	var transition := BATTLE_TRANSITION.new()
	get_tree().root.add_child(transition)
	transition.play(BATTLE_SCENE, _playing_music())


## The music player that's currently playing: the Music autoload's, or one in the current scene.
func _playing_music() -> AudioStreamPlayer:
	var shared: AudioStreamPlayer = Music.current_player()
	if shared:
		return shared
	var scene := get_tree().current_scene
	if scene:
		for node in scene.find_children("*", "AudioStreamPlayer", true, false):
			var music := node as AudioStreamPlayer
			if music.playing:
				return music
	return null


## Called by the player when its scene starts: after a battle, puts it back where it stood.
func place_returning_player(player: Node2D) -> void:
	# SceneDoor has placed the player. Keep this entrance across wins and escapes.
	if _return_player_position == null or player.owner == null or player.owner.scene_file_path != return_scene:
		_room_entry_position = player.global_position
		_room_entry_facing = str(player.get("facing")) if "facing" in player else ""
		return
	player.global_position = _return_player_position
	if not _return_player_facing.is_empty() and "facing" in player:
		player.facing = _return_player_facing
	_return_player_position = null
	_return_player_facing = ""


func clear_returning_player() -> void:
	_return_player_position = null
	_return_player_facing = ""


func remember_encounter(members: Array[FighterStats], foes: Array[FighterStats], allow_run: bool) -> void:
	retry_party.assign(members)
	retry_enemies.assign(foes)
	retry_can_run = allow_run
	retry_return_scene = return_scene


func retry_battle() -> void:
	if retry_enemies.is_empty():
		return
	if _random_encounter:
		return_scene = retry_return_scene
		_return_player_position = _room_entry_position
		_return_player_facing = _room_entry_facing
		clear_retry()
		get_tree().change_scene_to_file(return_scene)
		return
	pending_party.assign(retry_party)
	pending_enemies.assign(retry_enemies)
	can_run = retry_can_run
	return_scene = retry_return_scene
	_play_battle_transition()


func complete_battle_victory() -> void:
	if not battle_victory_flag.is_empty():
		set_flag(battle_victory_flag)
	battle_victory_flag = ""


func clear_retry() -> void:
	_random_encounter = false
	battle_victory_flag = ""
	retry_party.clear()
	retry_enemies.clear()
	pending_party.clear()
	pending_enemies.clear()


func has_flag(flag: String) -> bool:
	return flags.get(flag, false)


func set_flag(flag: String) -> void:
	flags[flag] = true


## Story values that aren't just on/off (e.g. what's planted in a garden plot). Saved with the flags.
func get_value(key: String, default: Variant = null) -> Variant:
	return flags.get(key, default)


func set_value(key: String, value: Variant) -> void:
	flags[key] = value


## Clears all progress, for a new game.
func reset() -> void:
	_room_entry_position = null
	_room_entry_facing = ""
	clear_retry()
	party.assign([preload("res://assets/battle/characters/kelly.tres")])
	SceneDoor._pending_spawn = ""
	SceneDoor._pending_facing = ""
	flags = {}
	_return_player_position = null
	_return_player_facing = ""
