extends Area2D
## Sewer entrance. When the player stands on the manhole, asks whether to go down.
## Choosing "No" closes the prompt; it reappears after the player steps off and back on.

const SEWER_SCENE := "res://scenes/Sewer.tscn"
const FONT_PATH := "res://assets/fonts/ShinyPeaberry.fnt"

@onready var prompt: Control = %EnterPrompt
@onready var yes_button: Button = %YesButton
@onready var no_button: Button = %NoButton

var _player: Node


func _sewer_locked_for_chapter2() -> bool:
	return Chapter2Intro.is_active() and not Chapter3Intro.is_active()


func _ready() -> void:
	prompt.hide()
	body_entered.connect(_on_body_entered)
	yes_button.pressed.connect(_enter_sewer)
	no_button.pressed.connect(_close_prompt)
	_apply_font()


func _unhandled_input(event: InputEvent) -> void:
	if prompt.visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close_prompt()


func _on_body_entered(body: Node) -> void:
	if not body.is_in_group("player"):
		return
	if _sewer_locked_for_chapter2():
		DialogueBox.show_lines([["Kelly", "I need to deal with what's happening in town before going into the sewers."]])
		return
	if not GameState.has_flag("sewer_party_ready"):
		var message := "I have no reason to go into the sewers."
		if GameState.has_flag("school_note_read"):
			message = "I need to ask Torchy and Elementa to come with me first."
		DialogueBox.show_lines([["Kelly", message]])
		return
	_player = body
	_player.can_move = false
	prompt.show()
	yes_button.grab_focus()


func _close_prompt() -> void:
	prompt.hide()
	if _player:
		_player.can_move = true


func _enter_sewer() -> void:
	if _sewer_locked_for_chapter2() or not GameState.has_flag("sewer_party_ready"):
		_close_prompt()
		return
	get_tree().change_scene_to_file(SEWER_SCENE)


func _apply_font() -> void:
	var font := FontFile.new()
	if font.load_bitmap_font(FONT_PATH) != OK:
		push_error("Could not load the ShinyPeaberry bitmap font.")
		return
	var prompt_theme := Theme.new()
	prompt_theme.default_font = font
	prompt_theme.default_font_size = 30
	prompt.theme = prompt_theme
