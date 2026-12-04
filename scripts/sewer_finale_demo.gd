extends Node
## F6 entry points only: seed in-memory progress without touching save files.
@export var after_boss := false

func _ready() -> void:
	GameState.reset()
	GameState.clear_retry()
	for flag in ["seed_talk_done", "family_left_house", "market_fight_won", "planting_done", "bar_invited", "bar_fight_won", "school_arrived", "school_note_read", "recruited_elementa", "recruited_torchy", "sewer_party_ready", "jorgan_sewer_won", "jorgan_sewer_explained"]:
		GameState.set_flag(flag)
	GameState.party.assign([
		preload("res://assets/battle/characters/kelly.tres"),
		preload("res://assets/battle/characters/elementa.tres"),
		preload("res://assets/battle/characters/torchy.tres"),
	])
	if after_boss:
		GameState.set_flag("rat_conglomerate_won")
	# Use the ordinary sewer scene so battle return/retry never reseeds the demo.
	SceneDoor._pending_spawn = "" if after_boss else "FromAbove"
	SceneDoor._pending_facing = "right"
	GameState.return_scene = "res://scenes/Sewer6.tscn"
	GameState._return_player_position = Vector2(720, 560) if after_boss else null
	GameState._return_player_facing = "right"
	get_tree().change_scene_to_file.call_deferred(GameState.return_scene)
