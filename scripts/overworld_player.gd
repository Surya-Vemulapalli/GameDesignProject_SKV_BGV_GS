extends CharacterBody2D
## Top-down player movement for the overworld (arrow keys / d-pad).

@export var speed: float = 150.0
## Keeps the player this many pixels inside the screen edges.
@export var screen_margin: float = 32.0

## Set to false to freeze the player, e.g. while a prompt is open.
var can_move := true
## "down", "up", "left" or "right"; picks which idle/walk animation plays.
var facing := "down"

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready() -> void:
	SceneDoor.place_arriving_player(self)


func _physics_process(_delta: float) -> void:
	var direction := Vector2.ZERO
	if can_move:
		direction = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	velocity = direction * speed
	move_and_slide()

	var screen := get_viewport_rect().size
	global_position = global_position.clamp(
		Vector2(screen_margin, screen_margin), screen - Vector2(screen_margin, screen_margin))

	if direction == Vector2.ZERO:
		animated_sprite.play("idle_" + facing)
		return
	if absf(direction.x) > absf(direction.y):
		facing = "right" if direction.x > 0.0 else "left"
	else:
		facing = "down" if direction.y > 0.0 else "up"
	animated_sprite.play("walk_" + facing)
