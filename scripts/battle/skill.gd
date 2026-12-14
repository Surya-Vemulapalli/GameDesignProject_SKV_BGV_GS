class_name Skill
extends Resource
## A move a fighter can use in battle. Create new skills as .tres files in res://assets/battle/skills/.

enum Kind { DAMAGE, HEAL, UTILITY }
## Who the skill can be aimed at, from the user's point of view.
enum Target { ENEMY, ALLY, SELF }

@export var display_name := "Skill"
@export_multiline var description := ""
@export var mp_cost := 0
@export var kind := Kind.DAMAGE
@export var target := Target.ENEMY
## DAMAGE only: multiplier applied to the user's attack stat.
@export var power := 1.0
## HEAL only: HP restored.
@export var heal_amount := 0

## Direct damage uses this element against the recipient's defense element.
@export_enum("neutral", "fire", "water", "ice", "electric", "poison") var element: String = "neutral"
@export var all_targets := false
@export_range(0.0, 1.0) var defense_ignore := 0.0
@export var effect: String = ""
@export var effect_strength := 0.0
@export var effect_turns := 3
## Chance (0 to 1) that the effect happens each time the skill is used. 1 means always.
@export_range(0.0, 1.0) var effect_chance := 1.0
## The effect lands on the user instead of the targets (e.g. a damaging move that buffs its user).
@export var effect_on_self := false

## Visual choreography only; does not change damage or targeting.
@export var animation_style: StringName = &"strike"


const STRONG_AGAINST := {
	"fire": "ice", "ice": "poison", "poison": "electric", "electric": "water", "water": "fire",
}


func damage_multiplier(defense_element: String) -> float:
	if STRONG_AGAINST.get(element) == defense_element:
		return 1.5
	if STRONG_AGAINST.get(defense_element) == element:
		return 0.5
	return 1.0
