extends Node2D
## Chapter 2 Part 2's final confrontation inside the criminals' burning hideout.

const LEADER := preload("res://assets/battle/enemies/criminal_leader.tres")
const KELLY := preload("res://assets/battle/characters/kelly.tres")
const TORCHY := preload("res://assets/battle/characters/torchy.tres")
const OOZUI := preload("res://assets/battle/characters/oozui.tres")
const LAMINAR := preload("res://assets/battle/characters/laminar.tres")

@onready var leader: Sprite2D = $CriminalLeader
@onready var laminar: AnimatedSprite2D = $Laminar
var _objective: Label


func _ready() -> void:
	if not Chapter2Intro.is_active() or not GameState.has_flag(Chapter2Intro.P2_LIZARD_MET):
		leader.hide()
		laminar.hide()
		return
	_objective = Chapter2Intro.add_objective_label(self)
	laminar.show()
	if GameState.has_flag(Chapter2Intro.P2_BOSS_WON):
		leader.hide()
		return

	await get_tree().process_frame
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if is_instance_valid(player):
		player.can_move = false
	await DialogueBox.show_lines(Chapter2Intro.LINES.ch2_p2_finale)
	if not is_inside_tree():
		return

	var party: Array[FighterStats] = [KELLY, TORCHY, OOZUI, LAMINAR]
	GameState.start_battle([LEADER], false, party, Chapter2Intro.P2_BOSS_WON)


func _process(_delta: float) -> void:
	if not is_instance_valid(_objective):
		return
	_objective.text = Chapter2Intro.objective()
	_objective.visible = not DialogueBox.is_open()
