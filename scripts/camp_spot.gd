extends Node2D
## Chapter 2: the spot in the backyard where Kelly camps out. Usable (interact) once he's worked
## out that his farm is next, until he has camped out.


func _ready() -> void:
	add_to_group("interactable")


func can_interact() -> bool:
	return GameState.has_flag(Chapter2Intro.PATH_FIGURED) and not GameState.has_flag(Chapter2Intro.CAMPED)


func interact() -> void:
	if can_interact():
		get_parent().start_camp_out()
