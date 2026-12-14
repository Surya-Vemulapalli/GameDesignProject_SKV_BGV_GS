extends Node2D
## Chapter 2 Part 2's final confrontation inside the criminals' burning hideout.

const GREEN_HENCHMAN := preload("res://assets/battle/enemies/criminal_henchman_green.tres")
const YELLOW_HENCHMAN := preload("res://assets/battle/enemies/criminal_henchman_yellow.tres")
const LEADER := preload("res://assets/battle/enemies/criminal_leader.tres")
const KELLY := preload("res://assets/battle/characters/kelly.tres")
const TORCHY := preload("res://assets/battle/characters/torchy.tres")
const OOZUI := preload("res://assets/battle/characters/oozui.tres")
const LAMINAR := preload("res://assets/battle/characters/laminar.tres")

const PARTY: Array[FighterStats] = [KELLY, TORCHY, OOZUI, LAMINAR]

@onready var leader: Node2D = $CriminalLeader
@onready var laminar: AnimatedSprite2D = $Laminar
var _objective: Label


func _ready() -> void:
	$Laminar/Talk.enabled = false
	$Fires.visible = not GameState.has_flag(Chapter2Intro.P2_BOSS_WON)
	if not Chapter2Intro.is_active() or Chapter3Intro.is_active() or not GameState.has_flag(Chapter2Intro.P2_TORCHY_MET):
		$LaminarBlocker.queue_free()
		leader.hide()
		laminar.hide()
		return
	_objective = Chapter2Intro.add_objective_label(self)
	laminar.show()
	if GameState.has_flag(Chapter2Intro.P2_BOSS_WON):
		leader.hide()
		return
	if not GameState.has_flag(Chapter2Intro.P2_LIZARD_MET):
		laminar.play("idle_left")
		$Laminar/Talk.enabled = true
		$Laminar/Talk.interacted.connect(_meet_laminar)
		return

	await get_tree().process_frame
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if is_instance_valid(player):
		player.can_move = false
	await DialogueBox.show_lines(Chapter2Intro.LINES.ch2_p2_finale)
	if not is_inside_tree():
		return

	GameState.start_battle([LEADER], false, PARTY, Chapter2Intro.P2_BOSS_WON)


func _meet_laminar(_kind: String) -> void:
	$Laminar/Talk.enabled = false
	await DialogueBox.show_lines(Chapter2Intro.LINES.ch2_p2_lizard)
	if is_inside_tree():
		laminar.play("idle_up")
		GameState.start_battle([GREEN_HENCHMAN, YELLOW_HENCHMAN], false, PARTY, Chapter2Intro.P2_LIZARD_MET)


func _process(_delta: float) -> void:
	if not is_instance_valid(_objective):
		return
	if GameState.has_flag(Chapter2Intro.P2_BOSS_WON):
		_objective.text = Chapter2Intro.objective()
	elif GameState.has_flag(Chapter2Intro.P2_LIZARD_MET):
		_objective.text = "Confront the criminal leader."
	else:
		_objective.text = "Talk to Laminar."
	_objective.visible = not DialogueBox.is_open()
