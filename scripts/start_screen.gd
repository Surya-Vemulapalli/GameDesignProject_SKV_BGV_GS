extends Control

const FONT: FontFile = preload("res://assets/fonts/ShinyPeaberry.fnt")

@onready var buttons: Control = $CenterContainer
@onready var continue_button: Button = %ContinueButton
@onready var save_slots: SaveSlots = %SaveSlots
@onready var title_music: AudioStreamPlayer = $AudioStreamPlayer

static var _notice_shown := false
var _audio_started := false


func _ready() -> void:
	_apply_font()
	continue_button.disabled = not SaveManager.has_any_save()
	continue_button.pressed.connect(_on_continue_pressed)
	save_slots.slot_chosen.connect(_on_slot_chosen)
	save_slots.closed.connect(_on_slots_closed)
	if not _notice_shown:
		_notice_shown = true
		buttons.hide()
		var notice: Label = $HeadphoneNotice
		notice.show()
		var fade := create_tween()
		fade.tween_property(notice, "modulate:a", 1.0, 0.3).from(0.0)
		fade.tween_interval(4.0)
		fade.tween_property(notice, "modulate:a", 0.0, 0.4)
		await fade.finished
		notice.hide()
		buttons.show()
	if continue_button.disabled:
		%NewGameButton.grab_focus()
	else:
		continue_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F6:
		get_viewport().set_input_as_handled()
		GameState.set_flag("chapter1_complete")
		GameState.set_flag(Chapter1Intro.SEED_TALK_DONE)
		get_tree().change_scene_to_file("res://scenes/Chapter1Ending.tscn")


func _input(event: InputEvent) -> void:
	if _audio_started or not _is_user_gesture(event):
		return
	_audio_started = true
	Music.start_from_user_gesture(title_music.stream, title_music.volume_db)


func _is_user_gesture(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.pressed and not event.echo
	if event is InputEventMouseButton:
		return event.pressed
	if event is InputEventScreenTouch:
		return event.pressed
	if event is InputEventJoypadButton:
		return event.pressed
	return false


func _apply_font() -> void:
	var title_theme := Theme.new()
	title_theme.default_font = FONT
	title_theme.default_font_size = 30
	theme = title_theme


func _on_continue_pressed() -> void:
	buttons.hide()
	save_slots.open(SaveSlots.Mode.LOAD)


func _on_slot_chosen(slot: int) -> void:
	SaveManager.load_game(slot)


func _on_slots_closed() -> void:
	buttons.show()
	continue_button.grab_focus()
