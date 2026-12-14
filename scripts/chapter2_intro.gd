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
##    last spot they run off the right side of town.
## 6. In the outskirts east of town (Outskirts.tscn, random Varkle/Colamus/Woodall/Stoneskua/Sludge-snake encounters) Kelly sees
##    them run into the house at the end of the road (Chapter2Chase), and follows them inside.
## 7. In the basement (FatDudeBasement.tscn) Harold, the old man who owns them, is beating them.
##    Kelly goes up to him, and Kelly, Crystowl and Bramble fight him together (Chapter2Basement);
##    afterwards the pair join Kelly.
## 8. Torchy calls about a criminal group in Remi Town. Kelly meets Oozui, Torchy, and Laminar,
##    then confronts the group's electric boss at their burning base.
## Chapter 1's flags stay set; while Chapter 2 is active, Chapter1Intro hands character
## behaviour to this file. Chapter 2's flags stay set in Chapter 3 too, so is_active() stays true;
## from then on this file hands the same things on to Chapter3Intro.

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
const CRYSTOWL := preload("res://assets/battle/characters/crystowl.tres")
const BRAMBLE := preload("res://assets/battle/characters/bramble.tres")
## Set once Kelly has seen the pair run into the house at the end of the outskirts road.
const THIEVES_IN_HOUSE := "ch2_thieves_in_house"
## The basement boss fight (Kelly, Crystowl and Bramble against the pair's owner).
const FAT_DUDE_WON := "ch2_fat_dude_won"
## Harold (the story's "Fat Dude"). TODO: his stats and battle sprite are placeholders.
const FAT_DUDE := preload("res://assets/battle/enemies/fat_dude.tres")
## Set after the fight, once Crystowl and Bramble have joined Kelly's party.
const SQUAD_JOINED := "ch2_crystowl_bramble_joined"
## Set after Torchy's call about the hostile takeover in Remi Town (on leaving Harold's house).
const TORCHY_CALLED := "ch2_torchy_called"
const P2_SLIME_MET := "ch2_p2_slime_met"
const P2_TORCHY_MET := "ch2_p2_torchy_met"
const P2_LIZARD_MET := "ch2_p2_lizard_met"
const P2_BOSS_WON := "ch2_p2_boss_won"
const P2_ENDING_DONE := "ch2_p2_ending_done"
## Everyone Kelly asks about the thefts. Each has an Npc with this npc_id in the Overworld.
const TOWNSFOLK := ["neighbour_north", "neighbour_middle", "neighbour_south", "slime_vendor"]

## All of Chapter 2's dialogue so far. Each line is [speaker, text].
const LINES := {
	# Morning at home.
	"ch2_dahlia_morning": [
		["Dahlia", "I heard there's a bunch of stuff going missing in the east side of town."],
		["Kelly", "Missing, how?"],
		["Dahlia", "Like someone - or something - is robbing those places."],
		["Kelly", "Huh, interesting. What if I camped out there and caught them in the act?"],
		["Dahlia", "You just got out of saving our kids from a sewer! Don't you want a break?!"],
		["Kelly", "No, something weird's going on with this town and I have to get to the bottom of it."],
	],
	"ch2_talk_to_dahlia_first": [
		["Kelly", "I should talk to Dahlia before leaving the house."],
	],
	"ch2_bar_closed": [
		["Kelly", "I don't have time to stop at the bar while the thieves are still out there."],
	],
	"ch2_son": [
		["Michael", "Dad, I'm scared. Something seems weird."],
		["Kelly", "There's nothing to worry about, I'll get to the bottom of everything."],
	],
	"ch2_daughter": [
		["Michelle", "Dad, what's going on?"],
		["Kelly", "Nothing to worry about, sweetheart. It's just a little mystery I need to solve."],
	],
	"ch2_elementa": [["Elementa", "Stay safe out there, Kelly."]],
	# Asking around town.
	"ch2_neighbour_north": [
		["Neighbour", "Crazy thing just happened - some crops from my farm went missing last night."],
	],
	"ch2_neighbour_middle": [
		["Neighbour", "Yeah, some goods were stolen from my store, and even crazier, our security cameras look like they were bitten off."],
	],
	"ch2_neighbour_south": [
		["Neighbour", "My farm was hit a few nights ago, and I have no idea who - or what - did it."],
	],
	"ch2_slime_vendor": [
		["Kelly", "Hey, anything weird happen lately?"],
		["Slime Vendor", "Yeah, it's the most bizarre thing, I lost some seeds from my stall!"],
	],
	"ch2_townsfolk_again": [
		["Neighbour", "Uh... watch any good movies lately?"],
	],
	# Once Kelly has heard everyone.
	"ch2_path_figured": [
		["Kelly", "The thefts are moving along a path... and our farm is next."],
		["Kelly", "I'll camp out in the backyard tonight and catch them."],
	],
	"ch2_dahlia_camp": [
		["Dahlia", "Camping out to find criminals? How many movies have you been watching lately?"],
		["Kelly", "It's the perfect plan! I'll catch them in the act."],
		["Dahlia", "Well, what if they're violent? Haven't you gotten into enough trouble already?"],
		["Kelly", "Don't worry, I'll be careful."],
	],
	# The camp-out.
	"ch2_camp_start": [
		["Kelly", "Ahh... a nice night of watching the stars and solving mysteries."],
	],
	"ch2_thieves_spotted": [
		["Kelly", "An owl and a hedgehog... working together?!"],
		["Kelly", "Hey! Stop right there!"],
	],
	"ch2_after_spotted": [
		["Kelly", "They got away. I have to follow them."],
	],
	# A Varkle attacks Kelly just after the thieves get away.
	"ch2_varkle": [
		["Kelly", "Is that a Varkle?!"],
	],
	# Finding them hiding behind the oak north of the road, before they flee east.
	"ch2_thieves_found": [
		["Kelly", "There you are!"],
		["Kelly", "Stop right there!"],
	],
	# Finding them again, behind the oak west of the bar.
	"ch2_thieves_found_2": [
		["Kelly", "Found you again!"],
		["Kelly", "Hey! Stop!"],
	],
	"ch2_dahlia_after": [
		["Dahlia", "The thieves got away? Okay, you can just stay home now, right? Surely someone will find them."],
		["Kelly", "No, I have to solve this mystery once and for all."],
	],
	# The outskirts: Kelly catches sight of them just before they run into the house.
	"ch2_outskirts": [
		["Kelly", "There they are! Where are they going?"],
	],
	# The basement: Kelly walks in on the old man beating them.
	"ch2_basement": [
		["Harold", "Crystowl, Bramble, you two had one job. ONE JOB! Why are you empty-handed?"],
		["Kelly", "Hey. Stop using these animals as your henchmen."],
		["Harold", "You're not safe either, bud."],
	],
	# Leaving Harold's house: Torchy calls Kelly.
	"ch2_torchy_call": [
		["Torchy", "Kelly! There's a hostile takeover going on in Remi Town!"],
		["Kelly", "I'm coming. We need to stop them before anyone else gets hurt."],
	],
	"ch2_p2_poison": [["Criminal", "You... poisoned me..."], ["Oozui", "I did. They were forcing me to make poison for their crew."], ["Kelly", "Then help us stop them."], ["Oozui", "Gladly. Their base is burning already. Torchy must be there."]],
	"ch2_p2_torchy": [["Torchy", "I set their hideout ablaze. They have been terrorizing this town for too long."], ["Kelly", "We need to get inside and stop their leader."], ["Torchy", "Then let's finish this together."]],
	"ch2_p2_lizard": [["Laminar", "The boss gave me a place when nobody else would. I won't betray him."], ["Kelly", "He made you fight for him and poisoned people through Oozui. That's not loyalty; he's using you."], ["Laminar", "...You're right. I'll help you put an end to this."]],
	"ch2_p2_finale": [["Criminal Leader", "You made it through the fire. Now feel the full force of my power!"], ["Kelly", "This ends now."]],
	"ch2_p2_home": [["Michael", "Dad! You're back!"], ["Michelle", "Come play with us!"], ["Dahlia", "For a little while, let's just be together."], ["Kelly", "Of course. I love you all."]],
	# After the fight: Crystowl and Bramble join Kelly.
	"ch2_fat_dude_after": [
		["Kelly", "You're both safe now. You don't have to go back to him."],
		["Crystowl", "We'll come with you. Thank you for standing up for us."],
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
	SceneDoor._pending_spawn = "FromLivingRoom"
	SceneDoor._pending_facing = "down"
	tree.change_scene_to_file("res://scenes/Kitchen.tscn")


static func heard_count() -> int:
	return TOWNSFOLK.filter(func(id: String) -> bool: return GameState.has_flag("ch2_heard_" + id)).size()


## Which characters aren't around in Chapter 2. Dahlia is in the kitchen (not upstairs), and the
## kids and Elementa (in the flower bed) are home. Kelly starts the chapter on his own.
static func has_left(npc_id: String) -> bool:
	if Chapter3Intro.is_active():
		return Chapter3Intro.has_left(npc_id)
	if npc_id == "wife_home" and GameState.has_flag(P2_BOSS_WON) and not GameState.has_flag(P2_ENDING_DONE):
		return true  # Waiting with the kids in the living room for the ending (Chapter2Ending).
	return npc_id == "wife" or npc_id.begins_with("parent_") or npc_id == "dahlia_town_hall"


static func talk_to(npc: Node) -> void:
	if Chapter3Intro.is_active():
		await Chapter3Intro.talk_to(npc)
		return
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
	if Chapter3Intro.is_active():
		return Chapter3Intro.objective()
	if GameState.has_flag(TORCHY_CALLED):
		if GameState.has_flag(P2_ENDING_DONE): return "CHAPTER 2 END"
		if GameState.has_flag(P2_BOSS_WON): return "Go home to Dahlia and the kids."
		if GameState.has_flag(P2_LIZARD_MET): return "Enter the burning base and confront its leader."
		if GameState.has_flag(P2_TORCHY_MET): return "Enter the burning criminal base."
		if GameState.has_flag(P2_SLIME_MET): return "Find Torchy at the burning hideout."
		return "Find the slime person near the poisoned criminal."
	if GameState.has_flag(SQUAD_JOINED):
		return "Leave Harold's house."
	if GameState.has_flag(THIEVES_IN_HOUSE):
		return "Follow the thieves into the house at the end of the road."
	if GameState.has_flag(THIEVES_FOUND):
		return "Chase the thieves east, off the right side of town."
	if GameState.has_flag(THIEVES_SPOTTED):
		return "Track down the thieves."
	if GameState.has_flag(PATH_FIGURED):
		return "Camp out by the farm in the backyard tonight. [Z / A]"
	return "Ask around town about the missing goods. (%d/%d)" % [heard_count(), TOWNSFOLK.size()]


## Where StoryGuidance draws its arrows in the Overworld for the current step.
static func goals(scene: Node) -> Dictionary:
	if Chapter3Intro.is_active():
		return Chapter3Intro.goals(scene)
	var result := {}
	# After the leader is beaten: head home to the living room for the ending (Chapter2Ending).
	if GameState.has_flag(P2_BOSS_WON) and not GameState.has_flag(P2_ENDING_DONE):
		var way_home := {"res://scenes/CriminalHideout.tscn": "Doorways/ToTown", "res://scenes/Overworld.tscn": "World/Doorways/HouseDoor", "res://scenes/Entrance.tscn": "Doorways/ToKitchen", "res://scenes/Kitchen.tscn": "Doorways/ToLivingRoom"}
		var door := scene.get_node_or_null(way_home.get(scene.scene_file_path, "")) as Node2D
		if door:
			result.home = door.global_position
		return result
	if GameState.has_flag(TORCHY_CALLED):
		if GameState.has_flag(P2_TORCHY_MET):
			var hideout_door := scene.get_node_or_null("Chapter1Town/House9/EntranceMarker/Doorway") as Node2D
			if hideout_door:
				result.hideout = hideout_door.global_position
			elif scene.scene_file_path == "res://scenes/CriminalHideout.tscn" and not GameState.has_flag(P2_LIZARD_MET):
				result.laminar = scene.get_node("Laminar").global_position
		elif GameState.has_flag(P2_SLIME_MET):
			var torchy := scene.get_node_or_null("Chapter2Part2/Torchy") as Node2D
			if torchy:
				result.torchy = torchy.global_position
		else:
			var slime := scene.get_node_or_null("Chapter2Part2/Slime") as Node2D
			if slime:
				result.oozui = slime.global_position
		return result
	var basement := scene.get_node_or_null("Chapter2Basement")
	if basement:
		if basement.waiting_for_kelly:
			result.harold = basement.fat_dude.global_position
		return result
	var chase := scene.get_node_or_null("Chapter2Chase")
	if chase:
		if not chase.busy and GameState.has_flag(THIEVES_IN_HOUSE) and not GameState.has_flag(FAT_DUDE_WON):
			result.house = chase.house_door.global_position
		return result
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
	elif GameState.has_flag(THIEVES_FOUND) and not GameState.has_flag(FAT_DUDE_WON):
		result.east = town.outskirts_door.global_position
	return result


## The objective text in the corner of the screen, styled like the rest of the HUD. Its owner
## keeps the text up to date.
static func add_objective_label(owner_node: Node) -> Label:
	var hud := CanvasLayer.new()
	owner_node.add_child(hud)
	var label := Label.new()
	label.position = Vector2(24, 16)
	label.add_theme_font_override("font", preload("res://assets/fonts/Tiny5.ttf"))
	label.add_theme_font_size_override("font_size", 25)
	label.add_theme_color_override("font_shadow_color", Color.BLACK)
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	hud.add_child(label)
	return label
