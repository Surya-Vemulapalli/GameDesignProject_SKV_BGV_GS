extends CanvasLayer
## On-screen planting hint (Chapter1Intro.PLANTING_HINT), shown while Kelly is in the backyard after
## the kitchen talk with Dahlia, until every seed packet is planted.

const FONT_PATH := "res://assets/fonts/ShinyPeaberry.fnt"

## The fenced backyard, in the same coordinates as the player's position.
@export var backyard := Rect2(280, 400, 240, 380)

@onready var panel: Control = $Panel
@onready var label: Label = %HintLabel


func _ready() -> void:
	label.text = Chapter1Intro.PLANTING_HINT
	panel.hide()
	var font := FontFile.new()
	if font.load_bitmap_font(FONT_PATH) == OK:
		var hint_theme := Theme.new()
		hint_theme.default_font = font
		hint_theme.default_font_size = 24
		panel.theme = hint_theme


func _process(_delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	panel.visible = player != null \
		and GameState.has_flag(Chapter1Intro.PLANTING_STARTED) \
		and not GameState.has_flag(Chapter1Intro.PLANTING_DONE) \
		and not DialogueBox.visible \
		and backyard.has_point(player.global_position)
