extends Node2D
## Current story goals only. Each marker disappears on arrival, not after a global timer.

var _scene: Node
var _markers: Dictionary = {}
var _reached: Dictionary = {}
var _marker_targets: Dictionary = {}
var _font: FontFile
var _time := 0.0

func _ready() -> void:
	_font = FontFile.new()
	_font.load_bitmap_font("res://assets/fonts/ShinyPeaberry.fnt")
	z_index = 4090

func _process(delta: float) -> void:
	_time += delta
	var scene := get_tree().current_scene
	if scene != _scene:
		for marker in _markers.values():
			marker.queue_free()
		_markers.clear()
		_reached.clear()
		_marker_targets.clear()
		_scene = scene
	var player := get_tree().get_first_node_in_group("player") as Node2D
	if not is_instance_valid(scene) or not is_instance_valid(player) or not scene.is_ancestor_of(player):
		hide()
		return
	visible = not DialogueBox.is_open()
	var goals := _goals(scene)
	for key in _markers.keys():
		if not goals.has(key):
			_markers[key].queue_free()
			_markers.erase(key)
			_marker_targets.erase(key)
			_reached.erase(key)
	for key in goals:
		var target: Vector2 = goals[key]
		if _marker_targets.has(key) and _marker_targets[key].distance_to(target) > 1.0:
			_reached.erase(key)
		_marker_targets[key] = target
		if player.global_position.distance_to(target) < 65:
			_reached[key] = true
		if not _markers.has(key):
			var label := Label.new()
			label.add_theme_font_override("font", _font)
			label.add_theme_font_size_override("font_size", 24)
			label.add_theme_color_override("font_color", Color("fff0b5"))
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			add_child(label)
			_markers[key] = label
		var marker: Label = _markers[key]
		marker.text = ">" if key == "east" else "v"
		marker.visible = not _reached.has(key)
		marker.position = target + Vector2(-marker.size.x / 2, -105 + sin(_time * 3) * 8)

func _goals(scene: Node) -> Dictionary:
	if Chapter2Intro.is_active():
		return Chapter2Intro.goals(scene)
	var goals := {}
	var town := scene.get_node_or_null("Chapter1Town")
	if town:
		if town._busy:
			return goals
		if GameState.has_flag("sewer_party_ready"):
			goals.sewer = scene.get_node("World/Manhole").global_position
		elif GameState.has_flag("school_note_read"):
			if not GameState.has_flag("recruited_torchy"):
				goals.torchy = town._torchy.global_position
			if not GameState.has_flag("recruited_elementa"):
				goals.elementa = town._elementa.global_position
		elif GameState.has_flag("school_arrived"):
			goals.note = town._note.global_position
		elif GameState.has_flag("bar_invited") and not GameState.has_flag("bar_fight_won"):
			goals.bar = scene.get_node("World/Doorways/BarDoor").global_position
		elif GameState.has_flag("planting_started") and not GameState.has_flag("planting_done"):
			for plot in scene.get_node("World/GardenPlots").get_children():
				if Chapter1Intro.planted_in(plot.plot_index).is_empty():
					goals[str(plot.name)] = plot.global_position
		elif GameState.has_flag("market_fight_won"):
			goals.home = scene.get_node("World/Doorways/HouseDoor").global_position
		elif GameState.has_flag("seed_talk_done"):
			goals.seeds = scene.get_node("World/SeedStall/SlimeVendor").global_position
	else:
		for npc in get_tree().get_nodes_in_group("npc"):
			if not scene.is_ancestor_of(npc):
				continue
			if npc.npc_id == "wife_home" and GameState.has_flag("chapter1_complete") and not GameState.has_flag("chapter2_started"):
				goals.dahlia_chapter2 = npc.global_position
			elif npc.npc_id == "wife_home" and not GameState.has_flag("bar_invited"):
				goals.wife = npc.global_position
			elif npc.npc_id in Chapter1Intro.REQUIRED and not GameState.has_flag("seed_talk_done"):
				if not GameState.has_flag("talked_" + npc.npc_id) or (npc.npc_id == "wife" and Chapter1Intro.is_ready_for_seed_talk()):
					goals["wife_seed_talk" if npc.npc_id == "wife" and Chapter1Intro.is_ready_for_seed_talk() else npc.npc_id] = npc.global_position
	return goals
