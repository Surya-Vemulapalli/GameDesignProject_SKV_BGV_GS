extends SceneDoor
## Draw a pixel chevron just inside the room. Only the artwork is rotated.
func _ready() -> void:
	super()
	z_index = 3000


func _draw() -> void:
	var direction: Vector2 = {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}[arrival_facing]
	draw_set_transform(-direction * 44.0, Vector2.UP.angle_to(direction))
	var shadow := Color("291626b8")
	draw_rect(Rect2(-26, -12, 52, 24), shadow)
	for side in [-1, 1]:
		draw_rect(Rect2(side * 28 - 2, -8, 4, 16), shadow)
		for step in range(5):
			var at := Vector2(side * step * 4, step * 4 - 8)
			draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 8)), Color("ffdf88"))
			draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Color("fff7d6"))
