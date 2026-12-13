extends CanvasModulate
## Chapter 3: the sky turns pink, so outdoor scenes (the town and the outskirts) are tinted pink
## once Chapter 3 has started.

## The pink tint over the town in Chapter 3.
@export var tint := Color(1.0, 0.8, 0.9)


func _ready() -> void:
	color = tint
	visible = Chapter3Intro.is_active()
