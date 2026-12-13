extends Node2D
## Remi Town criminal arc. Story stages are flags so returning from battles resumes cleanly.

const INTERACTABLE := preload("res://scripts/chapter1_story_interactable.gd")
const KELLY := preload("res://assets/battle/characters/kelly.tres")
const CRYSTOWL := preload("res://assets/battle/characters/crystowl.tres")
const BRAMBLE := preload("res://assets/battle/characters/bramble.tres")
const TORCHY := preload("res://assets/battle/characters/torchy.tres")
const OOZUI := preload("res://assets/battle/characters/oozui.tres")
const LAMINAR := preload("res://assets/battle/characters/laminar.tres")
const THUG := preload("res://assets/battle/enemies/bar_thug.tres")
const LEADER := preload("res://assets/battle/enemies/criminal_leader.tres")

var _player: CharacterBody2D
var _actors: Dictionary = {}
var _busy := false
var _objective: Label

func _ready() -> void:
	if not Chapter2Intro.is_active() or not GameState.has_flag(Chapter2Intro.TORCHY_CALLED):
		return
	_objective = Chapter2Intro.add_objective_label(self)
	_spawn_actor("slime", preload("res://assets/sprites/battle/oozui.png"), Vector2(1680, 740), 0.45)
	_spawn_actor("torchy", preload("res://assets/sprites/battle/torchy.png"), Vector2(1730, 830), 0.45)
	_spawn_actor("lizard", preload("res://assets/sprites/battle/laminar.png"), Vector2(1820, 760), 0.45)
	_spawn_actor("base", preload("res://assets/images/town/House_Hay_4_Brown.png"), Vector2(1950, 720), 0.85)
	_spawn_actor("home", preload("res://assets/sprites/_dbg_kid_boy.png"), Vector2(640, 700), 1.4)
	_spawn_actor("home_girl", preload("res://assets/sprites/_dbg_kid_girl.png"), Vector2(700, 700), 1.4)
	for kind: String in _actors:
		_actors[kind].interacted.connect(_on_interact)
	await get_tree().process_frame
	_player = get_tree().get_first_node_in_group("player")
	_refresh()
	if GameState.has_flag(Chapter2Intro.P2_BOSS_WON) and not GameState.has_flag(Chapter2Intro.P2_ENDING_DONE):
		_play_ending()

func _process(_delta: float) -> void:
	if _busy and is_instance_valid(_player): _player.can_move = false
	if _objective:
		_objective.text = Chapter2Intro.objective()
		_objective.visible = not _busy and not DialogueBox.is_open()

func _spawn_actor(kind: String, texture: Texture2D, spot: Vector2, scale_value: float) -> void:
	var actor := Node2D.new()
	actor.set_script(INTERACTABLE)
	actor.kind = kind
	actor.position = spot
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2.ONE * scale_value
	actor.add_child(sprite)
	if kind == "base":
		var fire := CPUParticles2D.new()
		fire.position = Vector2(0, -58)
		fire.amount = 42
		fire.lifetime = 0.8
		fire.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		fire.emission_rect_extents = Vector2(55, 8)
		fire.direction = Vector2(0, -1)
		fire.spread = 28.0
		fire.initial_velocity_min = 28.0
		fire.initial_velocity_max = 70.0
		fire.gravity = Vector2(0, -35)
		fire.scale_amount_min = 3.0
		fire.scale_amount_max = 7.0
		fire.color = Color(1.0, 0.28, 0.025, 0.9)
		fire.emitting = true
		actor.add_child(fire)
	add_child(actor)
	_actors[kind] = actor

func _refresh() -> void:
	_actors.slime.visible = not GameState.has_flag(Chapter2Intro.P2_SLIME_MET) and not GameState.has_flag(Chapter2Intro.P2_BOSS_WON)
	_actors.torchy.visible = GameState.has_flag(Chapter2Intro.P2_SLIME_MET) and not GameState.has_flag(Chapter2Intro.P2_TORCHY_MET)
	_actors.lizard.visible = GameState.has_flag(Chapter2Intro.P2_TORCHY_MET) and not GameState.has_flag(Chapter2Intro.P2_LIZARD_MET)
	_actors.base.visible = GameState.has_flag(Chapter2Intro.P2_LIZARD_MET) and not GameState.has_flag(Chapter2Intro.P2_BOSS_WON)
	_actors.home.visible = GameState.has_flag(Chapter2Intro.P2_BOSS_WON) and not GameState.has_flag(Chapter2Intro.P2_ENDING_DONE)
	_actors.home_girl.visible = _actors.home.visible

func _on_interact(kind: String) -> void:
	if _busy: return
	_busy = true
	match kind:
		"slime": await _slime_encounter()
		"torchy": await _torchy_encounter()
		"lizard": await _lizard_encounter()
		"base": await _boss_encounter()
		"home", "home_girl": await _play_ending()
	_busy = false
	if is_instance_valid(_player): _player.can_move = true
	_refresh()

func _slime_encounter() -> void:
	await DialogueBox.show_lines([["Kelly", "What happened to you?"], ["Criminal", "That slime... poisoned me!"], ["Oozui", "They forced me to brew poison for their gang. I finally fought back."]])
	var party: Array[FighterStats] = [KELLY, CRYSTOWL, BRAMBLE, OOZUI]
	GameState.start_battle([THUG], false, party, Chapter2Intro.P2_SLIME_MET)

func _torchy_encounter() -> void:
	await DialogueBox.show_lines(Chapter2Intro.LINES.ch2_p2_torchy)
	var party: Array[FighterStats] = [KELLY, CRYSTOWL, BRAMBLE, TORCHY]
	GameState.start_battle([THUG, THUG], false, party, Chapter2Intro.P2_TORCHY_MET)

func _lizard_encounter() -> void:
	await DialogueBox.show_lines(Chapter2Intro.LINES.ch2_p2_lizard)
	var party: Array[FighterStats] = [KELLY, TORCHY, OOZUI, LAMINAR]
	GameState.start_battle([THUG, THUG], false, party, Chapter2Intro.P2_LIZARD_MET)

func _boss_encounter() -> void:
	await DialogueBox.show_lines(Chapter2Intro.LINES.ch2_p2_finale)
	var party: Array[FighterStats] = [KELLY, TORCHY, OOZUI, LAMINAR]
	GameState.start_battle([LEADER], false, party, Chapter2Intro.P2_BOSS_WON)

func _play_ending() -> void:
	_busy = true
	await DialogueBox.show_lines(Chapter2Intro.LINES.ch2_p2_home)
	# The children flicker, then dissolve into magenta dust as the chapter closes.
	for i in 4:
		for kind in ["home", "home_girl"]:
			var child: CanvasItem = _actors[kind].get_child(0)
			child.visible = (i % 2 == 0)
		await get_tree().create_timer(0.22).timeout
	for kind in ["home", "home_girl"]:
		var dust := CPUParticles2D.new()
		dust.position = _actors[kind].position
		dust.amount = 36
		dust.lifetime = 1.2
		dust.explosiveness = 0.95
		dust.emitting = true
		dust.color = Color(1.0, 0.0, 0.85)
		add_child(dust)
		_actors[kind].hide()
	GameState.set_flag(Chapter2Intro.P2_ENDING_DONE)
	await DialogueBox.show_lines([["Dahlia", "Michael? Michelle?"], ["Kelly", "No..." ]])
