extends Node
## F6 demo: begins after the bar fight and departure; does not implement the fight.
func _ready() -> void:
	GameState.reset()
	GameState.clear_retry()
	for flag in ["seed_talk_done", "family_left_house", "market_fight_won", "got_free_wheat_seeds", "planting_started", "planting_done", "bar_invited", "bar_fight_won"]:
		GameState.set_flag(flag)
	SceneDoor._pending_spawn = "FromBar"
	SceneDoor._pending_facing = "down"
	get_tree().change_scene_to_file.call_deferred("res://scenes/Overworld.tscn")
