extends Node
## The rescued family returns home; this scene ends on the chapter title card.
func _ready() -> void:
	await get_tree().process_frame
	var player := get_tree().get_first_node_in_group("player") as Node2D
	player.set_physics_process(false)
	player.set_process_unhandled_input(false)
	player.position = Vector2(430, 520)
	for npc in get_tree().get_nodes_in_group("npc"):
		npc.queue_free()
	_family("Wife.png", Vector2(490, 480))
	_family("Kid_boy.png", Vector2(540, 530))
	_family("Kid_girl.png", Vector2(580, 490))
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	var black := ColorRect.new()
	black.color = Color.BLACK
	layer.add_child(black)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fade := create_tween()
	fade.tween_property(black, "color:a", 0.0, 0.7)
	await fade.finished
	await DialogueBox.show_lines([
		["Dahlia", "Michael! Michelle! You're safe!"],
		["Michelle", "Dad, Elementa, and Torchy came to get us!"],
		["Michael", "I'm so glad we're home."],
		["Kelly", "All of us. Safe and sound."],
		["Dahlia", "Thank you for bringing them home. I was terrified."],
		["Kelly", "I'm sorry, Dahlia."],
		["Dahlia", "I'm happy everyone is safe. But I am still furious with you, Kelly."],
		["Dahlia", "You are sleeping on the couch tonight."],
		["Kelly", "...Fair enough."],
	])
	player.set_physics_process(false)
	GameState.set_flag("chapter1_complete")
	fade = create_tween()
	fade.tween_property(black, "color:a", 1.0, 1.0)
	var music := Music.current_player()
	if music:
		fade.parallel().tween_property(music, "volume_db", -60.0, 1.0)
	await fade.finished
	if music:
		music.stop()
	var title := Label.new()
	title.text = "CHAPTER 1 END"
	var font := FontFile.new()
	font.load_bitmap_font("res://assets/fonts/ShinyPeaberry.fnt")
	title.add_theme_font_override("font", font)
	title.add_theme_font_size_override("font_size", 48)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	layer.add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# On to Chapter 2: its title card, then the next morning at home.
	await get_tree().create_timer(3.0).timeout
	title.text = "CHAPTER 2\nMeeting the squad"
	await get_tree().create_timer(3.0).timeout
	Chapter2Intro.begin(get_tree())

func _family(file: String, spot: Vector2) -> void:
	var sprite := Sprite2D.new()
	sprite.texture = load("res://assets/sprites/" + file)
	sprite.hframes = 4
	sprite.scale = Vector2(2, 2)
	sprite.position = spot
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	get_parent().add_child(sprite)
	DepthSort.apply(sprite, 30)
