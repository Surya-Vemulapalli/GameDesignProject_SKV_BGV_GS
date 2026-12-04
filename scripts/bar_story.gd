extends Node2D

## The bar scene's first visit: dialogue carries the confrontation because the project
## does not yet have a battle system to run the fight itself.
const OPENING := [
	["Wife", "It is good to have an ordinary evening together for once."],
	["Bartender", "Good evening, Kelly. The usual?"],
	["Kelly", "Please."],
	["Troublemaker", "You are Kelly, aren't you? We know the man you attacked at the market."],
	["Troublemaker", "You made an enemy of our friend. Now you answer to us."],
	["Wife", "Please, let's not make a scene here."],
	["Kelly", "They pulled weapons. I won't let them threaten people."],
	["Troublemaker", "Then stand and fight."],
]
const AFTER_FIGHT := [
	["Wife", "Kelly! You picked a fight in the middle of a crowded bar! Someone could have been hurt."],
	["Kelly", "They came after us. I was trying to protect everyone."],
	["Troublemaker", "This isn't over. We'll kill your wife, and then you'll understand."],
]
const TORCHY := [
	["Torchy", "That's enough. You threaten his family, you answer to me."],
	["Torchy", "Get out of here—and don't come back."],
	["Troublemaker", "What are you?"],
	["Torchy", "Torchy. Kelly and I served together in the war."],
	["Kelly", "Torchy? I thought you were gone for good."],
	["Torchy", "Not while my friends need me."],
	["Wife", "Thank you for stepping in. Kelly, we're talking about this later."],
]

@onready var torchey: Sprite2D = get_node("../Torchy")

func _ready() -> void:
	if GameState.has_flag("bar_story_complete"):
		return
	await get_tree().process_frame
	await DialogueBox.show_lines(OPENING)
	# Represent the fight and its outcome in the existing dialogue presentation.
	await DialogueBox.show_lines([
		["Narration", "Kelly and the troublemakers clash. After a hard fight, Kelly defeats them."],
	])
	await DialogueBox.show_lines(AFTER_FIGHT)
	torchey.visible = true
	await DialogueBox.show_lines(TORCHY)
	GameState.set_flag("bar_story_complete")
