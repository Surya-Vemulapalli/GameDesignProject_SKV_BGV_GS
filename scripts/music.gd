extends Node
## Background music that keeps playing across scene changes. Registered as the Music autoload.
##
## A scene picks its song with an AudioStreamPlayer that uses scene_music.gd. When the new scene
## wants the song that's already playing (e.g. walking from the house to the overworld), it keeps
## going instead of starting over. Scenes without one (title, sewer, battle) play their own music,
## so this stops.

var _player := AudioStreamPlayer.new()


func _ready() -> void:
	add_child(_player)
	get_tree().scene_changed.connect(_on_scene_changed)


## The shared music player while it's playing, otherwise null.
func current_player() -> AudioStreamPlayer:
	return _player if _player.playing else null


## Starts music from an active input event so web browsers allow audio playback.
func start_from_user_gesture(stream: AudioStream, volume_db: float = 0.0) -> void:
	if stream == null:
		return
	_player.stream = stream
	_player.volume_db = volume_db
	_player.play()


func _on_scene_changed() -> void:
	var scene := get_tree().current_scene
	var wanted: AudioStreamPlayer = null
	if scene:
		for node in get_tree().get_nodes_in_group(SceneMusic.GROUP):
			if scene.is_ancestor_of(node):
				wanted = node
				break
	if wanted == null or wanted.stream == null:
		_player.stop()
		return
	_player.volume_db = wanted.volume_db
	if _player.stream == wanted.stream and _player.playing:
		return
	_player.stream = wanted.stream
	_player.play()
