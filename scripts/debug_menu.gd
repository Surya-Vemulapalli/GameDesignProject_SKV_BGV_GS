extends CanvasLayer
## Debug menu (F1, debug builds only): jump straight to a story point. Picking one resets the
## story, sets the flags and party the game would have at that point, and loads that scene at the
## right spawn point. It never touches save files. Registered as the DebugMenu autoload.
##
## To add a story point, add an entry to _story_points(): a label, the scene, its spawn point
## (a Marker2D under the scene's "Spawns" node, or "" for the scene's default start), and the
## flags that should be set.

const FONT := preload("res://assets/fonts/Tiny5.ttf")
const KELLY := preload("res://assets/battle/characters/kelly.tres")
const ELEMENTA := preload("res://assets/battle/characters/elementa.tres")
const TORCHY := preload("res://assets/battle/characters/torchy.tres")

var _panel: PanelContainer
var _list: VBoxContainer
var _first_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 120
	hide()
	if not OS.is_debug_build():
		set_process_input(false)
		return
	_build()


func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == KEY_F1:
		get_viewport().set_input_as_handled()
		if visible:
			close()
		else:
			open()
	elif visible and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func open() -> void:
	show()
	get_tree().paused = true
	_first_button.grab_focus()


func close() -> void:
	hide()
	get_tree().paused = false


## Story points, in order. Flags build on the ones before them.
func _story_points() -> Array:
	var morning := ["talked_wife", "talked_son", "talked_daughter", "talked_elementa", "kelly_inner_thought_done"]
	var errand := morning + ["seed_talk_done", "dahlia_going_downstairs", "family_left_house"]
	var market_done := errand + ["market_fight_started", "market_battle_won", "market_fight_won", "got_free_wheat_seeds"]
	var planted := market_done + ["planting_started", "planting_done", "bar_invited"]
	var bar_done := planted + ["bar_fight_started", "bar_battle_won", "bar_dahlia_scolding_shown", "bar_torchy_intervention_shown", "bar_fight_won"]
	var sewer_ready := bar_done + ["school_arrived", "school_note_read", "recruited_torchy", "recruited_elementa", "sewer_party_ready"]
	var jorgan_done := sewer_ready + ["jorgan_sewer_won", "jorgan_sewer_explained"]
	var boss_done := jorgan_done + ["rat_conglomerate_won"]
	var points := [
		{header = "Chapter 1"},
		{label = "Wake up (new game)", scene = "res://scenes/MasterBedroom.tscn", spawn = "", flags = []},
		{label = "Morning talks done - seed talk with Dahlia", scene = "res://scenes/HouseUpstairs.tscn", spawn = "FromMasterBedroom", flags = morning},
		{label = "Off to the market", scene = "res://scenes/Overworld.tscn", spawn = "FromHouseFront", flags = errand},
		{label = "Back from the market - plant the seeds", scene = "res://scenes/Entrance.tscn", spawn = "FromFrontDoor", flags = market_done},
		{label = "Lunch at the bar - bar fight", scene = "res://scenes/BarTiled.tscn", spawn = "", flags = planted, planted = true},
		{label = "Leaving the bar - school explosion", scene = "res://scenes/Overworld.tscn", spawn = "FromBar", flags = bar_done, planted = true},
		{label = "Sewer party ready - manhole", scene = "res://scenes/Overworld.tscn", spawn = "FromSewer", flags = sewer_ready, planted = true, sewer_party = true},
	]
	for level in range(1, 7):
		var names := {3: " - Jorgan", 6: " - kids and the Rat Conglomerate"}
		points.append({
			label = "Sewer level %d%s" % [level, names.get(level, "")],
			scene = "res://scenes/Sewer.tscn" if level == 1 else "res://scenes/Sewer%d.tscn" % level,
			spawn = "FromAbove",
			flags = jorgan_done if level > 3 else sewer_ready,
			planted = true,
			sewer_party = true,
		})
	points.append({label = "Chapter 1 ending", scene = "res://scenes/Chapter1Ending.tscn", spawn = "", flags = boss_done, planted = true, sewer_party = true})
	points.append({header = "Chapter 2"})
	points.append({header = "Part 1 - Meeting the Squad"})
	var ch2_start := boss_done + ["chapter1_complete", "chapter2_started"]
	var heard := ch2_start + ["ch2_heard_neighbour_north", "ch2_heard_neighbour_middle", "ch2_heard_neighbour_south", "ch2_heard_slime_vendor", "ch2_path_figured"]
	var spotted := heard + ["ch2_camped", "ch2_thieves_spotted", "ch2_crop_stolen"]
	points.append({label = "Next morning (Chapter 2 start)", scene = "res://scenes/House.tscn", spawn = "FromCouch", flags = ch2_start, planted = true})
	points.append({label = "Asked around town - camp out tonight", scene = "res://scenes/Overworld.tscn", spawn = "FromHouseFront", flags = heard, planted = true})
	points.append({label = "Thieves got away - track them down", scene = "res://scenes/Overworld.tscn", spawn = "FromHouseFront", flags = spotted, planted = true})
	points.append({label = "Varkle beaten - find the hideout", scene = "res://scenes/Overworld.tscn", spawn = "FromHouseFront", flags = spotted + ["ch2_varkle_won"], planted = true})
	points.append({label = "Found once - find them by the bar", scene = "res://scenes/Overworld.tscn", spawn = "FromHouseFront", flags = spotted + ["ch2_varkle_won", "ch2_hideout_found_0"], planted = true})
	var found := spotted + ["ch2_varkle_won", "ch2_hideout_found_0", "ch2_hideout_found_1", "ch2_thieves_found"]
	points.append({label = "Thieves ran east - to the outskirts", scene = "res://scenes/Overworld.tscn", spawn = "FromOutskirts", flags = found, planted = true})
	points.append({label = "Outskirts - follow them into the house", scene = "res://scenes/Outskirts.tscn", spawn = "FromTown", flags = found + ["ch2_thieves_in_house"], planted = true})
	points.append({label = "Basement - fight the old man", scene = "res://scenes/FatDudeBasement.tscn", spawn = "FromStairs", flags = found + ["ch2_thieves_in_house"], planted = true})
	points.append({label = "Harold beaten - leave his house", scene = "res://scenes/FatDudeBasement.tscn", spawn = "FromStairs", flags = found + ["ch2_thieves_in_house", "ch2_fat_dude_won", "ch2_crystowl_bramble_joined"], planted = true, squad = true})
	points.append({label = "Torchy called - head to Remi Town", scene = "res://scenes/Outskirts.tscn", spawn = "FromHouse", flags = found + ["ch2_thieves_in_house", "ch2_fat_dude_won", "ch2_crystowl_bramble_joined", "ch2_torchy_called"], planted = true, squad = true})
	points.append({header = "Part 2 - Criminal Group"})
	var ch2_p2_start := found + ["ch2_dahlia_morning_done", "ch2_thieves_in_house", "ch2_fat_dude_won", "ch2_crystowl_bramble_joined", "ch2_torchy_called"]
	points.append({label = "Poisoned criminal - meet Oozui", scene = "res://scenes/Overworld.tscn", spawn = "FromHouseFront", flags = ch2_p2_start, planted = true, squad = true})
	points.append({label = "Torchy at the burning hideout", scene = "res://scenes/Overworld.tscn", spawn = "FromHouseFront", flags = ch2_p2_start + ["ch2_p2_slime_met"], planted = true, squad = true})
	points.append({label = "Brainwashed Laminar - break free", scene = "res://scenes/Overworld.tscn", spawn = "FromHouseFront", flags = ch2_p2_start + ["ch2_p2_slime_met", "ch2_p2_torchy_met"], planted = true, squad = true})
	points.append({label = "Burning base - fight the electric leader", scene = "res://scenes/Overworld.tscn", spawn = "FromHouseFront", flags = ch2_p2_start + ["ch2_p2_slime_met", "ch2_p2_torchy_met", "ch2_p2_lizard_met"], planted = true, squad = true})
	points.append({label = "Leader defeated - kids fade away", scene = "res://scenes/Overworld.tscn", spawn = "FromHouseFront", flags = ch2_p2_start + ["ch2_p2_slime_met", "ch2_p2_torchy_met", "ch2_p2_lizard_met", "ch2_p2_boss_won"], planted = true, squad = true})
	points.append({label = "Chapter 2 ending", scene = "res://scenes/Overworld.tscn", spawn = "FromHouseFront", flags = ch2_p2_start + ["ch2_p2_slime_met", "ch2_p2_torchy_met", "ch2_p2_lizard_met", "ch2_p2_boss_won", "ch2_p2_ending_done"], planted = true, squad = true})
	points.append({header = "Chapter 3"})
	var ch3_start := found + ["ch2_thieves_in_house", "ch2_fat_dude_won", "ch2_crystowl_bramble_joined", "ch2_torchy_called", "ch2_p2_slime_met", "ch2_p2_torchy_met", "ch2_p2_lizard_met", "ch2_p2_boss_won", "ch2_p2_ending_done", "chapter3_started"]
	var at_hall := ch3_start + ["ch3_dahlia_morning_done", "ch3_arrived_town_hall"]
	var ch3_met := at_hall + ["ch3_heard_parent_1", "ch3_heard_parent_2", "ch3_heard_parent_3", "ch3_heard_parent_4", "ch3_meeting_done"]
	points.append({label = "Morning under the pink sky (Chapter 3 start)", scene = "res://scenes/Kitchen.tscn", spawn = "FromLivingRoom", flags = ch3_start, planted = true, squad = true})
	points.append({label = "Town hall - talk to the parents", scene = "res://scenes/TownHall.tscn", spawn = "FromOverworld", flags = at_hall, planted = true, squad = true})
	points.append({label = "Meeting done - the fork", scene = "res://scenes/Crossroads.tscn", spawn = "FromOutskirts", flags = ch3_met, planted = true, squad = true})
	var all_treasures := ch3_met + ["ch3_jungle_treasure", "ch3_desert_treasure", "ch3_canyon_treasure", "ch3_swamp_treasure", "ch3_mountain_treasure"]
	points.append({label = "All five treasures - back to Remi Town", scene = "res://scenes/Outskirts.tscn", spawn = "FromCrossroads", flags = all_treasures, planted = true, squad = true})
	points.append({header = "Chapter 3 - Jungle"})
	for level in range(1, 7):
		points.append({label = "Jungle %d" % level, scene = "res://scenes/Jungle%d.tscn" % level, spawn = "FromEast", flags = ch3_met, squad = true})
	points.append({label = "Jungle boss - Lightning Tapir", scene = "res://scenes/JungleBoss.tscn", spawn = "FromEast", flags = ch3_met, squad = true})
	points.append({header = "Chapter 3 - Desert"})
	for level in range(1, 7):
		points.append({label = "Desert %d" % level, scene = "res://scenes/Desert%d.tscn" % level, spawn = "FromPrev", flags = ch3_met, squad = true})
	points.append({label = "Desert boss - Aquatic Scarab", scene = "res://scenes/DesertBoss.tscn", spawn = "FromPrev", flags = ch3_met, squad = true})
	points.append({header = "Chapter 3 - Canyon"})
	for level in range(1, 7):
		points.append({label = "Canyon %d" % level, scene = "res://scenes/Canyon%d.tscn" % level, spawn = "FromPrev", flags = ch3_met, squad = true})
	points.append({label = "Canyon boss - Fiery Moth", scene = "res://scenes/CanyonBoss.tscn", spawn = "FromPrev", flags = ch3_met, squad = true})
	points.append({header = "Chapter 3 - Snowy Mountain"})
	for level in range(1, 7):
		points.append({label = "Mountain %d" % level, scene = "res://scenes/Mountain%d.tscn" % level, spawn = "FromFork" if level == 1 else "FromPrev", flags = ch3_met, squad = true})
	points.append({label = "Mountain boss - Cryogenic Vulture", scene = "res://scenes/MountainBoss.tscn", spawn = "FromPrev", flags = ch3_met, squad = true})
	points.append({header = "Chapter 3 - Swamp"})
	for level in range(1, 7):
		points.append({label = "Swamp %d" % level, scene = "res://scenes/Swamp%d.tscn" % level, spawn = "FromEast", flags = ch3_met, squad = true})
	points.append({label = "Swamp boss - Radioactive Fish", scene = "res://scenes/SwampBoss.tscn", spawn = "FromEast", flags = ch3_met, squad = true})
	points.append({header = "Chapter 3 - Null realm"})
	var in_realm := all_treasures + ["ch3_saw_ruined_town", "ch3_dahlia_faded", "ch3_entered_null_realm"]
	for level in range(1, 9):
		points.append({label = "Null realm %d" % level, scene = "res://scenes/NullRealm%d.tscn" % level, spawn = "FromHouse" if level == 1 else "FromBack", flags = in_realm + (["ch3_nightmare_dragon_won"] if level > 4 else []), planted = true, squad = true})
		if level == 4:
			points.append({label = "Null realm - Nightmare Dragon", scene = "res://scenes/NullRealmDragon.tscn", spawn = "FromBack", flags = in_realm, planted = true, squad = true})
	points.append({label = "Null realm - Cortexa (final boss)", scene = "res://scenes/NullRealmCortexa.tscn", spawn = "FromBack", flags = in_realm + ["ch3_nightmare_dragon_won"], planted = true, squad = true})
	points.append({label = "After Cortexa - Chapter 3 ending", scene = "res://scenes/NullRealmCortexa.tscn", spawn = "AfterCortexa", flags = in_realm + ["ch3_nightmare_dragon_won", CortexaBoss.BOSS_WON], planted = true, squad = true})
	return points


func _jump(point: Dictionary) -> void:
	close()
	if PauseMenu.visible:
		PauseMenu.close()
	DialogueBox.hide()
	GameState.reset()
	for flag: String in point.flags:
		GameState.set_flag(flag)
	if point.get("planted", false):
		for i in 4:
			GameState.set_value("garden_plot_%d" % i, "carrot" if i == 0 else "wheat")
	if point.get("sewer_party", false):
		GameState.party.assign([KELLY, ELEMENTA, TORCHY])
	if point.get("squad", false):
		GameState.party.assign([KELLY, Chapter2Intro.CRYSTOWL, Chapter2Intro.BRAMBLE])
	SaveManager.active_slot = 0  # Debug progress isn't tied to a save slot.
	SceneDoor._pending_spawn = point.spawn
	SceneDoor._pending_facing = ""
	get_tree().change_scene_to_file(point.scene)


func _build() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	_panel = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.06, 0.1, 0.97)
	style.set_border_width_all(4)
	style.border_color = Color(0.86, 0.84, 0.9)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(16)
	_panel.add_theme_stylebox_override("panel", style)
	_panel.custom_minimum_size = Vector2(560, 560)
	_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	root.add_child(_panel)
	var theme := Theme.new()
	theme.default_font = FONT
	theme.default_font_size = 22
	_panel.theme = theme
	var rows := VBoxContainer.new()
	rows.add_theme_constant_override("separation", 10)
	_panel.add_child(rows)
	var title := Label.new()
	title.text = "DEBUG - Jump to story point"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Color(1, 0.82, 0.45))
	rows.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rows.add_child(scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	for point: Dictionary in _story_points():
		if point.has("header"):
			var header := Label.new()
			header.text = point.header
			header.add_theme_color_override("font_color", Color(0.6, 0.85, 1))
			_list.add_child(header)
			continue
		var button := Button.new()
		button.text = "  " + point.label
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.disabled = point.get("disabled", false)
		if not button.disabled:
			button.pressed.connect(_jump.bind(point))
			if _first_button == null:
				_first_button = button
		_list.add_child(button)
	var hint := Label.new()
	hint.text = "F1 / Esc to close. Doesn't change your saves."
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(0.7, 0.7, 0.75))
	rows.add_child(hint)
