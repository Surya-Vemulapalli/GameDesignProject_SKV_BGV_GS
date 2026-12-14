extends Node2D
## The canyon boss chamber, a cave behind the arch in the canyon cliffs (Chapter 3). Kelly walks up
## to the Fiery Moth and interacts with it to start the fight (no retreat). Beating it gives the
## canyon's treasure (one of the five, one per boss). Once beaten, the boss is gone.
## TODO: The boss's art and stats are placeholders.

## Set once the boss is beaten: Kelly has the canyon's treasure.
const BOSS_WON := "ch3_canyon_treasure"

## Who Kelly fights.
@export var boss_stats: FighterStats

@onready var boss: Node2D = $Boss
## Where Kelly interacts with the boss (group "interactable").
@onready var boss_talk: Node2D = $Boss/Talk


func _ready() -> void:
	boss_talk.interacted.connect(func(_kind: String) -> void: _fight())
	if GameState.has_flag(BOSS_WON):
		boss.hide()
		boss_talk.enabled = false


func _fight() -> void:
	boss_talk.enabled = false
	await DialogueBox.show_lines(Chapter3Intro.LINES.ch3_canyon_boss)
	var enemies: Array[FighterStats] = [boss_stats]
	GameState.start_battle(enemies, false, [], BOSS_WON)
