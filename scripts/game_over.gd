extends Control
var _leaving := false

func _ready() -> void:
	$Center/Menu/TryAgain.pressed.connect(_retry)
	$Center/Menu/ReturnToMenu.pressed.connect(_menu)
	$Center/Menu/TryAgain.disabled = GameState.retry_enemies.is_empty()
	if $Center/Menu/TryAgain.disabled:
		$Center/Menu/ReturnToMenu.grab_focus()
	else:
		$Center/Menu/TryAgain.grab_focus()
	for button in [$Center/Menu/TryAgain, $Center/Menu/ReturnToMenu]:
		button.focus_entered.connect(func() -> void: SoundEffects.play(&"ui_move"))

func _retry() -> void:
	if _leaving:
		return
	_leaving = true
	SoundEffects.play(&"ui_confirm")
	GameState.retry_battle()

func _menu() -> void:
	if _leaving:
		return
	_leaving = true
	SoundEffects.play(&"ui_confirm")
	GameState.clear_retry()
	get_tree().change_scene_to_file("res://scenes/start_screen.tscn")
