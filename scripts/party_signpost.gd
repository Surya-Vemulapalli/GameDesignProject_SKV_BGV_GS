extends Node2D
## The sign-post at the fork (Chapter 3): interact to choose who travels with Kelly. Kelly is
## always in the party; up to max_companions of Chapter3Intro.COMPANIONS join him.

## How many companions can join Kelly (the battle rules allow four fighters in all).
@export var max_companions: int = 3


func _ready() -> void:
	add_to_group("interactable")


func can_interact() -> bool:
	return visible and not DialogueBox.is_open()


func interact() -> void:
	var names: Array[String] = []
	var ticked: Array[int] = []
	for i in Chapter3Intro.COMPANIONS.size():
		var member: FighterStats = Chapter3Intro.COMPANIONS[i]
		names.append(member.display_name)
		if member in GameState.party:
			ticked.append(i)
	var picked: Variant = await ChoiceMenu.pick_several(get_tree(), "Choose your party", names, ticked, max_companions)
	if picked == null:
		return
	var party: Array[FighterStats] = [Chapter3Intro.KELLY]
	for i: int in picked:
		party.append(Chapter3Intro.COMPANIONS[i])
	GameState.party.assign(party)
