class_name Chapter2Intro
## Chapter 2 (Meeting the squad), Part 1 opening:
## 1. After Chapter 1's ending, Kelly wakes up on the living room couch the next morning (begin()).
## 2. Townsfolk around town (and the slime vendor) tell him about goods going missing. Once he's
##    heard them all, he realises the thefts follow a path that leads to his farm.
## 3. He camps out in the backyard (Chapter2Town's camp spot). At night Crystowl and Bramble sneak
##    in and steal from the garden; Kelly spots them and they flee to the right.
## 4. A Varkle blocks the way; Kelly fights it alone.
## 5. Kelly tracks them to their hiding spots (Chapter2Town.hideouts): behind the oak north of the
##    road, then behind the oak west of the bar. Each time he gets close they flee east; after the
##    last spot the chase east, off the right side of town, begins (not built yet).
## Chapter 1's flags stay set; while Chapter 2 is active, Chapter1Intro hands character
## behaviour to this file.

const STARTED := "chapter2_started"
const DAHLIA_MORNING_DONE := "ch2_dahlia_morning_done"
const PATH_FIGURED := "ch2_path_figured"
const CAMPED := "ch2_camped"
const THIEVES_SPOTTED := "ch2_thieves_spotted"
## Set when Kelly finds the pair at their last hiding spot; they flee east and the chase begins.
const THIEVES_FOUND := "ch2_thieves_found"
## Right after the thieves' first escape, a Varkle attacks Kelly. Set once Kelly beats it.
const VARKLE_WON := "ch2_varkle_won"
## TODO: Varkle's stats in this file are placeholders until the design is set.
const VARKLE := preload("res://assets/battle/enemies/varkle.tres")
const KELLY := preload("res://assets/battle/characters/kelly.tres")
## Everyone Kelly asks about the thefts. Each has an Npc with this npc_id in the Overworld.
const TOWNSFOLK := ["neighbour_north", "neighbour_middle", "neighbour_south", "slime_vendor"]

## All of Chapter 2's dialogue so far. Each line is [speaker, text].
## TODO: replace the placeholder lines below with the real dialogue.
const LINES := {
	# Morning at home.
	"ch2_dahlia_morning": [
		["Dahlia", "I heard there's a bunch of stuff going missing in the west side of town."],
		["Kelly", "Missing, how?"],
		["Dahlia", "Like someone - or something - is robbing those places."],
		["Kelly", "Huh, interesting. What if I camped out there and caught them in the act?"],
		["Dahlia", "You just got out of saving our kids from a sewer! Don't you want a break?!"],
		["Kelly", "No, something weird's going on with this town and I have to get to the bottom of it."],
	],
	"ch2_son": [["Michael", "TODO: Michael's line."]],
	"ch2_daughter": [["Michelle", "TODO: Michelle's line."]],
	"ch2_elementa": [["Elementa", "TODO: Elementa's line, back in the flower bed."]],
	# Asking around town.
	"ch2_neighbour_north": [
		["Neighbour", "TODO: crops went missing from their farm."],
	],
	"ch2_neighbour_middle": [
		["Neighbour", "TODO: goods were stolen from their store."],
	],
	"ch2_neighbour_south": [
		["Neighbour", "TODO: their farm was hit too, a few nights ago."],
	],
	"ch2_slime_vendor": [
		["Slime Vendor", "TODO: the vendor lost seeds from the stall."],
	],
	"ch2_townsfolk_again": [
		["Neighbour", "TODO: repeat line."],
	],
	# Once Kelly has heard everyone.
	"ch2_path_figured": [
		["Kelly", "TODO: the thefts are moving along a path... and our farm is next."],
		["Kelly", "TODO: I'll camp out in the backyard tonight and catch them."],
	],
	"ch2_dahlia_camp": [
		["Dahlia", "TODO: Dahlia's reaction to Kelly's plan to camp out."],
	],
	# The camp-out.
	"ch2_camp_start": [
		["Kelly", "TODO: Kelly settles in to keep watch."],
	],
	"ch2_thieves_spotted": [
		["Kelly", "TODO: an owl and a hedgehog... working together?!"],
		["Kelly", "TODO: Hey! Stop right there!"],
	],
	"ch2_after_spotted": [
		["Kelly", "TODO: they got away. I have to follow them."],
	],
	# A Varkle attacks Kelly just after the thieves get away.
	"ch2_varkle": [
		["Kelly", "TODO: A Varkle charges out of the dark at Kelly."],
	],
	# Finding them hiding behind the oak north of the road, before they flee east.
	"ch2_thieves_found": [
		["Kelly", "TODO: There you are!"],
		["Kelly", "TODO: Kelly calls out as they bolt to the right."],
	],
	# Finding them again, behind the oak west of the bar.
	"ch2_thieves_found_2": [
		["Kelly", "TODO: Found you again!"],
		["Kelly", "TODO: Kelly calls out as they bolt to the right again."],
	],
	"ch2_dahlia_after": [
		["Dahlia", "TODO: Dahlia's line after the thieves got away."],
	],
}


## Set when Kelly finds the pair at hiding spot index (0 = the first, see Chapter2Town.hideouts).
static func hideout_flag(index: int) -> String:
	return "ch2_hideout_found_%d" % index


static func is_active() -> bool:
	return GameState.has_flag(STARTED)


## Starts Chapter 2 the next morning, with Kelly in the kitchen to speak with Dahlia.
static func begin(tree: SceneTree) -> void:
	GameState.set_flag(STARTED)
	GameState.party.assign([preload("res://assets/battle/characters/kelly.tres")])  # Kelly on his own.
	SceneDoor._pending_spawn = "FromKitchen"
	SceneDoor._pending_facing = "down"
	tree.change_scene_to_file("res://scenes/House.tscn")


static func heard_count() -> int:
	return TOWNSFOLK.filter(func(id: String) -> bool: return GameState.has_flag("ch2_heard_" + id)).size()


## Which characters aren't around in Chapter 2. Dahlia is in the kitchen (not upstairs), and the
## kids and Elementa (in the flower bed) are home. Kelly starts the chapter on his own.
static func has_left(npc_id: String) -> bool:
	return npc_id == "wife"


static func talk_to(npc: Node) -> void:
	var npc_id: String = npc.npc_id
	if npc_id in TOWNSFOLK:
		var heard := GameState.has_flag("ch2_heard_" + npc_id)
		GameState.set_flag("ch2_heard_" + npc_id)
		await DialogueBox.show_lines(LINES["ch2_townsfolk_again" if heard else "ch2_" + npc_id])
		if heard_count() == TOWNSFOLK.size() and not GameState.has_flag(PATH_FIGURED):
			GameState.set_flag(PATH_FIGURED)
			await DialogueBox.show_lines(LINES.ch2_path_figured)
		return
	match npc_id:
		"wife_home":
			var key := "ch2_dahlia_morning"
			if GameState.has_flag(THIEVES_SPOTTED):
				key = "ch2_dahlia_after"
			elif GameState.has_flag(PATH_FIGURED):
				key = "ch2_dahlia_camp"
			await DialogueBox.show_lines(LINES[key])
			if key == "ch2_dahlia_morning":
				GameState.set_flag(DAHLIA_MORNING_DONE)
		"son":
			await DialogueBox.show_lines(LINES.ch2_son)
		"daughter":
			await DialogueBox.show_lines(LINES.ch2_daughter)
		"elementa":
			await DialogueBox.show_lines(LINES.ch2_elementa)


## The on-screen objective for the current step.
static func objective() -> String:
	if GameState.has_flag(THIEVES_FOUND):
		return "Chase the thieves east, off the right side of town. (Not built yet.)"
	if GameState.has_flag(THIEVES_SPOTTED):
		return "Track down the thieves."
	if GameState.has_flag(PATH_FIGURED):
		return "Camp out by the farm in the backyard tonight. [Z / A]"
	return "Ask around town about the missing goods. (%d/%d)" % [heard_count(), TOWNSFOLK.size()]


## Where StoryGuidance draws its arrows in the Overworld for the current step.
static func goals(scene: Node) -> Dictionary:
	var result := {}
	var town := scene.get_node_or_null("Chapter2Town")
	if town == null:
		if not GameState.has_flag(DAHLIA_MORNING_DONE):
			for npc in scene.get_tree().get_nodes_in_group("npc"):
				if npc.npc_id == "wife_home" and scene.is_ancestor_of(npc):
					result.dahlia = npc.global_position
		return result
	if town.busy:
		return result
	if not GameState.has_flag(PATH_FIGURED):
		for npc in scene.get_tree().get_nodes_in_group("npc"):
			if npc.npc_id in TOWNSFOLK and not GameState.has_flag("ch2_heard_" + npc.npc_id) and scene.is_ancestor_of(npc):
				result[npc.npc_id] = npc.global_position
	elif not GameState.has_flag(CAMPED):
		result.camp = town.camp_spot.global_position
	elif GameState.has_flag(THIEVES_SPOTTED) and not GameState.has_flag(THIEVES_FOUND):
		result.hideout = town.current_hideout()
	return result
