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
var _poisoned_criminal: AnimatedSprite2D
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
	_spawn_actor("home", preload("res://assets/sprites/_dbg_kid_boy.png"), Vector2(640, 700), 1.4)
	_spawn_actor("home_girl", preload("res://assets/sprites/_dbg_kid_girl.png"), Vector2(700, 700), 1.4)
	_poisoned_criminal = AnimatedSprite2D.new()
	_poisoned_criminal.name = "PoisonedCriminal"
	_poisoned_criminal.position = Vector2(1635, 740)
	_poisoned_criminal.scale = Vector2.ONE * 0.5
	_poisoned_criminal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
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
	if GameState.has_flag(Chapter2Intro.P2_BOSS_WON) and not GameState.has_flag(Chapter2Intro.P2_ENDING_DONE):
		_play_ending()

func _process(_delta: float) -> void:
	if _busy and is_instance_valid(_player): _player.can_move = false
	if _objective:
		_objective.text = Chapter2Intro.objective()
		_objective.visible = not _busy and not DialogueBox.is_open()
	if is_instance_valid(_poisoned_criminal) and _poisoned_criminal.visible:
		DepthSort.apply(_poisoned_criminal, 30)
	for actor: Node2D in _actors.values():
		if actor.visible:
			DepthSort.apply(actor, 30)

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
	actor.position = spot
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2.ONE * scale_value
	actor.add_child(sprite)
	add_child(actor)
	_actors[kind] = actor


func _on_base_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_on_interact("base")

func _refresh() -> void:
	_actors.slime.visible = not GameState.has_flag(Chapter2Intro.P2_SLIME_MET) and not GameState.has_flag(Chapter2Intro.P2_BOSS_WON)
	_actors.torchy.visible = GameState.has_flag(Chapter2Intro.P2_SLIME_MET) and not GameState.has_flag(Chapter2Intro.P2_TORCHY_MET)
	_actors.lizard.visible = GameState.has_flag(Chapter2Intro.P2_TORCHY_MET) and not GameState.has_flag(Chapter2Intro.P2_LIZARD_MET)
	# The house stays visible throughout the game. The fire appears after Kelly meets Oozui;
	# the doorway opens after Torchy's encounter and closes after the leader is defeated.
	_hideout_fire.emitting = GameState.has_flag(Chapter2Intro.P2_SLIME_MET)
	_hideout_fire.visible = _hideout_fire.emitting
	_hideout_doorway.monitoring = GameState.has_flag(Chapter2Intro.P2_TORCHY_MET) and not GameState.has_flag(Chapter2Intro.P2_BOSS_WON)
	_actors.home.visible = GameState.has_flag(Chapter2Intro.P2_BOSS_WON) and not GameState.has_flag(Chapter2Intro.P2_ENDING_DONE)
	_actors.home_girl.visible = _actors.home.visible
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
			else:
				await DialogueBox.show_lines([["Kelly", "Laminar is still inside. I need to get him away from the gang first."]])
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
