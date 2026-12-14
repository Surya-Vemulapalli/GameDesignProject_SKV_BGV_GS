extends Area2D
## Sewer entrance. When the player stands on the manhole, asks whether to go down.
## Choosing "No" closes the prompt; it reappears after the player steps off and back on.

const SEWER_SCENE := "res://scenes/Sewer.tscn"
const FONT: FontFile = preload("res://assets/fonts/ShinyPeaberry.fnt")

@onready var prompt: Control = %EnterPrompt
@onready var yes_button: Button = %YesButton
@onready var no_button: Button = %NoButton

var _player: Node


func _entry_refusal() -> String:
	if Chapter2Intro.is_active() or Chapter3Intro.is_active() \
			or GameState.has_flag("chapter1_complete") or GameState.has_flag("rat_conglomerate_won"):
		return "I'm done with those sewers."
	if not GameState.has_flag("school_note_read"):
		return "I have no reason to go into the sewers."
	if not GameState.has_flag("sewer_party_ready") \
			or not GameState.has_flag("recruited_torchy") or not GameState.has_flag("recruited_elementa"):
		return "I need Torchy and Elementa with me first."
	return ""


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
	if not body.can_move or DialogueBox.is_open() or prompt.visible:
		return
	var refusal := _entry_refusal()
	if not refusal.is_empty():
		DialogueBox.show_lines([["Kelly", refusal]])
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
	var refusal := _entry_refusal()
	if not refusal.is_empty():
		_close_prompt()
		DialogueBox.show_lines([["Kelly", refusal]])
		return
	if not prompt.visible:
		return
	get_tree().change_scene_to_file(SEWER_SCENE)


func _apply_font() -> void:
	var prompt_theme := Theme.new()
	prompt_theme.default_font = FONT
	prompt_theme.default_font_size = 30
	prompt.theme = prompt_theme
