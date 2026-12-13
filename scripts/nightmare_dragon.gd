class_name NightmareDragon
extends Sprite2D
## The Nightmare Dragon, the null realm's mini-boss (Chapter 3), halfway through the null realm.
## It blocks the bridge to the rift onward; Kelly interacts with it to start the fight (no
## retreat). Once beaten it's gone and the bridge is clear.
## TODO: The boss's stats and skills are placeholders.

## Set once the dragon is beaten.
const BOSS_WON := "ch3_nightmare_dragon_won"

## Who Kelly fights.
@export var boss_stats: FighterStats
## Distance in screen pixels from the dragon's position down to its feet, for drawing order.
@export var feet_offset := 48.0

## Where Kelly interacts with the dragon (group "interactable").
@onready var talk: Node2D = $Talk
## What blocks the bridge while the dragon is there.
@onready var blocker: StaticBody2D = $Blocker


func _ready() -> void:
	talk.interacted.connect(func(_kind: String) -> void: _fight())
	DepthSort.apply(self, feet_offset)
	if GameState.has_flag(BOSS_WON):
		hide()
		talk.enabled = false
		blocker.queue_free()
		return
	var hover := create_tween().set_loops()
	hover.tween_property(self, "offset:y", -4.0, 1.4).set_trans(Tween.TRANS_SINE)
	hover.tween_property(self, "offset:y", 0.0, 1.4).set_trans(Tween.TRANS_SINE)


func _fight() -> void:
	talk.enabled = false
	var enemies: Array[FighterStats] = [boss_stats]
	GameState.start_battle(enemies, false, [], BOSS_WON)
