class_name CortexaBoss
extends Node2D
## Cortexa, the final boss (Chapter 3), in its arena past the last null realm scene. It waits as
## a plain brain; Kelly interacts with it to start the fight (no retreat). In battle it changes
## form as it loses HP (see FighterStats.form_textures). Once beaten it's gone, and the ending
## plays (Chapter3Ending).

## Set once Cortexa is beaten.
const BOSS_WON := "ch3_cortexa_won"

## Who Kelly fights.
@export var boss_stats: FighterStats
## Distance in screen pixels from Cortexa's position down to its base, for drawing order.
@export var feet_offset := 51.0

## Where Kelly interacts with Cortexa (group "interactable").
@onready var talk: Node2D = $Talk
## What stops Kelly walking through it.
@onready var body: StaticBody2D = $Body


func _ready() -> void:
	talk.interacted.connect(func(_kind: String) -> void: _fight())
	DepthSort.apply(self, feet_offset)
	if GameState.has_flag(BOSS_WON):
		hide()
		talk.enabled = false
		body.queue_free()
		return
	var pulse := create_tween().set_loops()
	pulse.tween_property($Appearance, "position:y", -3.0, 1.1).set_trans(Tween.TRANS_SINE)
	pulse.tween_property($Appearance, "position:y", 0.0, 1.1).set_trans(Tween.TRANS_SINE)


func _fight() -> void:
	talk.enabled = false
	await DialogueBox.show_lines(Chapter3Intro.LINES.ch3_cortexa_boss)
	var enemies: Array[FighterStats] = [boss_stats]
	GameState.start_battle(enemies, false, [], BOSS_WON)
