extends Node2D
## Runs Chapter 2 Part 2's homecoming only after Kelly enters the living room.

@onready var people: Node2D = $"../People"


func _ready() -> void:
	if not Chapter2Intro.is_active() or not GameState.has_flag(Chapter2Intro.P2_BOSS_WON) or GameState.has_flag(Chapter2Intro.P2_ENDING_DONE):
		return
	await get_tree().process_frame
	var player := get_tree().get_first_node_in_group("player") as CharacterBody2D
	if player == null:
		return
	player.can_move = false
	player.facing = "left"
	(player.get_node("AnimatedSprite2D") as AnimatedSprite2D).play("idle_left")
	for member_name in ["Son", "Daughter", "Dahlia"]:
		var member := people.get_node(member_name) as Sprite2D
		member.frame = 1 # Sprite sheet frame order: down, right, left, up.
	await DialogueBox.show_lines(Chapter2Intro.LINES.ch2_p2_home)
	player.can_move = false
	var son := people.get_node("Son") as CanvasItem
	var daughter := people.get_node("Daughter") as CanvasItem
	var children: Array[CanvasItem] = [son, daughter]
	var dahlia := people.get_node("Dahlia") as Sprite2D
	dahlia.frame = 2 # Turn toward the children as they begin to fade.
	for i in 5:
		for child in children:
			child.visible = i % 2 == 0
		await get_tree().create_timer(0.2).timeout
	for child in children:
		_emit_magenta_dust(child.position)
		child.hide()
		child.queue_free()
	GameState.set_flag(Chapter2Intro.P2_ENDING_DONE)
	await DialogueBox.show_lines([["Dahlia", "Michael? Michelle?"], ["Kelly", "No..."]])
	await _show_chapter_cards()


func _emit_magenta_dust(spot: Vector2) -> void:
	var dust := CPUParticles2D.new()
	dust.position = spot
	dust.texture = preload("res://assets/sprites/battle/elements/fire.png")
	dust.amount = 36
	dust.lifetime = 1.2
	dust.explosiveness = 0.95
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	dust.emission_sphere_radius = 12.0
	dust.direction = Vector2.UP
	dust.spread = 180.0
	dust.initial_velocity_min = 18.0
	dust.initial_velocity_max = 70.0
	dust.gravity = Vector2(0, 16)
	dust.scale_amount_min = 0.08
	dust.scale_amount_max = 0.18
	dust.color = Color(1.0, 0.0, 0.82, 0.95)
	dust.emitting = true
	people.add_child(dust)


func _show_chapter_cards() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.color.a = 0.0
	black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(black)
	var fade := create_tween()
	fade.tween_property(black, "color:a", 1.0, 0.8)
	var music := Music.current_player()
	if music:
		fade.parallel().tween_property(music, "volume_db", -60.0, 0.8)
	await fade.finished
	if music:
		music.stop()
	var title := Label.new()
	title.text = "CHAPTER 2 END"
	var font := FontFile.new()
	font.load_bitmap_font("res://assets/fonts/ShinyPeaberry.fnt")
	title.add_theme_font_override("font", font)
	title.add_theme_font_size_override("font_size", 48)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	layer.add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	await get_tree().create_timer(3.0).timeout
	title.text = "CHAPTER 3"
	await get_tree().create_timer(3.0).timeout
	Chapter3Intro.begin(get_tree())
