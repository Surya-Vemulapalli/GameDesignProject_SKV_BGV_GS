extends CharacterBody2D
## Side-view sewer movement: walk left/right, and fall under gravity (no jumping).
## Kelly arrives on the top-left cave ledge; walking off its edge drops him to the walkway.

@export var speed: float = 150.0
## Downward acceleration while in the air, in pixels per second squared.
@export var gravity: float = 1800.0
@export var max_fall_speed: float = 900.0
@export var horizontal_margin: float = 24.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

## "left" or "right"; picks which idle/walk animation plays.
var facing := "right"
## Set to false to freeze Kelly, e.g. while a battle transition plays.
var can_move := true


func _ready() -> void:
	# Arriving by ladder (or from the manhole) puts Kelly at that ladder's spawn point;
	# coming back from a battle puts him back where he stood.
	SceneDoor.place_arriving_player(self)
	GameState.place_returning_player(self)
	if facing not in ["left", "right"]:
		facing = "right"


func _physics_process(delta: float) -> void:
	var direction := Input.get_axis("ui_left", "ui_right") if can_move else 0.0
	velocity.x = direction * speed
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)
	move_and_slide()
	global_position.x = clampf(global_position.x, horizontal_margin, 1152.0 - horizontal_margin)
	if direction == 0.0:
		animated_sprite.play("idle_" + facing)
		return
	facing = "left" if direction < 0.0 else "right"
	animated_sprite.play("walk_" + facing)
