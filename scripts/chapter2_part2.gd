extends Node2D
## Remi Town criminal arc. Story stages are flags so returning from battles resumes cleanly.

const INTERACTABLE := preload("res://scripts/chapter1_story_interactable.gd")
const KELLY := preload("res://assets/battle/characters/kelly.tres")
const CRYSTOWL := preload("res://assets/battle/characters/crystowl.tres")
const BRAMBLE := preload("res://assets/battle/characters/bramble.tres")
const TORCHY := preload("res://assets/battle/characters/torchy.tres")
const OOZUI := preload("res://assets/battle/characters/oozui.tres")
const LAMINAR := preload("res://assets/battle/characters/laminar.tres")
const HENCHMAN := preload("res://assets/battle/enemies/criminal_henchman.tres")
const LEADER := preload("res://assets/battle/enemies/criminal_leader.tres")

var _player: CharacterBody2D
var _actors: Dictionary = {}
var _busy := false
var _objective: Label
var _poisoned_criminal: AnimatedSprite2D
var _base_entry_armed := false
var _time := 0.0
@onready var _hideout_doorway: Area2D = $"../Chapter1Town/House9/Doorway"
@onready var _hideout_fire: CPUParticles2D = $"../Chapter1Town/House9/Fire"

func _ready() -> void:
	_configure_hideout_fire()
	if not Chapter2Intro.is_active() or not GameState.has_flag(Chapter2Intro.TORCHY_CALLED):
		return
	_objective = Chapter2Intro.add_objective_label(self)
	_spawn_actor("slime", preload("res://assets/sprites/battle/oozui.png"), Vector2(1680, 740), 0.45)
	_spawn_actor("torchy", preload("res://assets/sprites/battle/torchy.png"), Vector2(2040, 1220), 0.45)
	_spawn_actor("lizard", preload("res://assets/sprites/battle/laminar.png"), Vector2(1940, 1210), 0.45)
	_spawn_actor("lizard", preload("res://assets/sprites/battle/laminar.png"), Vector2(1940, 1210), 0.45)
	_poisoned_criminal = AnimatedSprite2D.new()
	_poisoned_criminal.name = "PoisonedCriminal"
	_poisoned_criminal.position = Vector2(1635, 740)
	_poisoned_criminal.scale = Vector2.ONE * 0.5
	_poisoned_criminal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_poisoned_criminal.flip_h = true
	_poisoned_criminal.sprite_frames = preload("res://assets/sprites/bar_human_green_frames.tres")
	_poisoned_criminal.play(&"idle_right")
	add_child(_poisoned_criminal)
	_hideout_doorway.set_script(INTERACTABLE)
	_hideout_doorway.kind = "base"
	_hideout_doorway.add_to_group("interactable")
	_hideout_doorway.interacted.connect(_on_interact)
	_hideout_doorway.body_entered.connect(_on_base_body_entered)
	for kind: String in _actors:
		_actors[kind].interacted.connect(_on_interact)
	await get_tree().process_frame
	_player = get_tree().get_first_node_in_group("player")
	_refresh()
	await get_tree().physics_frame
	_base_entry_armed = is_instance_valid(_player) and not _hideout_doorway.overlaps_body(_player)

func _process(_delta: float) -> void:
	if _busy and is_instance_valid(_player): _player.can_move = false
	_time += _delta
	if _objective:
		_objective.text = Chapter2Intro.objective()
		_objective.visible = not _busy and not DialogueBox.is_open()
	if is_instance_valid(_poisoned_criminal) and _poisoned_criminal.visible:
		DepthSort.apply(_poisoned_criminal, 30)
	for actor: Node2D in _actors.values():
		if actor.visible:
			DepthSort.apply(actor, 30)
	if _actors.has("lizard") and _actors.lizard.visible:
		var indicator: Label = _actors.lizard.get_node("TalkIndicator")
		indicator.position = Vector2(-indicator.size.x / 2.0, -105.0 + sin(_time * 3.0) * 8.0)
	if not _base_entry_armed and is_instance_valid(_player) and not _hideout_doorway.overlaps_body(_player):
		_base_entry_armed = true

func _configure_hideout_fire() -> void:
	_hideout_fire.texture = preload("res://assets/sprites/battle/elements/fire.png")
	_hideout_fire.amount = 42
	_hideout_fire.lifetime = 0.8
	_hideout_fire.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_hideout_fire.emission_rect_extents = Vector2(55, 8)
	_hideout_fire.direction = Vector2(0, -1)
	_hideout_fire.spread = 28.0
	_hideout_fire.initial_velocity_min = 28.0
	_hideout_fire.initial_velocity_max = 70.0
	_hideout_fire.gravity = Vector2(0, -35)
	_hideout_fire.scale_amount_min = 0.2
	_hideout_fire.scale_amount_max = 0.45
	_hideout_fire.color = Color(1.0, 0.8, 0.55, 0.95)
	_hideout_fire.emitting = false

func _spawn_actor(kind: String, texture: Texture2D, spot: Vector2, scale_value: float) -> void:
	var actor := Node2D.new()
	actor.set_script(INTERACTABLE)
	actor.kind = kind
	actor.name = kind.capitalize()
	actor.position = spot
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2.ONE * scale_value
	actor.add_child(sprite)
	if kind == "lizard":
		var indicator := Label.new()
		indicator.name = "TalkIndicator"
		indicator.text = "v"
		indicator.add_theme_font_override("font", preload("res://assets/fonts/ShinyPeaberry.fnt"))
		indicator.add_theme_font_size_override("font_size", 24)
		indicator.add_theme_color_override("font_color", Color("fff0b5"))
		indicator.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
		actor.add_child(indicator)
	add_child(actor)
	_actors[kind] = actor


func _on_base_body_entered(body: Node2D) -> void:
	if _base_entry_armed and body.is_in_group("player"):
		_base_entry_armed = false
		_on_interact("base")

func _refresh() -> void:
	_actors.slime.visible = not GameState.has_flag(Chapter2Intro.P2_SLIME_MET) and not GameState.has_flag(Chapter2Intro.P2_BOSS_WON)
	_actors.torchy.visible = GameState.has_flag(Chapter2Intro.P2_SLIME_MET) and not GameState.has_flag(Chapter2Intro.P2_TORCHY_MET)
	# The house stays visible throughout the game. The fire appears after Kelly meets Oozui;
	# the doorway opens after Torchy's encounter and closes after the leader is defeated.
	_hideout_fire.emitting = GameState.has_flag(Chapter2Intro.P2_SLIME_MET)
	_hideout_fire.visible = _hideout_fire.emitting
	var laminar_objective_active := GameState.has_flag(Chapter2Intro.P2_TORCHY_MET) and not GameState.has_flag(Chapter2Intro.P2_LIZARD_MET) and not GameState.has_flag(Chapter2Intro.P2_BOSS_WON)
	_actors.lizard.visible = laminar_objective_active
	var hideout_open := GameState.has_flag(Chapter2Intro.P2_LIZARD_MET) and not GameState.has_flag(Chapter2Intro.P2_BOSS_WON)
	_hideout_doorway.monitoring = hideout_open
	_hideout_doorway.enabled = hideout_open
	_poisoned_criminal.visible = not GameState.has_flag(Chapter2Intro.P2_SLIME_MET) and not GameState.has_flag(Chapter2Intro.P2_BOSS_WON)

func _on_interact(kind: String) -> void:
	if _busy: return
	_busy = true
	match kind:
		"slime": await _slime_encounter()
		"torchy": await _torchy_encounter()
		"lizard": await _lizard_encounter()
		"base":
			if GameState.has_flag(Chapter2Intro.P2_LIZARD_MET):
				await _boss_encounter()
	_busy = false
	if is_instance_valid(_player): _player.can_move = true
	_refresh()

func _slime_encounter() -> void:
	await DialogueBox.show_lines([["Kelly", "What happened to you?"], ["Criminal", "That slime... poisoned me!"], ["Oozui", "They forced me to brew poison for their gang. I finally fought back."]])
	var party: Array[FighterStats] = [KELLY, CRYSTOWL, BRAMBLE, OOZUI]
	GameState.start_battle([HENCHMAN], false, party, Chapter2Intro.P2_SLIME_MET)

func _torchy_encounter() -> void:
	await DialogueBox.show_lines(Chapter2Intro.LINES.ch2_p2_torchy)
	var party: Array[FighterStats] = [KELLY, CRYSTOWL, BRAMBLE, TORCHY]
	GameState.start_battle([HENCHMAN, HENCHMAN], false, party, Chapter2Intro.P2_TORCHY_MET)

func _lizard_encounter() -> void:
	await DialogueBox.show_lines(Chapter2Intro.LINES.ch2_p2_lizard)
	var party: Array[FighterStats] = [KELLY, TORCHY, OOZUI, LAMINAR]
	GameState.start_battle([HENCHMAN, HENCHMAN], false, party, Chapter2Intro.P2_LIZARD_MET)

func _boss_encounter() -> void:
	await DialogueBox.show_lines(Chapter2Intro.LINES.ch2_p2_finale)
	var party: Array[FighterStats] = [KELLY, TORCHY, OOZUI, LAMINAR]
	GameState.start_battle([LEADER], false, party, Chapter2Intro.P2_BOSS_WON)
