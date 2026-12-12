extends Node2D
## The swamp boss arena (the last of the five swamp scenes). Kelly walks up to the boss and
## interacts with it to start the fight (no retreat). Once beaten, the boss is gone.
## TODO: The swamp isn't part of the story yet, and the boss is a placeholder (enemy, art, stats).

## Set once the boss is beaten.
const BOSS_WON := "swamp_boss_won"

## Who Kelly fights.
@export var boss_stats: FighterStats

@onready var boss: Sprite2D = $Boss
## Where Kelly interacts with the boss (group "interactable").
@onready var boss_talk: Node2D = $Boss/Talk


func _ready() -> void:
	boss_talk.interacted.connect(func(_kind: String) -> void: _fight())
	if GameState.has_flag(BOSS_WON):
		boss.hide()
		boss_talk.enabled = false


func _fight() -> void:
	boss_talk.enabled = false
	var enemies: Array[FighterStats] = [boss_stats]
	GameState.start_battle(enemies, false, [], BOSS_WON)
