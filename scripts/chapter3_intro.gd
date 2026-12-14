class_name Chapter3Intro
## Chapter 3 opening:
## 1. The morning after the kids faded (begin()), the sky is pink (Chapter3Sky). Kelly talks to
##    Dahlia in the kitchen, and she comes with him to the town hall.
## 2. At the town hall, the other parents whose children faded are gathered (Chapter3TownHall).
##    Once Kelly has heard each of them, the meeting happens: the squad will investigate.
##    Dahlia stays at the town hall.
## 3. Kelly heads to the fork in the road north of the outskirts (Crossroads.tscn). Its five roads
##    each lead to one area (AREAS), in any order; each area's boss holds one treasure. A sign-post
##    at the fork swaps party members, and teleport points link the fork with each area's last
##    scene before the boss (AreaTeleport).
## Chapter 2's flags stay set, so Chapter2Intro.is_active() is still true; while Chapter 3 is
## active, Chapter2Intro hands character behaviour, the objective and the markers to this file.

const STARTED := "chapter3_started"
const DAHLIA_MORNING_DONE := "ch3_dahlia_morning_done"
## Set when Kelly (and Dahlia) first arrive at the town hall.
const ARRIVED_HALL := "ch3_arrived_town_hall"
const MEETING_DONE := "ch3_meeting_done"
const LEFT_TOWN := "ch3_left_town"
## Set once Kelly has seen what's left of Remi Town after all five bosses (Chapter3Ruins).
const SAW_RUINS := "ch3_saw_ruined_town"
## Set once Dahlia, grieving at home, has faded away too (Chapter3Grief).
const DAHLIA_FADED := "ch3_dahlia_faded"
## Set on going into the null realm: stepping out of the house after Dahlia fades (NullRealmWarning).
const ENTERED_NULL_REALM := "ch3_entered_null_realm"
const NULL_REALM := "res://scenes/NullRealm1.tscn"
## The other parents at the town hall. Each has an Npc with this npc_id in TownHall.tscn.
const PARENTS := ["parent_1", "parent_2", "parent_3", "parent_4"]
const CROSSROADS := "res://scenes/Crossroads.tscn"

## The five areas off the fork. entry/entry_spawn: the area's first scene and where Kelly arrives
## from the fork. warp_scene: the scene before the boss, with the teleport point back to the fork.
## treasure: set when its boss is beaten.
const AREAS := {
	"jungle": {name = "Jungle", entry = "res://scenes/Jungle1.tscn", entry_spawn = "FromEast", warp_scene = "res://scenes/Jungle6.tscn", treasure = "ch3_jungle_treasure"},
	"desert": {name = "Desert", entry = "res://scenes/Desert1.tscn", entry_spawn = "FromPrev", warp_scene = "res://scenes/Desert6.tscn", treasure = "ch3_desert_treasure"},
	"canyon": {name = "Canyon", entry = "res://scenes/Canyon1.tscn", entry_spawn = "FromPrev", warp_scene = "res://scenes/Canyon6.tscn", treasure = "ch3_canyon_treasure"},
	"swamp": {name = "Swamp", entry = "res://scenes/Swamp1.tscn", entry_spawn = "FromEast", warp_scene = "res://scenes/Swamp6.tscn", treasure = "ch3_swamp_treasure"},
	"mountain": {name = "Snowy Mountain", entry = "res://scenes/Mountain1.tscn", entry_spawn = "FromFork", warp_scene = "res://scenes/Mountain6.tscn", treasure = "ch3_mountain_treasure"},
}

## Who can join Kelly at the fork's sign-post (Kelly is always in the party; at most 4 fight).
const KELLY := preload("res://assets/battle/characters/kelly.tres")
const COMPANIONS: Array[FighterStats] = [
	preload("res://assets/battle/characters/elementa.tres"),
	preload("res://assets/battle/characters/torchy.tres"),
	preload("res://assets/battle/characters/crystowl.tres"),
	preload("res://assets/battle/characters/bramble.tres"),
	preload("res://assets/battle/characters/laminar.tres"),
	preload("res://assets/battle/characters/oozui.tres"),
]

## All of Chapter 3's dialogue so far. Each line is [speaker, text].
## TODO: these are first drafts written from the story outline; edit freely.
const LINES := {
	# Morning at home.
	"ch3_dahlia_morning": [
		["Dahlia", "Kelly... have you looked outside? The sky is pink."],
		["Kelly", "I saw. And the kids' rooms are still empty."],
		["Dahlia", "They faded away right in front of us. I keep hoping I'll wake up."],
		["Dahlia", "The town is holding a meeting at the town hall. Other families lost their children too."],
		["Kelly", "Then that's where we start. Let's go together."],
	],
	"ch3_talk_to_dahlia_first": [
		["Kelly", "I should talk to Dahlia before leaving the house."],
	],
	"ch3_bar_closed": [
		["Kelly", "I don't have time to stop at the bar."],
	],
	"ch3_elementa": [
		["Elementa", "Elementa stares up at the pink sky and lets out a low, uneasy growl."],
	],
	"ch3_slime_vendor": [
		["Slime Vendor", "Did you hear? Kids all over town just vanished. Everyone is going to the town hall."],
	],
	"ch3_townsfolk": [
		["Kelly", "I should get to the town hall."],
	],
	# The town hall.
	"ch3_dahlia_hall_before": [
		["Dahlia", "Let's hear what the other parents saw."],
	],
	"ch3_parent_1": [
		["Parent", "My son was sitting at the dinner table. He started to glow, and then he was just... gone."],
	],
	"ch3_parent_2": [
		["Parent", "Both of my daughters faded at the same moment. Right when the sky started changing color."],
	],
	"ch3_parent_3": [
		["Parent", "It wasn't only our kids. My neighbor faded too, and so did half the night shift at the mill."],
	],
	"ch3_parent_4": [
		["Parent", "When it happened, I saw strange lights on the horizon. Out past the outskirts, in every direction."],
	],
	"ch3_parent_again": [
		["Parent", "Please, if there's anything you can do..."],
	],
	# Once Kelly has heard every parent.
	"ch3_meeting": [
		["Kelly", "Everyone, listen. We all lost someone, and the sky turned pink the moment it happened. That's no coincidence."],
		["Parent", "Then what is doing this to us?"],
		["Kelly", "Someone saw strange lights out past the outskirts, in every direction."],
		["Parent", "North of the outskirts there's an old fork in the road. Five roads, each leading somewhere different."],
		["Dahlia", "Then that's where the answers are."],
		["Kelly", "My squad and I will go. We'll search every road until we find out what's behind this."],
		["Dahlia", "I'll stay here and keep everyone together. Be careful, Kelly."],
		["Kelly", "I'll bring them back. I promise."],
	],
	"ch3_dahlia_hall_after": [
		["Dahlia", "I'll keep everyone together here. Go, Kelly. The fork is north of the outskirts."],
	],
	# The road north of the outskirts.
	"ch3_fork_before_meeting": [
		["Kelly", "I should get to the town hall meeting first."],
	],
	"ch3_fork_not_yet": [
		["Kelly", "There's nothing up that way for me right now."],
	],
	# Boss introductions before the battle transition.
	"ch3_canyon_boss": [
		["Kelly", "Like a moth to a flame... except it is the flame?"],
	],
	"ch3_jungle_boss": [
		["Kelly", "This battle is gonna be electrifying!!"],
	],
	"ch3_desert_boss": [
		["Kelly", "Wow, that is mesmerizing."],
		["Kelly", "A shame we have to kill it."],
	],
	"ch3_swamp_boss": [
		["Kelly", "Goodness, that's a buff fish."],
		["Kelly", "Looks like he skipped leg day though."],
	],
	"ch3_mountain_boss": [
		["Kelly", "Yikes."],
		["Kelly", "I can tell that thing is cold-hearted and empty."],
	],
	"ch3_nightmare_dragon": [
		["Kelly", "Not even a giant dragon is going to get in the way of saving my family."],
		["Dragon", "ROAAAAAAAAAAAR"],
	],
	"ch3_cortexa_boss": [
		["Kelly", "You took my family from me."],
		["Kelly", "I don't care how powerful and terrifying you are."],
		["Kelly", "I must and will defeat you... but why do you feel so familiar?"],
	],
	# Back in Remi Town with all five treasures.
	"ch3_ruined_town": [
		["Kelly", "...Where is everyone?"],
		["Kelly", "The houses, the market, the town hall... they're gone. All of it."],
		["Kelly", "And these cracks in the ground... they're glowing, just like the kids did."],
		["Kelly", "Dahlia... I have to get home!"],
	],
	# At home: Dahlia, grieving, and then fading too.
	"ch3_dahlia_grief": [
		["Dahlia", "Kelly... you came back."],
		["Dahlia", "Everyone is gone. The neighbors, the other parents... I watched them fade, one after another."],
		["Kelly", "I found all five treasures. Whatever is doing this, I'm going to stop it."],
		["Dahlia", "I keep hearing Michael and Michelle calling for help."],
	],
	"ch3_dahlia_fading": [
		["Dahlia", "Kelly... it's happening to me too."],
		["Kelly", "No. No, Dahlia, stay with me!"],
		["Dahlia", "Find them, Kelly. Bring our family back."],
	],
	"ch3_dahlia_gone": [
		["Kelly", "...Dahlia."],
	],
}


static func is_active() -> bool:
	return GameState.has_flag(STARTED)


## Starts Chapter 3 the morning after the kids faded, with Kelly in the kitchen to speak with
## Dahlia. Chapter 2 Part 2's ending in the living room (Chapter2Ending) calls this.
static func begin(tree: SceneTree) -> void:
	GameState.set_flag(STARTED)
	SceneDoor._pending_spawn = "FromLivingRoom"
	SceneDoor._pending_facing = "down"
	tree.change_scene_to_file("res://scenes/Kitchen.tscn")


## True while Dahlia walks with Kelly: from the morning talk until they reach the town hall.
static func dahlia_follows() -> bool:
	return is_active() and GameState.has_flag(DAHLIA_MORNING_DONE) and not GameState.has_flag(ARRIVED_HALL)


static func heard_count() -> int:
	return PARENTS.filter(func(id: String) -> bool: return GameState.has_flag("ch3_heard_" + id)).size()


## True once Dahlia has faded and Kelly hasn't gone in yet: stepping out of the house takes him
## into the null realm.
static func null_realm_next() -> bool:
	return is_active() and GameState.has_flag(DAHLIA_FADED) and not GameState.has_flag(ENTERED_NULL_REALM)


## Remember the first departure even when Kelly returns to town. Also handle saves
## and debug starts already at the fork or in one of the five areas.
static func note_departure(scene: Node) -> void:
	if not is_active() or not GameState.has_flag(MEETING_DONE) or GameState.has_flag(LEFT_TOWN):
		return
	if scene.scene_file_path == CROSSROADS or scene.has_node("Encounters") or treasure_count() > 0:
		GameState.set_flag(LEFT_TOWN)
		return
	for area in AREAS:
		if GameState.has_flag(warp_flag(area)):
			GameState.set_flag(LEFT_TOWN)
			return


static func squad_follows() -> bool:
	return is_active() and (GameState.has_flag(LEFT_TOWN) or GameState.has_flag(ENTERED_NULL_REALM))


## True once all five treasures are found: Remi Town is in ruins (Chapter3Ruins).
static func town_ruined() -> bool:
	return is_active() and treasure_count() >= AREAS.size()


static func treasure_count() -> int:
	return AREAS.values().filter(func(area: Dictionary) -> bool: return GameState.has_flag(area.treasure)).size()


## The flag set once Kelly has reached an area's teleport point (so the fork can send him back).
static func warp_flag(area_id: String) -> String:
	return "ch3_warp_" + area_id


## Which characters aren't around in Chapter 3. The kids faded; Dahlia leaves the kitchen with
## Kelly and waits at the town hall; the townsfolk who asked about the thefts are at the meeting.
static func has_left(npc_id: String) -> bool:
	if npc_id in ["wife", "son", "daughter"] or npc_id.begins_with("neighbour_"):
		return true
	if npc_id == "wife_home":
		return GameState.has_flag(DAHLIA_MORNING_DONE)
	if npc_id == "dahlia_town_hall":
		return not GameState.has_flag(DAHLIA_MORNING_DONE)
	return false


static func talk_to(npc: Node) -> void:
	var npc_id: String = npc.npc_id
	if npc_id in PARENTS:
		var heard := GameState.has_flag("ch3_heard_" + npc_id)
		GameState.set_flag("ch3_heard_" + npc_id)
		await DialogueBox.show_lines(LINES["ch3_parent_again" if heard else "ch3_" + npc_id])
		if heard_count() == PARENTS.size() and not GameState.has_flag(MEETING_DONE):
			await DialogueBox.show_lines(LINES.ch3_meeting)
			GameState.set_flag(MEETING_DONE)
		return
	match npc_id:
		"wife_home":
			await DialogueBox.show_lines(LINES.ch3_dahlia_morning)
			GameState.set_flag(DAHLIA_MORNING_DONE)
			npc.queue_free()  # She walks with Kelly from here (PartyFollowers).
		"dahlia_town_hall":
			await DialogueBox.show_lines(LINES["ch3_dahlia_hall_after" if GameState.has_flag(MEETING_DONE) else "ch3_dahlia_hall_before"])
		"elementa":
			await DialogueBox.show_lines(LINES.ch3_elementa)
		"slime_vendor":
			await DialogueBox.show_lines(LINES.ch3_slime_vendor)
		_:
			await DialogueBox.show_lines(LINES.ch3_townsfolk)


## The on-screen objective for the current step.
static func objective() -> String:
	if GameState.has_flag(CortexaBoss.BOSS_WON):
		return "Cortexa is beaten."
	if GameState.has_flag(NightmareDragon.BOSS_WON):
		return "Go deeper into the null realm and find the cause of all this."
	if GameState.has_flag(ENTERED_NULL_REALM):
		return "Go deeper into the null realm."
	if GameState.has_flag(DAHLIA_FADED):
		return "Step outside."
	if GameState.has_flag(SAW_RUINS):
		return "Go home to Dahlia."
	if town_ruined():
		return "All five treasures found. Return to Remi Town."
	if GameState.has_flag(MEETING_DONE):
		return "Explore the five roads at the fork north of the outskirts. (Treasures: %d/%d)" % [treasure_count(), AREAS.size()]
	if GameState.has_flag(ARRIVED_HALL):
		return "Talk to the other parents at the town hall. (%d/%d)" % [heard_count(), PARENTS.size()]
	if GameState.has_flag(DAHLIA_MORNING_DONE):
		return "Go to the town hall with Dahlia."
	return "Talk to Dahlia."


## Where StoryGuidance draws its markers for the current step.
static func goals(scene: Node) -> Dictionary:
	var result := {}
	# In the null realm: the rift onward, or the Nightmare Dragon blocking the way.
	if GameState.has_flag(ENTERED_NULL_REALM):
		var dragon := scene.get_node_or_null("NightmareDragon") as Node2D
		var cortexa := scene.get_node_or_null("Cortexa") as Node2D
		if dragon and dragon.visible:
			result.dragon = dragon.global_position
		elif cortexa and cortexa.visible:
			result.cortexa = cortexa.global_position
		else:
			var rift := scene.get_node_or_null("Rifts/Forward") as Node2D
			if rift:
				result.deeper = rift.global_position
		return result
	# After Dahlia fades: out of the house (into the null realm).
	if GameState.has_flag(DAHLIA_FADED) and not GameState.has_flag(ENTERED_NULL_REALM):
		var way_out := {"res://scenes/House.tscn": "Doorways/LivingRoomBackDoor", "res://scenes/Kitchen.tscn": "Doorways/ToEntrance", "res://scenes/Entrance.tscn": "Doorways/FrontDoor"}
		var door := scene.get_node_or_null(way_out.get(scene.scene_file_path, "")) as Node2D
		if door:
			result.outside = door.global_position
		return result
	# After the town falls: home to Dahlia, through the front door and kitchen to the living room.
	if GameState.has_flag(SAW_RUINS) and not GameState.has_flag(DAHLIA_FADED):
		var way_home := {"res://scenes/Overworld.tscn": "World/Doorways/HouseDoor", "res://scenes/Entrance.tscn": "Doorways/ToKitchen", "res://scenes/Kitchen.tscn": "Doorways/ToLivingRoom", "res://scenes/House.tscn": "Chapter3Grief/Dahlia"}
		var target := scene.get_node_or_null(way_home.get(scene.scene_file_path, "")) as Node2D
		if target:
			result.home = target.global_position
		return result
	match scene.scene_file_path:
		"res://scenes/Kitchen.tscn":
			if not GameState.has_flag(DAHLIA_MORNING_DONE):
				for npc in scene.get_tree().get_nodes_in_group("npc"):
					if npc.npc_id == "wife_home" and scene.is_ancestor_of(npc):
						result.dahlia = npc.global_position
		"res://scenes/Overworld.tscn":
			if town_ruined():
				pass
			elif GameState.has_flag(MEETING_DONE):
				var east := scene.get_node_or_null("Chapter2Town/ToOutskirts") as Node2D
				if east:
					result.east = east.global_position
			elif GameState.has_flag(DAHLIA_MORNING_DONE):
				var hall := scene.get_node_or_null("World/Doorways/TownHallDoor") as Node2D
				if hall:
					result.town_hall = hall.global_position
		"res://scenes/TownHall.tscn":
			if not GameState.has_flag(MEETING_DONE):
				for npc in scene.get_tree().get_nodes_in_group("npc"):
					if npc.npc_id in PARENTS and not GameState.has_flag("ch3_heard_" + npc.npc_id) and scene.is_ancestor_of(npc):
						result[npc.npc_id] = npc.global_position
		"res://scenes/Crossroads.tscn":
			if town_ruined() and not GameState.has_flag(SAW_RUINS):
				var south := scene.get_node_or_null("Doorways/ToOutskirts") as Node2D
				if south:
					result.town = south.global_position + Vector2(0, -60)
		"res://scenes/Outskirts.tscn":
			if town_ruined() and not GameState.has_flag(SAW_RUINS):
				var west := scene.get_node_or_null("Doorways/ToTown") as Node2D
				if west:
					result.town = west.global_position + Vector2(60, 0)
			elif GameState.has_flag(MEETING_DONE):
				var north := scene.get_node_or_null("Doorways/ToCrossroads") as Node2D
				if north:
					result.fork = north.global_position + Vector2(0, 60)
	return result
