extends Node
## Story progress for the current game, kept as a set of named flags (e.g. "talked_wife").
## Registered as the GameState autoload. SaveManager writes the flags into each save.

var flags: Dictionary = {}


func has_flag(flag: String) -> bool:
	return flags.get(flag, false)


func set_flag(flag: String) -> void:
	flags[flag] = true


## Clears all progress, for a new game.
func reset() -> void:
	flags = {}
