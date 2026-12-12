class_name Chapter1Intro
## The start of Chapter 1: Kelly has to talk to his wife, both kids and Elementa. After that,
## talking to the wife again starts the carrot-seed talk: she takes the kids to school (they
## leave the house) and Kelly may leave the yard.

## Set once the seed talk is done. Doors that keep Kelly in the yard check this flag.
const SEED_TALK_DONE := "seed_talk_done"
## Everyone Kelly must talk to first. These match each Npc's npc_id.
const REQUIRED := ["wife", "son", "daughter", "elementa"]
## The first fight, right after slime_vendor_first: Kelly alone against the market burglar.
const KELLY := preload("res://assets/battle/characters/kelly.tres")
const MARKET_BURGLAR := preload("res://assets/battle/enemies/jorgan_market.tres")
## Set when that fight starts / once Kelly has won it and the burglar has run off.
const MARKET_FIGHT_STARTED := "market_fight_started"
const MARKET_FIGHT_WON := "market_fight_won"
## Set when the slime vendor gives Kelly the 3 free packets of wheat seeds.
const GOT_FREE_WHEAT_SEEDS := "got_free_wheat_seeds"
## These characters are gone from the house after the seed talk.
const LEAVE_AFTER_SEED_TALK := ["wife", "son", "daughter"]
## Characters who only appear once a flag is set: Dahlia is back home in the kitchen after the
## market fight.
const ARRIVE_AFTER := {"wife_home": MARKET_FIGHT_WON}

## Back home: when Kelly talks to Dahlia in the kitchen, he explains how planting works, and can
## then plant the seeds himself in the empty garden plots (GardenPlot). PLANTING_DONE is set once
## every packet is planted.
const PLANTING_STARTED := "planting_started"
const PLANTING_DONE := "planting_done"
## Seed packets Kelly has to plant: the carrot seeds he bought and the 3 free wheat packets.
const SEED_PACKETS := {"carrot": 1, "wheat": 3}
const SEED_NAMES := {"carrot": "Carrot", "wheat": "Wheat"}
## Shown on screen in the backyard until all the seeds are planted.
const PLANTING_HINT := "Stand next to an empty plot and press Z to plant."

## All of the intro's dialogue. Each line is [speaker, text], or [speaker, text, pose] to put the
## speaker in a pose for that line (e.g. "knife" for the burglar; see MarketBurglar).
## TODO: replace the placeholder lines below with the real dialogue.
const LINES := {
	# Talking to each character for the first time.
	"wife_first": [
		["Dahlia", "Good morning honey, I hope for another wonderful day."],
		["Kelly", "Good morning honey."],
		["Kelly", "What time is it?"],
		["Dahlia", "It's 7:30 in the morning."],
		["Kelly", "It seems like I overslept."],
		["Kelly", "Sorry about that."],
		["Dahlia", "Oh no problem."],
		["Dahlia", "I bet you were exhausted last night from trying to plant the crops!"],
		["Kelly", "It did take me a while, but I managed to get them planted, but we need more carrots to plant."],
		["Dahlia", "We will handle that soon."],
	],
	"son_first": [
		["Michael", "Good morning dad."],
		["Kelly", "Good morning Michael. Are you ready for school?"],
		["Michael", "I am mostly ready, but I'm kinda nervous about this exam."],
		["Kelly", "Didn't you study for it?"],
		["Michael", "Yes I did, but I feel like no matter how much I study, it never seems like enough?"],
		["Kelly", "Remember, do the best you can."],
		["Michael", "Yes dad."],
	],
	"daughter_first": [
		["Michelle", "Good morning dad."],
		["Kelly", "Good morning Michelle. Are you ready for school?"],
		["Michelle", "Don't worry dad, I have my presentation ready."],
		["Kelly", "Remember to memorize your presentation instead of trying to read off of it."],
	],
	"elementa_first": [
		["Kelly", "Good morning Elementa."],
		["Elementa","Good morning Kelly!!!"],
		["Kelly", "How is the bed of flowers for you?"],
		["Elementa", "They are so beautiful, that I have a hard time leaving this place."],
	],
	# Talking to someone again before the seed talk.
	"wife_again": [
		["Dahlia", "Why not talk to the kids?"],
	],
	"wife_check_elementa": [
		["Dahlia", "Check on Elementa in the garden, please."],
	],
	"son_again": [
		["Michael", "Didn't you already talk to me?"],
	],
	"daughter_again": [
		["Michelle", "You talked to me already!"],
	],
	"elementa_again": [
		["Elementa", "We conversed already"],
	],
	# Talking to the wife after talking to all four.
	"kelly_should_tell_dahlia": [
		["Kelly", "(I should tell Dahlia that I'll go to the store.)"],
	],
	# Talking to the wife after talking to all four.
	"wife_seed_talk": [
		["Kelly", "We ran out of carrot seeds, so I'll go buy some."],
		["Kelly", "In the meantime, could you take the kids to school?"],
		["Dahlia", "Of course, I'll get them ready."],
		["Kelly", "Thanks honey."],
	],
	# Seed stall vendor.
	"slime_vendor_first": [
		["Slime Vendor", "Welcome, welcome! Fresh seeds, best prices in Remi Town!"],
		["Slime Vendor", "Carrot seeds, wheat seeds - you name it, I got it."],
		["Kelly", "Can I get some carrot seeds, please?"],
		["Slime Vendor", "That will be $5."],
		["Kelly", "Here you go."],
		["Slime Vendor", "Have a great d-"],
		["Burglar", "HAND OVER THE MONEY!!!!"],
		["Slime Vendor", "Who are you?"],
		["Burglar", "NO QUESTIONS!!!", "knife"],
		["Burglar","HAND OVER THE MONEY OR ELSE I END YOU!!!"],
		["Kelly", "Don't you have better things to do than-"],
		["Burglar", "IF YOU DON'T SHUT UP, I WILL END YOU!!!"],
		["Kelly", "Hey vendor, let me handle this for you, okay?"],
		["Slime Vendor", "That would be great."]
	],
	# After Kelly wins the market fight (played by MarketBurglar in the Overworld).
	"burglar_flees": [
		["Burglar", "Drats, I gotta get out of here."],
	],
	"slime_vendor_thanks": [
		["Slime Vendor", "Thank you so much!"],
		["Slime Vendor", "Here, take 3 more packets of wheat seeds, free of charge."],
		["", "Kelly received 3 packets of wheat seeds."],
	],
	"slime_vendor_again": [
		["Slime Vendor", "Thank you so much"],
	],
	# Back home after the market, Dahlia in the kitchen.
	"wife_home_first": [
		["Dahlia", "Welcome back, what happened?"],
		["Kelly", "I got the seeds."],
		["Kelly", "I'm gonna go outside and plant them."],
	],
	"wife_home_planting": [
		["Kelly", "I need to make sure to plot these seeds in the empty plot."],
	],
	"wife_home_done": [
		["Dahlia", "Thanks for planting the seeds."],
		["Kelly", "No problem."],
		["Kelly", "Let's grab lunch at the bar."],
		["Dahlia", "Oh yes, I am craving their barbecue wings so much."]
	],
	"chapter2_start": [
		["Dahlia", "I heard there's a bunch of stuff going missing in the west side of town."],
		["Kelly", "Missing, how?"],
		["Dahlia", "Like someone - or something - is robbing those places."],
		["Kelly", "Huh, interesting. What if I camped out there and caught them in the act?"],
		["Dahlia", "You just got out of saving our kids from a sewer! Don't you want a break?!"],
		["Kelly", "No, something weird's going on with this town and I have to get to the bottom of it."],
	],
	# Choosing which seeds to plant in an empty plot.
	"plant_which": ["", "Which seeds should Kelly plant here?"],
	# Trying to leave the yard before the seed talk.
	"yard_locked": [
		["Kelly", "(I should check on everyone first.)"],
	],
	"bar_confrontation": [
		["Green", "You!"],
		["Kelly", "Huh?"],
		["Yellow", "You stopped our friend's robbery over at the seed market."],
		["Green", "You're gonna pay for this!"],
	],
	"bar_after_fight": [
		["Dahlia", "Getting into fights in public? Kelly, grow up!"],
		["Green", "Watch out bud, I'm gonna kill her too!"],
	],
	"bar_torchy_intervention": [
		["Torchy", "Good seeing you again, Kelly. Been a long time since our war days, huh?"],
	],
}


static func is_ready_for_seed_talk() -> bool:
	for npc_id in REQUIRED:
		if not GameState.has_flag("talked_" + npc_id):
			return false
	return true


## True when this character shouldn't be in the scene: they've left, or haven't arrived yet.
static func has_left(npc_id: String) -> bool:
	if Chapter2Intro.is_active():
		return Chapter2Intro.has_left(npc_id)
	if npc_id.begins_with("neighbour_"):
		return true  # Chapter 2's townsfolk.
	if npc_id == "elementa" and GameState.has_flag("recruited_elementa"):
		return true
	if ARRIVE_AFTER.has(npc_id) and not GameState.has_flag(ARRIVE_AFTER[npc_id]):
		return true
	return npc_id in LEAVE_AFTER_SEED_TALK and GameState.has_flag(SEED_TALK_DONE)


## What's planted in garden plot number plot_index ("" if nothing).
static func planted_in(plot_index: int) -> String:
	return str(GameState.get_value("garden_plot_%d" % plot_index, ""))


## Packets of this kind of seed Kelly still has to plant.
static func seeds_left(kind: String) -> int:
	var used := 0
	for key: String in GameState.flags:
		if key.begins_with("garden_plot_") and str(GameState.flags[key]) == kind:
			used += 1
	return SEED_PACKETS.get(kind, 0) - used


static func plant(plot_index: int, kind: String) -> void:
	GameState.set_value("garden_plot_%d" % plot_index, kind)
	for seed_kind: String in SEED_PACKETS:
		if seeds_left(seed_kind) > 0:
			return
	GameState.set_flag(PLANTING_DONE)


static func talk_to(npc: Node) -> void:
	if Chapter2Intro.is_active():
		await Chapter2Intro.talk_to(npc)
		return
	var npc_id: String = npc.npc_id
	if npc_id == "slime_vendor" and not GameState.has_flag(SEED_TALK_DONE):
		await DialogueBox.show_lines(LINES.yard_locked)
		return
	if npc_id == "wife_home":
		if GameState.has_flag("chapter1_complete") and not GameState.has_flag("chapter2_started"):
			await DialogueBox.show_lines(LINES.chapter2_start)
			GameState.set_flag("chapter2_started")
			return
		var home_key := "wife_home_first"
		if GameState.has_flag(PLANTING_DONE):
			home_key = "wife_home_done"
		elif GameState.has_flag(PLANTING_STARTED):
			home_key = "wife_home_planting"
		GameState.set_flag(PLANTING_STARTED)
		await DialogueBox.show_lines(LINES[home_key])
		if home_key == "wife_home_done":
			GameState.set_flag("bar_invited")
		return
	if npc_id == "wife" and is_ready_for_seed_talk() and not GameState.has_flag(SEED_TALK_DONE):
		GameState.set_flag(SEED_TALK_DONE)
		await DialogueBox.show_lines(LINES.wife_seed_talk)
		# Walk wife to the stairs, then remove her.
		await _walk_family_to_stairs(npc)
		return

	var flag := "talked_" + npc_id
	var talked_kids := GameState.has_flag("talked_son") and GameState.has_flag("talked_daughter")
	var talked_elementa := GameState.has_flag("talked_elementa")
	var key: String
	if npc_id == "wife" and GameState.has_flag(flag):
		key = "wife_check_elementa" if talked_kids and not talked_elementa else "wife_again"
	else:
		key = npc_id + ("_again" if GameState.has_flag(flag) else "_first")
	GameState.set_flag(flag)
	if npc_id == "slime_vendor" and not GameState.has_flag(GOT_FREE_WHEAT_SEEDS):
		await _play_burglar_interruption(npc)
		return
	if LINES.has(key):
		await DialogueBox.show_lines(LINES[key])
	# After the last required NPC is talked to, show Kelly's inner thought once.
	if is_ready_for_seed_talk() and not GameState.has_flag("kelly_inner_thought_done"):
		GameState.set_flag("kelly_inner_thought_done")
		await DialogueBox.show_lines(LINES.kelly_should_tell_dahlia)


## The seed purchase: just before the burglar's first line, he walks in from the right to the
## stand. When the dialogue ends, Kelly fights him alone, with no running away.
static func _play_burglar_interruption(vendor: Node) -> void:
	var lines: Array = LINES.slime_vendor_first
	var first_burglar_line := lines.size()
	for i in lines.size():
		if lines[i][0] == "Burglar":
			first_burglar_line = i
			break
	await DialogueBox.show_lines(lines.slice(0, first_burglar_line))
	var burglar := vendor.get_tree().get_first_node_in_group(MarketBurglar.GROUP) as MarketBurglar
	if burglar:
		await burglar.walk_in()
	await DialogueBox.show_lines(lines.slice(first_burglar_line))
	GameState.set_flag(MARKET_FIGHT_STARTED)
	GameState.start_battle([MARKET_BURGLAR], false, [KELLY], "market_battle_won")


## Walks the wife and kids to the stairs, then removes them from the scene.
static func _walk_family_to_stairs(wife: Node) -> void:
	var tree := wife.get_tree()
	if not tree:
		wife.queue_free()
		return

	var current_scene := tree.current_scene
	if not current_scene:
		wife.queue_free()
		return

	var scene_name := current_scene.name

	# If we're upstairs, walk Dahlia to the stairs tile by tile.
	if scene_name == "HouseUpstairs":
		GameState.set_flag("dahlia_going_downstairs")
		await _walk_tile_by_tile(wife, Vector2(392, 488))
		if is_instance_valid(wife):
			wife.queue_free()
		return

	# If we're downstairs (House scene), walk everyone to the front door.
	var son: Node2D = null
	var daughter: Node2D = null
	for n in tree.get_nodes_in_group("npc"):
		if n.npc_id == "son":
			son = n
		elif n.npc_id == "daughter":
			daughter = n

	# Start all three walking simultaneously and wait for Dahlia to finish.
	if son:
		walk_to_front_door(son, -32.0)
	if daughter:
		walk_to_front_door(daughter, 32.0)
	await walk_to_front_door(wife, 0.0)

	# Any of them may already be gone if the scene changed while they walked.
	for member in [wife, son, daughter]:
		if is_instance_valid(member):
			member.queue_free()
	GameState.set_flag("family_left_house")


## Where the family leaves the living room on their way out of the house: its doorway to the
## kitchen (the front door is in Entrance.tscn, past the kitchen).
const FRONT_DOOR := Vector2(620, 224)


## Walks a character in the living room out through the kitchen doorway, offset up or down so
## several can go through it side by side.
static func walk_to_front_door(npc: Node2D, offset: float) -> void:
	await _walk_tile_by_tile(npc, FRONT_DOOR + Vector2(0, offset))


## Moves an NPC one 32px tile at a time toward destination, updating facing each step.
static func _walk_tile_by_tile(npc: Node2D, destination: Vector2) -> void:
	# Characters (Npc) wait for the player to step aside instead of walking through them.
	if npc.has_method("walk_to"):
		await npc.walk_to(destination)
		return
	const TILE_SIZE := 32.0
	const STEP_DURATION := 0.18

	while npc.global_position.distance_to(destination) > 1.0:
		var diff := destination - npc.global_position
		var step := Vector2.ZERO

		if absf(diff.x) >= absf(diff.y):
			step.x = minf(TILE_SIZE, absf(diff.x)) * signf(diff.x)
		else:
			step.y = minf(TILE_SIZE, absf(diff.y)) * signf(diff.y)

		var next_pos := npc.global_position + step

		# Update facing direction before the step.
		if npc.has_method("_face_toward"):
			npc._face_toward(next_pos)

		var tween := npc.create_tween()
		tween.tween_property(npc, "global_position", next_pos, STEP_DURATION)
		await tween.finished
