class_name SewerLadder
extends Area2D
## A ladder between sewer levels (or back up to the manhole). While the player stands at it,
## pressing Up (for an "up" ladder) or Down (for a "down" ladder) climbs to target_scene and
## arrives at the Marker2D named spawn_point under that scene's "Spawns" node.

@export_file("*.tscn") var target_scene := ""
@export var spawn_point := ""
@export_enum("up", "down") var direction := "down"
## Which way the player faces on arrival.
@export_enum("down", "up", "left", "right") var arrival_facing := "right"

@export var required_flag := ""

var _player: Node2D
var _climbing := false


func _ready() -> void:
	body_entered.connect(func(body: Node) -> void:
		if body.is_in_group("player"):
			_player = body
			if direction == "down":
				_try_climb()
	)
	body_exited.connect(func(body: Node) -> void:
		if body == _player:
			_player = null)


func _physics_process(_delta: float) -> void:
	if _player == null or _climbing or target_scene.is_empty():
		return
	if "can_move" in _player and not _player.can_move:
		return
	if not required_flag.is_empty() and not GameState.has_flag(required_flag):
		return
	if direction == "up" and Input.is_action_just_pressed("ui_up"):
		_try_climb()


func _try_climb() -> void:
	if _player == null or _climbing or target_scene.is_empty():
		return
	if "can_move" in _player and not _player.can_move:
		return
	if not required_flag.is_empty() and not GameState.has_flag(required_flag):
		return
	_climbing = true
	SceneDoor.travel(get_tree(), target_scene, spawn_point, arrival_facing)
