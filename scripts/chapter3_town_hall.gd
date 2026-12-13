extends Node2D
## Chapter 3's town hall meeting (see Chapter3Intro): the other parents (Npcs with ids in
## Chapter3Intro.PARENTS) and Dahlia, who stays here once she and Kelly arrive. Shows the
## objective. Outside Chapter 3 the parents and Dahlia aren't here (Npc.has_left).

var _objective: Label


func _ready() -> void:
	if not Chapter3Intro.is_active():
		set_process(false)
		return
	if GameState.has_flag(Chapter3Intro.DAHLIA_MORNING_DONE):
		GameState.set_flag(Chapter3Intro.ARRIVED_HALL)  # Dahlia stops following and waits here.
	_objective = Chapter2Intro.add_objective_label(self)


func _process(_delta: float) -> void:
	_objective.text = Chapter3Intro.objective()
	_objective.visible = not DialogueBox.is_open()
