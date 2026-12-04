extends Node2D
## Post-bar story owner. The bar team sets bar_fight_won before returning to Overworld.

const INTERACTABLE := preload("res://scripts/chapter1_story_interactable.gd")
const SCHOOL := preload("res://assets/images/town/House_Hay_2.png")
const HOUSE := preload("res://assets/images/town/House_Hay_1.png")
const BAR := preload("res://assets/images/town/House_Hay_4_Purple.png")
const NOTE := preload("res://assets/images/town/note.svg")
const BOOM := preload("res://assets/sprites/battle/elements/boom.png")
const SCHOOL_DOOR := Vector2(1860, 570)
const BAR_DOOR := Vector2(1465, 840)

var _player: CharacterBody2D
var _wife: Sprite2D
var _note: Node2D
var _torchy: Node2D
var _elementa: Node2D
var _busy := false
var _objective: Label
var _veil: ColorRect


func _ready() -> void:
	_building(SCHOOL, Vector2(1820, 520), "SCHOOL")
	_building(BAR, BAR_DOOR, "BAR")
	for spot in [Vector2(680, 270), Vector2(1160, 270), Vector2(1460, 270), Vector2(740, 1180), Vector2(1180, 1220)]:
		_building(HOUSE, spot, "")
	_note = _actor("note", NOTE, SCHOOL_DOOR + Vector2(0, 15), 1.5)
	_torchy = _actor("torchy", preload("res://assets/sprites/battle/torchy.png"), BAR_DOOR + Vector2(-70, 90), 0.4)
	_elementa = _actor("elementa", preload("res://assets/sprites/battle/elementa.png"), BAR_DOOR + Vector2(80, 90), 0.4)
	_wife = Sprite2D.new()
	_wife.texture = preload("res://assets/sprites/Wife.png")
	_wife.hframes = 4
	_wife.scale = Vector2.ONE * 2
	_wife.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_wife)
	var transition_layer := CanvasLayer.new()
	transition_layer.layer = 90
	add_child(transition_layer)
	_veil = ColorRect.new()
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.color = Color(0, 0, 0, 0)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	transition_layer.add_child(_veil)
	var hud := CanvasLayer.new()
	add_child(hud)
	_objective = Label.new()
	_objective.position = Vector2(24, 16)
	_objective.add_theme_font_override("font", preload("res://assets/fonts/Tiny5.ttf"))
	_objective.add_theme_font_size_override("font_size", 25)
	_objective.add_theme_color_override("font_shadow_color", Color.BLACK)
	_objective.add_theme_constant_override("shadow_offset_x", 2)
	_objective.add_theme_constant_override("shadow_offset_y", 2)
	hud.add_child(_objective)
	await get_tree().process_frame
	_player = get_tree().get_first_node_in_group("player")
	_refresh_stage()
	if GameState.has_flag("bar_fight_won") and not GameState.has_flag("school_arrived"):
		_departure()


func _building(texture: Texture2D, feet: Vector2, label_text: String) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2.ONE * 2
	sprite.position = feet - Vector2(0, texture.get_height())
	add_child(sprite)
	DepthSort.apply(sprite, texture.get_height())
	var body := StaticBody2D.new()
	body.position = sprite.position
	body.add_to_group("town_building")
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = texture.get_size() * 2.0 - Vector2(12, 8)
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	if not label_text.is_empty():
		var sign := Label.new()
		sign.text = label_text
		sign.position = feet + Vector2(-45, 10)
		sign.add_theme_font_override("font", preload("res://assets/fonts/Tiny5.ttf"))
		sign.add_theme_font_size_override("font_size", 24)
		sign.add_theme_color_override("font_color", Color("fff1b8"))
		add_child(sign)
		DepthSort.apply(sign, 0)


func _actor(kind: String, texture: Texture2D, spot: Vector2, size: float) -> Node2D:
	var actor := Node2D.new()
	actor.set_script(INTERACTABLE)
	actor.kind = kind
	actor.position = spot
	actor.interacted.connect(_interact)
	var sprite: Node2D
	if kind in ["torchy", "elementa"]:
		var animated := AnimatedSprite2D.new()
		animated.sprite_frames = preload("res://assets/sprites/torchy_bar_frames.tres") if kind == "torchy" else preload("res://assets/sprites/elementa_frames.tres")
		animated.play("idle_down")
		sprite = animated
		sprite.scale = Vector2.ONE * (0.5 if kind == "torchy" else 2.0)
	else:
		var still := Sprite2D.new()
		still.texture = texture
		sprite = still
		sprite.scale = Vector2.ONE * size
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	actor.add_child(sprite)
	add_child(actor)
	DepthSort.apply(actor, 30)
	return actor


func _refresh_stage() -> void:
	var arrived := GameState.has_flag("school_arrived")
	var read_note := GameState.has_flag("school_note_read")
	_note.visible = arrived and not read_note
	_torchy.visible = read_note and not GameState.has_flag("recruited_torchy")
	_elementa.visible = read_note and not GameState.has_flag("recruited_elementa")
	_wife.visible = arrived and not read_note
	_wife.position = SCHOOL_DOOR + Vector2(-85, 25)
	DepthSort.apply(_wife, 30)
	if GameState.has_flag("recruited_torchy") and GameState.has_flag("recruited_elementa"):
		GameState.set_flag("sewer_party_ready")
		GameState.party.assign([preload("res://assets/battle/characters/kelly.tres"), preload("res://assets/battle/characters/elementa.tres"), preload("res://assets/battle/characters/torchy.tres")])
	_objective.text = ""
	if GameState.has_flag("sewer_party_ready"):
		_objective.text = "Head to the sewer entrance on the east side of town."
	elif read_note:
		_objective.text = "Ask Torchy and Elementa outside the bar to join you. [Z / A]"
	elif arrived:
		_objective.text = "Read the note outside the school entrance. [Z / A]"


func _process(_delta: float) -> void:
	if _busy and is_instance_valid(_player):
		_player.can_move = false
		DepthSort.apply(_wife, 30)


func _say(lines: Array) -> void:
	await DialogueBox.show_lines(lines)
	_player.can_move = false


func _departure() -> void:
	_busy = true
	_wife.position = _player.position + Vector2(55, 0)
	_wife.show()
	await _say([["Dahlia", "It's time to pick up Michael and Michelle from school."], ["Kelly", "Let's go."]])
	SoundEffects.play(&"boom")
	var flash := Sprite2D.new()
	flash.texture = BOOM
	flash.position = SCHOOL_DOOR - Vector2(0, 160)
	flash.z_index = 4000
	flash.modulate = Color(1, 0.65, 0.25)
	add_child(flash)
	var camera: Camera2D = _player.get_node("Camera2D")
	var glance := create_tween()
	glance.tween_property(camera, "offset", SCHOOL_DOOR - _player.position - Vector2(0, 80), 0.25)
	glance.parallel().tween_property(flash, "scale", Vector2.ONE * 5, 0.25)
	glance.tween_property(flash, "modulate:a", 0.0, 0.35)
	glance.tween_property(camera, "offset", Vector2.ZERO, 0.2)
	await glance.finished
	flash.queue_free()
	await _say([["Dahlia", "That explosion came from the school!"], ["Kelly", "Hurry! I'm sending a signal to Elementa!"]])
	SoundEffects.play(&"interact")
	await _fade_change(func():
		_place_party(SCHOOL_DOOR + Vector2(-50, 50))
		GameState.set_flag("school_arrived")
		_refresh_stage()
	)
	await _say([["Dahlia", "Michael? Michelle? Where are they?"], ["Kelly", "There's a note by the entrance."]])
	GameState.set_flag("school_arrived")
	_busy = false
	_player.can_move = true
	_refresh_stage()


func _fade_change(change: Callable) -> void:
	_objective.hide()
	var fade := create_tween()
	fade.tween_property(_veil, "color:a", 1.0, 0.35)
	await fade.finished
	change.call()
	await get_tree().process_frame
	await get_tree().create_timer(0.15).timeout
	var reveal := create_tween()
	reveal.tween_property(_veil, "color:a", 0.0, 0.35)
	await reveal.finished
	_objective.show()


func _place_party(destination: Vector2) -> void:
	_player.position = destination
	_player.velocity = Vector2.ZERO
	_player.facing = "down"
	_player.animated_sprite.play("idle_down")
	_player.get_node("Camera2D").reset_smoothing()
	_wife.position = destination + Vector2(-65, 0)
	_wife.frame = 0
	_wife.show()


func _interact(kind: String) -> void:
	if _busy:
		return
	_busy = true
	if kind == "note" and not GameState.has_flag("school_note_read"):
		await _say([["Note", "If you want to see your kids, go to the sewers and find them"], ["Kelly", "This is almost certainly a trap. But we have to find them."], ["Kelly", "Dahlia, stay at the bar where it's safe. I'll ask Torchy and Elementa to come with me."], ["Dahlia", "Please bring our children home."]])
		await _fade_change(func():
			GameState.set_flag("school_note_read")
			_place_party(BAR_DOOR + Vector2(0, 110))
			_refresh_stage()
		)

	elif kind == "torchy":
		await _say([["Kelly", "Torchy, they've taken the kids. The note says to go into the sewers. Will you come with me?"], ["Torchy", "Of course. We're bringing them home."]])
		await _fade_change(func():
			GameState.set_flag("recruited_torchy")
			_refresh_stage()
		)
	elif kind == "elementa":
		await _say([["Elementa", "I got your signal! What happened?"], ["Kelly", "The kids are missing. I need your help searching the sewers."], ["Elementa", "I'm coming with you, Kelly."]])
		await _fade_change(func():
			GameState.set_flag("recruited_elementa")
			_refresh_stage()
		)
	_refresh_stage()
	if GameState.has_flag("sewer_party_ready"):
		await _say([["Kelly", "We're ready. Let's get to the sewers."]])
	_busy = false
	_player.can_move = true
