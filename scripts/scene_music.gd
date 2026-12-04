class_name SceneMusic
extends AudioStreamPlayer
## Names this scene's background music. It doesn't play by itself: the Music autoload plays its
## stream (at its volume_db) and keeps it going across scenes that use the same stream.

const GROUP := &"scene_music"


func _ready() -> void:
	add_to_group(GROUP)
