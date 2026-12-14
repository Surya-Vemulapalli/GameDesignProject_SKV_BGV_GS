extends Node2D

const FIGHT_STARTED_FLAG := "bar_fight_started"
const DAHLIA_SCOLDING_SHOWN_FLAG := "bar_dahlia_scolding_shown"
const TORCHY_INTERVENTION_SHOWN_FLAG := "bar_torchy_intervention_shown"
const FIRE_SYMBOL := preload("res://assets/sprites/battle/elements/fire.png")

const FIRE_BURST_OFFSETS := [
	Vector2(-24, -26), Vector2(24, -26), Vector2(-24, 24), Vector2(24, 24),
]


var _busy := true
var _dahlia_following := false
var _trail: Array[Vector2] = []
const FOLLOW_DISTANCE := 64.0

func _process(_delta: float) -> void:
	if _busy:
		$Player.can_move = false
	if _dahlia_following:
		_follow_dahlia()

func _ready() -> void:
	$Player.facing = "left"
	$Player/AnimatedSprite2D.play("idle_left")
	if GameState.has_flag(TORCHY_INTERVENTION_SHOWN_FLAG):
		GameState.set_flag("bar_fight_won")
		_hide_the_thugs()
		$Torchy.position = Vector2(280, 516)
		$Torchy.play("idle_right")
		_start_following()
		_busy = false
		$Player.can_move = true
		return
	if GameState.has_flag("bar_battle_won"):
		if not GameState.has_flag(DAHLIA_SCOLDING_SHOWN_FLAG):
			GameState.set_flag(DAHLIA_SCOLDING_SHOWN_FLAG)
			await DialogueBox.show_lines(Chapter1Intro.LINES["bar_after_fight"])
		if is_inside_tree():
			await _play_torchy_intervention()
			GameState.set_flag(TORCHY_INTERVENTION_SHOWN_FLAG)
			GameState.set_flag("bar_fight_won")
		_busy = false
		$Player.can_move = true
		return
	await get_tree().create_timer(2.0).timeout
	if not is_inside_tree():
		return
	await DialogueBox.show_lines(Chapter1Intro.LINES["bar_confrontation"])
	if not is_inside_tree():
		return

	GameState.set_flag(FIGHT_STARTED_FLAG)
	GameState.start_battle([
		preload("res://assets/battle/enemies/bar_yellow.tres"),
		preload("res://assets/battle/enemies/bar_green.tres"),
	], false, [preload("res://assets/battle/characters/kelly.tres")], "bar_battle_won")



func _play_torchy_intervention() -> void:
	$Player.can_move = false
	$Torchy.play("walk_down")
	var walk := create_tween()
	walk.tween_property($Torchy, "position:y", $Torchy.position.y + 52.0, 1.0)
	await walk.finished
	if not is_inside_tree():
		return
	$Torchy.play("idle_down")

	var yellow := $YellowShirtPatron as AnimatedSprite2D
	var green := $GreenShirtPatron as AnimatedSprite2D
	await _show_fire_burst([yellow.position, green.position])
	if not is_inside_tree():
		return

	var send_away := create_tween().set_parallel(true)
	send_away.tween_property(yellow, "modulate:a", 0.0, 0.45)
	send_away.tween_property(green, "modulate:a", 0.0, 0.45)
	await send_away.finished
	_hide_the_thugs()
	$Torchy.play("walk_right")
	var approach := create_tween()
	var target_position := Vector2(280.0, $Torchy.position.y - 50.0)
	approach.tween_property($Torchy, "position", target_position, 0.9)
	await approach.finished
	if not is_inside_tree():
		return
	$Torchy.play("idle_right")
	await DialogueBox.show_lines(Chapter1Intro.LINES["bar_torchy_intervention"])
	_start_following()


func _start_following() -> void:
	_dahlia_following = true
	_trail.assign([$Player.position, $Wife.position])
	DepthSort.apply($Torchy, 32)


func _follow_dahlia() -> void:
	var wife := $Wife as Sprite2D
	var lead: Vector2 = $Player.position
	if lead == _trail[0]:
		return
	_trail.push_front(lead)
	# Measure along Kelly's actual route so Dahlia rounds the same corners.
	var remaining := FOLLOW_DISTANCE
	for i in range(1, _trail.size()):
		var segment := _trail[i - 1].distance_to(_trail[i])
		if segment >= remaining:
			_trail[i] = _trail[i - 1].move_toward(_trail[i], remaining)
			_trail.resize(i + 1)
			break
		remaining -= segment
	var movement := _trail[-2] - _trail[-1]
	wife.position = _trail.back()
	DepthSort.apply(wife, 30)
	if absf(movement.x) >= absf(movement.y):
		wife.frame = 1 if movement.x > 0.0 else 2
	else:
		wife.frame = 0 if movement.y > 0.0 else 3


func _show_fire_burst(centers: Array[Vector2]) -> void:
	SoundEffects.play(&"fire")
	var sprites: Array[Sprite2D] = []
	for center in centers:
		for offset in FIRE_BURST_OFFSETS:
			var flame := Sprite2D.new()
			flame.texture = FIRE_SYMBOL
			flame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			flame.position = center
			flame.scale = Vector2.ONE * 0.12
			flame.modulate.a = 0.0
			flame.z_index = 10
			add_child(flame)
			sprites.append(flame)
			var burst := flame.create_tween().set_parallel(true)
			burst.tween_property(flame, "position", center + offset, 0.5)
			burst.tween_property(flame, "scale", Vector2.ONE * 0.42, 0.5)
			burst.tween_property(flame, "modulate:a", 1.0, 0.08)
			burst.chain().tween_property(flame, "modulate:a", 0.0, 0.4)
	await get_tree().create_timer(0.9).timeout
	for flame in sprites:
		if is_instance_valid(flame):
			flame.queue_free()


func _hide_the_thugs() -> void:
	$YellowShirtPatron.hide()
	$GreenShirtPatron.hide()
	$YellowShirtPatronCollision/CollisionShape2D.set_deferred("disabled", true)
	$GreenShirtPatronCollision/CollisionShape2D.set_deferred("disabled", true)
