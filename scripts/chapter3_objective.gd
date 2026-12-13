extends Node
## Shows Chapter 3's current objective (Chapter3Intro.objective()) in the corner of the screen.

var _objective: Label


func _ready() -> void:
	if not Chapter3Intro.is_active():
		set_process(false)
		return
	_objective = Chapter2Intro.add_objective_label(self)


func _process(_delta: float) -> void:
	_objective.text = Chapter3Intro.objective()
	_objective.visible = not DialogueBox.is_open()
