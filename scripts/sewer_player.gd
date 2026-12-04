extends CharacterBody2D

@export var speed: float = 150.0
@export var floor_y: float = 560.0
@export var horizontal_margin: float = 24.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D

## "left" or "right"; picks which idle/walk animation plays.
var facing := "right"

func _physics_process(_delta: float) -> void:
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	# Keep the character on the bottom walkway while allowing horizontal travel.
	direction.y = 0.0
	velocity = direction * speed
	move_and_slide()
	global_position.x = clampf(global_position.x, horizontal_margin, 1152.0 - horizontal_margin)
	global_position.y = floor_y
	if direction.x == 0.0:
		animated_sprite.play("idle_" + facing)
		return
	facing = "left" if direction.x < 0.0 else "right"
	animated_sprite.play("walk_" + facing)
