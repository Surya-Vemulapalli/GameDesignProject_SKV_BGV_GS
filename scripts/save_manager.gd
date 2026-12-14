extends Node
## Saves the game into SLOT_COUNT slots (user://save_slot_<n>.json) and loads it back.
## Registered as the SaveManager autoload.
##
## A save stores the current scene and, if the scene has a node in the "player" group, the
## player's position and facing. Add more fields in save_game() / _apply_loaded_data() as the
## game grows (story progress, party, inventory...).

const SLOT_COUNT := 3
const SAVE_VERSION := 1

## The slot this game was loaded from or last saved to. 0 means a new game that hasn't been saved.
var active_slot := 0

var _pending_load: Dictionary = {}
var _scene_before_load: Node


func slot_path(slot: int) -> String:
	return "user://save_slot_%d.json" % slot


func has_save(slot: int) -> bool:
	return FileAccess.file_exists(slot_path(slot))


func has_any_save() -> bool:
	for slot in range(1, SLOT_COUNT + 1):
		if has_save(slot):
			return true
	return false


## The slot's save data, or an empty Dictionary if the slot is empty or unreadable.
func read_slot(slot: int) -> Dictionary:
	if not has_save(slot):
		return {}
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(slot_path(slot)))
	if data is Dictionary and data.has("scene"):
		return data
	push_warning("Save slot %d could not be read." % slot)
	return {}


## True when saving into this slot would replace a save that belongs to a different game.
func would_overwrite_other_game(slot: int) -> bool:
	return has_save(slot) and slot != active_slot


## "res://scenes/HouseUpstairs.tscn" -> "House Upstairs".
func location_name(scene_path: String) -> String:
	return scene_path.get_file().get_basename().capitalize()


func start_new_game(first_scene: String) -> void:
	active_slot = 0
	GameState.reset()
	get_tree().change_scene_to_file(first_scene)


func can_save() -> bool:
	var player := get_tree().get_first_node_in_group("player")
	var scene := get_tree().current_scene
	return scene != null and scene.scene_file_path != "res://scenes/Chapter1Ending.tscn" and player != null and bool(player.get("can_move")) and not DialogueBox.is_open()


func save_game(slot: int) -> bool:
	if not can_save():
		return false
	var scene := get_tree().current_scene
	if scene == null or scene.scene_file_path.is_empty():
		return false

	var data := {
		"version": SAVE_VERSION,
		"saved_at": Time.get_datetime_string_from_system(false, true).substr(0, 16),
		"scene": scene.scene_file_path,
		"flags": GameState.flags,
	}
	if Chapter3Intro.is_active():
		data["party"] = GameState.party.map(func(member: FighterStats) -> String: return String(member.character_id))
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player:
		data["player"] = {
			"x": player.global_position.x,
			"y": player.global_position.y,
			"facing": player.get("facing"),
		}

	var file := FileAccess.open(slot_path(slot), FileAccess.WRITE)
	if file == null:
		push_error("Could not write save slot %d: %s" % [slot, error_string(FileAccess.get_open_error())])
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	active_slot = slot
	return true


func load_game(slot: int) -> bool:
	var data := read_slot(slot)
	if data.is_empty() or not ResourceLoader.exists(data.scene):
		return false
	active_slot = slot
	GameState.reset()
	# Set before the scene loads, so characters who have left don't appear.
	var flags: Variant = data.get("flags", {})
	GameState.flags = flags if flags is Dictionary else {}
	if Chapter3Intro.is_active():
		# Older saves predate party persistence. Use the companions who joined after Harold.
		var ids: Array = data.get("party", ["crystowl", "bramble"])
		for id in ids:
			for member in Chapter3Intro.COMPANIONS:
				if member.character_id == id and not GameState.party.has(member):
					GameState.add_party_member(member)
	_pending_load = data
	_scene_before_load = get_tree().current_scene
	get_tree().paused = false
	get_tree().change_scene_to_file(data.scene)
	return true


func _process(_delta: float) -> void:
	if _pending_load.is_empty():
		return
	# Wait until the loaded scene has replaced the one we were in.
	var scene := get_tree().current_scene
	if scene == null or (is_instance_valid(_scene_before_load) and scene == _scene_before_load):
		return
	_apply_loaded_data(_pending_load)
	_pending_load = {}
	_scene_before_load = null


func _apply_loaded_data(data: Dictionary) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if player == null or not data.has("player"):
		return
	var saved: Dictionary = data.player
	player.global_position = Vector2(saved.x, saved.y)
	if saved.get("facing") != null and "facing" in player:
		player.facing = saved.facing
