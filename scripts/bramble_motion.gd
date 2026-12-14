extends AnimatedSprite2D
## Crystowl and Bramble follow the chase path using their own directional frames.
var _previous := Vector2.INF
var _facing := "right"

func face_right() -> void:
	_facing = "right"
	play("idle_right")


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		_previous = Vector2.INF
		return
	var motion := Vector2.ZERO if _previous == Vector2.INF else global_position - _previous
	_previous = global_position
	if motion.length_squared() < 0.01:
		play("idle_" + _facing)
		return
	if absf(motion.x) >= absf(motion.y):
		_facing = "right" if motion.x > 0 else "left"
	else:
		_facing = "down" if motion.y > 0 else "up"
	play("walk_" + _facing)
