extends Node2D
## Chapter 2 Part 1's finale in the basement (see Chapter2Intro). Kelly walks in on Harold, the
## pair's owner, beating Crystowl and Bramble. When Kelly goes up to Harold and interacts with him,
## the three of them fight him (no retreat).
## Coming back from the battle means they won: the pair join Kelly's party.

## How many times he hits them before Kelly steps in.
@export var hit_count: int = 3
## How far he lunges at them per hit, in pixels.
@export var lunge_distance: float = 24.0

var busy := false
var _player: CharacterBody2D
var _objective: Label
## True once the beating has played and Harold is waiting for Kelly to step in.
var waiting_for_kelly := false

## TODO: Harold's overworld sprite is a placeholder (a stretched bar patron).
@onready var fat_dude: AnimatedSprite2D = $FatDude
@onready var crystowl: AnimatedSprite2D = $Crystowl
@onready var bramble: AnimatedSprite2D = $Bramble
## Where Kelly interacts with Harold (group "interactable").
@onready var harold_talk: Node2D = $FatDude/Talk


func _ready() -> void:
	harold_talk.enabled = false
	harold_talk.interacted.connect(func(_kind: String) -> void: _confront_harold())
	_objective = Chapter2Intro.add_objective_label(self)
	await get_tree().process_frame
	_player = get_tree().get_first_node_in_group("player")
	if GameState.has_flag(Chapter2Intro.SQUAD_JOINED) or not Chapter2Intro.is_active():
		_empty_basement()
	elif GameState.has_flag(Chapter2Intro.FAT_DUDE_WON):
		fat_dude.hide()  # Beaten.
		_aftermath()
	elif GameState.has_flag(Chapter2Intro.THIEVES_IN_HOUSE):
		_beating()


func _process(_delta: float) -> void:
	if busy and is_instance_valid(_player):
		_player.can_move = false
	if waiting_for_kelly:
		_objective.text = "Stop Harold. [Z / A]"
	else:
		_objective.text = Chapter2Intro.objective() if Chapter2Intro.is_active() else ""
	_objective.visible = not busy and not DialogueBox.is_open()
	for sprite: CanvasItem in [fat_dude, crystowl, bramble]:
		DepthSort.apply(sprite, 30)


func _empty_basement() -> void:
	fat_dude.hide()
	crystowl.hide()
	bramble.hide()


## He's beating them as Kelly comes down the stairs. Then Kelly can walk up and stop him.
func _beating() -> void:
	busy = true
	for i in hit_count:
		await _hit(crystowl if i % 2 == 0 else bramble)
	busy = false
	_player.can_move = true
	waiting_for_kelly = true
	harold_talk.enabled = true


## Kelly interacts with Harold: their exchange, then the fight.
func _confront_harold() -> void:
	waiting_for_kelly = false
	harold_talk.enabled = false
	busy = true
	await DialogueBox.show_lines(Chapter2Intro.LINES.ch2_basement)
	var enemies: Array[FighterStats] = [Chapter2Intro.FAT_DUDE]
	var party: Array[FighterStats] = [Chapter2Intro.KELLY, Chapter2Intro.CRYSTOWL, Chapter2Intro.BRAMBLE]
	GameState.start_battle(enemies, false, party, Chapter2Intro.FAT_DUDE_WON)


## One lunge at target, with a hit sound and a red flash.
func _hit(target: CanvasItem) -> void:
	var from := fat_dude.position
	var lunge := create_tween()
	lunge.tween_property(fat_dude, "position", from.move_toward(target.position, lunge_distance), 0.12)
	lunge.tween_callback(func() -> void:
		SoundEffects.play(&"hit")
		target.self_modulate = Color(1, 0.45, 0.45)
	)
	lunge.tween_property(fat_dude, "position", from, 0.2)
	lunge.tween_callback(func() -> void: target.self_modulate = Color.WHITE)
	lunge.tween_interval(0.35)
	await lunge.finished


## After the win: Crystowl and Bramble join Kelly.
func _aftermath() -> void:
	busy = true
	await DialogueBox.show_lines(Chapter2Intro.LINES.ch2_fat_dude_after)
	var party: Array[FighterStats] = [Chapter2Intro.KELLY, Chapter2Intro.CRYSTOWL, Chapter2Intro.BRAMBLE]
	GameState.party.assign(party)
	GameState.set_flag(Chapter2Intro.SQUAD_JOINED)
	crystowl.hide()  # They come along with Kelly.
	bramble.hide()
	busy = false
	_player.can_move = true
