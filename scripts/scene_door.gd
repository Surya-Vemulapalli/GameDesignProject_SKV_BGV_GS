class_name SceneDoor
extends Area2D
## A doorway: when the player walks into this area, loads target_scene and places the player
## at the Marker2D named spawn_point under that scene's "Spawns" node, facing arrival_facing.

@export_file("*.tscn") var target_scene := ""
@export var spawn_point := ""
@export_enum("down", "up", "left", "right") var arrival_facing := "down"
## If set, the door stays shut until GameState has this flag; walking into it shows
## locked_lines (a Chapter1Intro.LINES key) instead.
@export var required_flag := ""
@export var locked_lines := "yard_locked"

# Remembered across the scene change; read by the arriving player.
static var _pending_spawn := ""
static var _pending_facing := ""


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player") or target_scene.is_empty():
		return
	if "can_move" in body and not body.can_move:
		return
	if target_scene == "res://scenes/TownHall.tscn":
		if not Chapter3Intro.is_active():
			DialogueBox.show_lines([["Kelly", "Town hall is closed."]])
			return
		if GameState.has_flag(Chapter3Intro.MEETING_DONE) or Chapter3Intro.town_ruined():
			DialogueBox.show_lines([["Kelly", "The meeting is over."]])
			return
		if not GameState.has_flag(Chapter3Intro.DAHLIA_MORNING_DONE):
			DialogueBox.show_lines([["Kelly", "I should talk to Dahlia before heading to the meeting."]])
			return
	# After Dahlia fades, stepping out of the house leads into the null realm instead of the town.
	if target_scene == "res://scenes/Overworld.tscn" and Chapter3Intro.null_realm_next() and get_tree().current_scene.scene_file_path in ["res://scenes/Entrance.tscn", "res://scenes/House.tscn"]:
		set_deferred("monitoring", false)
		NullRealmWarning.play(get_tree())
		return
	if target_scene == Chapter3Intro.CROSSROADS and not GameState.has_flag(Chapter3Intro.MEETING_DONE):
		DialogueBox.show_lines(Chapter3Intro.LINES.ch3_fork_before_meeting if Chapter3Intro.is_active() else Chapter3Intro.LINES.ch3_fork_not_yet)
		return
	if target_scene == "res://scenes/BarTiled.tscn":
		if Chapter3Intro.is_active():
			DialogueBox.show_lines(Chapter3Intro.LINES.ch3_bar_closed)
			return
		if Chapter2Intro.is_active():
			DialogueBox.show_lines(Chapter2Intro.LINES.ch2_bar_closed)
			return
		if GameState.has_flag("chapter1_complete") or GameState.has_flag("bar_fight_won") \
				or GameState.has_flag("bar_battle_won") or GameState.has_flag("bar_fight_started"):
			DialogueBox.show_lines([["Kelly", "I need to find the kids."]])
			return
		if not GameState.has_flag("bar_invited"):
			DialogueBox.show_lines([["Kelly", "I should talk to Dahlia at home first."]])
			return
	if target_scene == "res://scenes/Entrance.tscn" and Chapter3Intro.is_active() and not GameState.has_flag(Chapter3Intro.DAHLIA_MORNING_DONE):
		DialogueBox.show_lines(Chapter3Intro.LINES.ch3_talk_to_dahlia_first)
		return
	if target_scene == "res://scenes/Entrance.tscn" and Chapter2Intro.is_active() and not GameState.has_flag(Chapter2Intro.DAHLIA_MORNING_DONE) and not GameState.has_flag(Chapter2Intro.TORCHY_CALLED):
		DialogueBox.show_lines(Chapter2Intro.LINES.ch2_talk_to_dahlia_first)
		return
	if not required_flag.is_empty() and not GameState.has_flag(required_flag):
		DialogueBox.show_lines(Chapter1Intro.LINES.get(locked_lines, []))
		return
	if target_scene == "res://scenes/BarTiled.tscn":
		GameState.set_value("dahlia_following", false)
	set_deferred("monitoring", false)  # Don't fire twice while the scene changes.
	var facing := "" if target_scene == "res://scenes/BarTiled.tscn" else arrival_facing
	SceneDoor.travel(get_tree(), target_scene, spawn_point, facing)


## Loads target_scene and has the arriving player placed at Spawns/<spawn_point>, facing facing.
## Doors call this; so do other ways of moving between scenes, like sewer ladders.
static func travel(tree: SceneTree, target_scene: String, spawn_point: String, facing := "") -> void:
	_pending_spawn = spawn_point
	_pending_facing = facing
	tree.change_scene_to_file.call_deferred(target_scene)


static func clear_pending_arrival() -> void:
	_pending_spawn = ""
	_pending_facing = ""


## Called by the player when its scene starts: if it arrived through a door, moves it to that
## door's spawn point.
static func place_arriving_player(player: Node2D) -> void:
	if not _pending_spawn.is_empty():
		var marker := player.owner.get_node_or_null("Spawns/" + _pending_spawn) as Node2D
		if marker:
			player.global_position = marker.global_position
		else:
			push_warning("Spawn point '%s' not found in %s." % [_pending_spawn, player.owner.scene_file_path])
	if not _pending_facing.is_empty() and "facing" in player:
		player.facing = _pending_facing
	_pending_spawn = ""
	_pending_facing = ""
