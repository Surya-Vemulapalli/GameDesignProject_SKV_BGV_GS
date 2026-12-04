class_name Chapter1Intro
## The start of Chapter 1: Kelly has to talk to his wife, both kids and Elementa. After that,
## talking to the wife again starts the carrot-seed talk: she takes the kids to school (they
## leave the house) and Kelly may leave the yard.

## Set once the seed talk is done. Doors that keep Kelly in the yard check this flag.
const SEED_TALK_DONE := "seed_talk_done"
## Everyone Kelly must talk to first. These match each Npc's npc_id.
const REQUIRED := ["wife", "son", "daughter", "elementa"]
## These characters are gone from the house after the seed talk.
const LEAVE_AFTER_SEED_TALK := ["wife", "son", "daughter"]

## All of the intro's dialogue. Each line is [speaker, text].
## TODO: replace the placeholder lines below with the real dialogue.
const LINES := {
	# Talking to each character for the first time.
	"wife_first": [
		["Dahlia", "Good morning honey, I hope for another wonderful day."],
		["Dahlia", "I didn't wake you up earlier because you were exhausted last night trying to plant the crops."],
		["Kelly", "It did take me a while, but I managed to get them planted, but we need more carrots to plant."],
		["Dahlia", "We will handle that soon."],
	],
	"son_first": [
		["Michael", "TODO: son's first line."],
	],
	"daughter_first": [
		["Michelle", "Good morning dad."],
		["Kelly", "Good morning Michelle. Are you ready for school?"],
	],
	"elementa_first": [
		["Elementa", "TODO: Elementa's first line."],
	],
	# Talking to someone again before the seed talk.
	"wife_again": [
		["Dahlia", "Why not talk to the kids?"],
	],
	"wife_check_elementa": [
		["Dahlia", "Check on Elementa please."],
	],
	"son_again": [
		["Michael", "TODO: son's repeat line."],
	],
	"daughter_again": [
		["Michelle", "TODO: daughter's repeat line."],
	],
	"elementa_again": [
		["Elementa", "TODO: Elementa's repeat line."],
	],
	# Talking to the wife after talking to all four.
	"wife_seed_talk": [
		["Kelly", "TODO: we ran out of carrot seeds, so I'll go buy some."],
		["Kelly", "TODO: in the meantime, could you take the kids to school?"],
		["Dahlia", "TODO: wife agrees."],
	],
	# Seed stall vendor.
	"slime_vendor_first": [
		["Slime Vendor", "Welcome, welcome! Fresh seeds, best prices in Remi Town!"],
		["Slime Vendor", "Carrot seeds, wheat seeds — you name it, I got it."],
	],
	"slime_vendor_again": [
		["Slime Vendor", "Anything else catch your eye?"],
	],
	# Trying to leave the yard before the seed talk.
	"yard_locked": [
		["Kelly", "TODO: I should check on everyone first."],
	],
}


static func is_ready_for_seed_talk() -> bool:
	for npc_id in REQUIRED:
		if not GameState.has_flag("talked_" + npc_id):
			return false
	return true


## True when this character should no longer be in the house.
static func has_left(npc_id: String) -> bool:
	return npc_id in LEAVE_AFTER_SEED_TALK and GameState.has_flag(SEED_TALK_DONE)


static func talk_to(npc: Node) -> void:
	var npc_id: String = npc.npc_id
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
	if LINES.has(key):
		DialogueBox.show_lines(LINES[key])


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
	
	# If we're upstairs, walk Dahlia to the stairs, then she'll appear downstairs later.
	if scene_name == "HouseUpstairs":
		GameState.set_flag("dahlia_going_downstairs")
		var stairs_pos := Vector2(392, 488)
		var walk_duration := 1.5
		var tween := tree.create_tween()
		tween.tween_property(wife, "global_position", stairs_pos, walk_duration)
		await tween.finished
		wife.queue_free()
		return
	
	# If we're downstairs (House scene), walk everyone to the front door.
	var front_door_pos := Vector2(476, 624)
	var walk_duration := 2.0
	
	# Find son and daughter.
	var son: Node2D = null
	var daughter: Node2D = null
	for n in tree.get_nodes_in_group("npc"):
		if n.npc_id == "son":
			son = n
		elif n.npc_id == "daughter":
			daughter = n
	
	# Walk them all to the front door.
	var tween := tree.create_tween()
	tween.tween_property(wife, "global_position", front_door_pos, walk_duration)
	
	if son:
		var son_tween := tree.create_tween()
		son_tween.tween_property(son, "global_position", front_door_pos + Vector2(-30, 0), walk_duration)
	if daughter:
		var daughter_tween := tree.create_tween()
		daughter_tween.tween_property(daughter, "global_position", front_door_pos + Vector2(30, 0), walk_duration)
	
	await tween.finished
	
	# Remove them all.
	wife.queue_free()
	if son:
		son.queue_free()
	if daughter:
		daughter.queue_free()
	GameState.set_flag("family_left_house")

