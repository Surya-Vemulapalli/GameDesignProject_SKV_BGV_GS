extends CharacterBody2D
## Top-down player movement for the overworld (arrow keys / d-pad).

@export var speed: float = 225.0
## The area the player can walk in. Defaults to the screen; set it larger in scenes that scroll.
@export var bounds := Rect2(0, 0, 1152, 648)
## Keeps the player this many pixels inside the bounds.
@export var screen_margin: float = 32.0
## How close (in pixels) the player must be to a character to talk to them.
@export var talk_distance: float = 64.0

## Distance from the player's position down to its feet, for drawing order (see DepthSort).
const FEET_OFFSET := 30.0

## Set to false to freeze the player, e.g. while a prompt is open.
var can_move := true
## Multiplies speed; set by the ground underfoot (e.g. MudPatch).
var speed_scale := 1.0
## True while standing on slippery ice (set by IcePatch).
var on_ice := false
## The direction the player is sliding on ice, or zero when not sliding.
var slide_direction := Vector2.ZERO
## "down", "up", "left" or "right"; picks which idle/walk animation plays.
var facing := "down"

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	if owner and owner.scene_file_path == "res://scenes/BarTiled.tscn":
		SceneDoor.clear_pending_arrival()
		GameState.clear_returning_player()
		return
	SceneDoor.place_arriving_player(self)
	GameState.place_returning_player(self)


func _unhandled_input(event: InputEvent) -> void:
	if not can_move or not event.is_action_pressed("interact"):
		return
	var npc := _nearest_npc()
	if npc:
		get_viewport().set_input_as_handled()
		npc.interact()


## The nearest character (group "npc") or usable object (group "interactable", with an
## interact() method and optionally can_interact()) within talk_distance.
func _nearest_npc() -> Node2D:
	var nearest: Node2D = null
	var nearest_distance := talk_distance
	var candidates := get_tree().get_nodes_in_group("npc") + get_tree().get_nodes_in_group("interactable")
	for npc: Node2D in candidates:
		if npc.has_method("can_interact") and not npc.can_interact():
			continue
		var distance := global_position.distance_to(npc.global_position)
		if distance <= nearest_distance:
			nearest = npc
			nearest_distance = distance
	return nearest


func _physics_process(_delta: float) -> void:
	var direction := Vector2.ZERO
	if can_move:
		direction = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	# On ice, the first step sets a slide that carries on until the player leaves the ice.
	if not on_ice or not can_move:
		slide_direction = Vector2.ZERO
	elif slide_direction == Vector2.ZERO:
		slide_direction = direction
		var ice := IcePatch.under(self)
		if ice:
			slide_direction = ice.start_slide(self, direction)
	if slide_direction != Vector2.ZERO:
		direction = slide_direction
	velocity = direction * speed * speed_scale
	move_and_slide()
	# Bumping into something stops the slide, so the player can push off another way.
	if slide_direction != Vector2.ZERO and get_real_velocity().length() < speed * 0.1:
		slide_direction = Vector2.ZERO

	var margin := Vector2(screen_margin, screen_margin)
	global_position = global_position.clamp(bounds.position + margin, bounds.end - margin)
	DepthSort.apply(self, FEET_OFFSET)

	if direction == Vector2.ZERO:
		animated_sprite.play("idle_" + facing)
		return
	if absf(direction.x) > absf(direction.y):
		facing = "right" if direction.x > 0.0 else "left"
	else:
		facing = "down" if direction.y > 0.0 else "up"
	# Sliding on ice: he glides along standing still instead of walking.
	animated_sprite.play(("idle_" if slide_direction != Vector2.ZERO else "walk_") + facing)
