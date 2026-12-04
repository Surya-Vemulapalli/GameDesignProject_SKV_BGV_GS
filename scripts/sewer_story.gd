extends Node2D
## Level-three confrontation and level-six rescue. Progress advances only on battle victory.
@export_enum("jorgan", "rescue") var stage := "jorgan"
@export var trigger_x := 620.0
const PARTY: Array[FighterStats] = [preload("res://assets/battle/characters/kelly.tres"), preload("res://assets/battle/characters/elementa.tres"), preload("res://assets/battle/characters/torchy.tres")]
const JORGAN = preload("res://assets/battle/enemies/jorgan_sewers.tres")
const HENCHMAN = preload("res://assets/battle/enemies/jorgan_henchman.tres")
const BOSS = preload("res://assets/battle/enemies/rat_conglomerate.tres")
var busy := false
var player: CharacterBody2D
var villain: AnimatedSprite2D
var rats: Array[AnimatedSprite2D] = []
var merge_feet := Vector2(830, 620)

func _ready() -> void:
	await get_tree().physics_frame # Tile collisions must be registered before finding the floor.
	if stage == "jorgan":
		villain = _animated(JORGAN.animations, Vector2(850, 620), 120)
		villain.visible = not GameState.has_flag("jorgan_sewer_explained")
	else:
		trigger_x = get_parent().get_node("StoryMarkers/KidsFound").position.x
		merge_feet = get_parent().get_node("StoryMarkers/RatConglomerateForms").position
		merge_feet.y = _ground_y(merge_feet.x)
		for child: Sprite2D in get_parent().get_node("Kids").get_children():
			var frame_size := child.texture.get_size() / Vector2(child.hframes, child.vframes)
			var region := Rect2i(Vector2(child.frame_coords) * frame_size, frame_size)
			var bottom := child.texture.get_image().get_region(region).get_used_rect().end.y
			child.position.y = _ground_y(child.position.x)
			child.offset.y = frame_size.y * 0.5 - bottom
		for i in 3:
			var rat := _animated(preload("res://assets/battle/enemies/sewer_rat_frames.tres"), merge_feet + Vector2((i - 1) * 70, 0), 60)
			rat.position.y = _ground_y(rat.position.x)
			rat.modulate = [Color("bc97ed"), Color("92bacc"), Color("b7ce8d")][i]
			rats.append(rat)
	await get_tree().process_frame
	player = get_tree().get_first_node_in_group("player")
	if stage == "jorgan" and GameState.has_flag("jorgan_sewer_won") and not GameState.has_flag("jorgan_sewer_explained"):
		_explanation()
	elif stage == "rescue" and GameState.has_flag("rat_conglomerate_won"):
		_homecoming()

func _process(_delta: float) -> void:
	if not is_instance_valid(player):
		return
	if busy:
		player.can_move = false
		return
	if not player.is_on_floor():
		return
	if stage == "jorgan" and player.global_position.x >= trigger_x and not GameState.has_flag("jorgan_sewer_explained"):
		_confrontation()
	elif stage == "rescue" and not GameState.has_flag("rat_conglomerate_won"):
		var feet := player.get_node("Feet") as CollisionShape2D
		var foot_y := feet.global_position.y + (feet.shape as RectangleShape2D).size.y * 0.5
		var kids_ground_y: float = get_parent().get_node("Kids/Son").global_position.y
		if absf(foot_y - kids_ground_y) <= 4.0 and PartyFollowers.sewer_companions_at_ground(kids_ground_y):
			_rescue()

func _lock() -> void:
	busy = true
	player.can_move = false
	_set_encounters(false)

func _say(lines: Array) -> void:
	await DialogueBox.show_lines(lines)
	player.can_move = false

func _confrontation() -> void:
	_lock()
	await _say([
		["Kelly", "You again! Where are my kids?"],
		["Jorgan", "You don't recognize an old comrade, Kelly?"],
		["Kelly", "Jorgan... You were spying on people. I reported you to the general."],
		["Jorgan", "And I was dishonorably discharged! You ruined everything."],
		["Torchy", "So you sent your friends after him and took his children?"],
		["Jorgan", "You three, with me. I'll finish this myself!"],
		["Kelly", "This ends here, Jorgan."],
	])
	GameState.start_battle([JORGAN, HENCHMAN, HENCHMAN, HENCHMAN], false, PARTY, "jorgan_sewer_won")

func _explanation() -> void:
	_lock()
	villain.play("death")
	await _say([
		["Kelly", "Where are Michael and Michelle?"],
		["Jorgan", "At the bottom. But my experiment is between you and the way out."],
		["Torchy", "What experiment?"],
		["Jorgan", "A military project. Animals fused into one body, sharing a hive mind. It was too powerful to control, so they scrapped it."],
		["Jorgan", "You reported me before I could leak the plans. So I built it myself."],
		["Kelly", "You left my kids down there with that thing?!"],
		["Elementa", "Kelly, we have to find them. Now!"],
	])
	GameState.set_flag("jorgan_sewer_explained")
	villain.hide()
	busy = false
	player.can_move = true
	_set_encounters(true)

func _rescue() -> void:
	_lock()
	await _say([["Michael", "Dad! Over here!"], ["Michelle", "You found us!"], ["Kelly", "Are you hurt?"], ["Michael", "We're okay. Please take us home."], ["Kelly", "Stay close. We're leaving together."]])
	for rat in rats:
		var hop := create_tween()
		hop.tween_property(rat, "position:y", rat.position.y - 12, 0.12)
		hop.tween_property(rat, "position:y", rat.position.y, 0.12)
		SoundEffects.play("interact")
		await _say([["Sewer Rat", "Squeak!"]])
	await _say([["Elementa", "Those rats... Something is wrong with them!"]])
	SoundEffects.play("poison")
	var merge := create_tween().set_parallel(true)
	for rat in rats:
		merge.tween_property(rat, "position", merge_feet, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		merge.tween_property(rat, "scale", Vector2.ZERO, 1.2)
	await merge.finished
	for rat in rats:
		rat.hide()
	var boss := _animated(BOSS.animations, merge_feet, 290)
	var full_scale := boss.scale
	boss.scale = Vector2.ZERO
	SoundEffects.play("boom")
	var grow := create_tween()
	grow.tween_property(boss, "scale", full_scale, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await grow.finished
	await _say([["Rat Conglomerate", "SQUEEEEEEAAAAAAAAAAAAK"], ["Torchy", "That hide looks tough. We'll have to pierce its defenses!"], ["Kelly", "Elementa, Torchy! Keep it away from the kids!"]])
	GameState.start_battle([BOSS], false, PARTY, "rat_conglomerate_won")

func _homecoming() -> void:
	_lock()
	var curtain := CanvasLayer.new()
	curtain.layer = 90
	add_child(curtain)
	var black := ColorRect.new()
	black.color = Color(0, 0, 0, 0)
	black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.add_child(black)
	var fade := create_tween()
	fade.tween_property(black, "color:a", 1.0, 0.6)
	await fade.finished
	get_tree().change_scene_to_file("res://scenes/Chapter1Ending.tscn")

func _animated(frames: SpriteFrames, feet: Vector2, height: float) -> AnimatedSprite2D:
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames
	var texture := frames.get_frame_texture("idle", 0)
	sprite.scale = Vector2.ONE * height / texture.get_height()
	sprite.position = feet
	sprite.frame_changed.connect(_align_feet.bind(sprite))
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	sprite.play("idle")
	_align_feet(sprite)
	return sprite

func _set_encounters(enabled: bool) -> void:
	var encounters := get_parent().get_node_or_null("Encounters")
	if encounters:
		encounters.set_physics_process(enabled)

func _align_feet(sprite: AnimatedSprite2D) -> void:
	var texture := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	var bottom := texture.get_image().get_used_rect().end.y
	sprite.offset.y = texture.get_height() * 0.5 - bottom

func _ground_y(x: float) -> float:
	var ray := PhysicsRayQueryParameters2D.create(Vector2(x, 500), Vector2(x, 700))
	var hit := get_world_2d().direct_space_state.intersect_ray(ray)
	return float(hit.position.y) if not hit.is_empty() else 620.0
