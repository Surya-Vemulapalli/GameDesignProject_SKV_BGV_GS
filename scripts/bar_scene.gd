extends Node2D

const TRANSITION := preload("res://scripts/battle/pixel_shatter_transition.gd")
const BAR_BATTLE_SCENE := "res://scenes/BarBattleTest.tscn"
const FIGHT_STARTED_FLAG := "bar_fight_started"
const DAHLIA_SCOLDING_SHOWN_FLAG := "bar_dahlia_scolding_shown"


func _ready() -> void:
	if GameState.has_flag(FIGHT_STARTED_FLAG):
		if not GameState.has_flag(DAHLIA_SCOLDING_SHOWN_FLAG):
			GameState.set_flag(DAHLIA_SCOLDING_SHOWN_FLAG)
			await DialogueBox.show_lines(Chapter1Intro.LINES["bar_after_fight"])
		return
	await get_tree().create_timer(2.0).timeout
	if not is_inside_tree() or GameState.has_flag(FIGHT_STARTED_FLAG):
		return
	await DialogueBox.show_lines(Chapter1Intro.LINES["bar_confrontation"])
	if not is_inside_tree():
		return

	GameState.set_flag(FIGHT_STARTED_FLAG)
	GameState.pending_enemies.clear()
	GameState.pending_party.clear()
	GameState.return_scene = scene_file_path
	var transition := TRANSITION.new()
	get_tree().root.add_child(transition)
	transition.play(BAR_BATTLE_SCENE, $BarMusic)
