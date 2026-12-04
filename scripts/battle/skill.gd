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

## Element metadata; matchup multipliers await the approved elemental chart.
@export_enum("neutral", "fire", "water", "ice", "electric", "poison") var element: String = "neutral"
@export var all_targets := false
@export_range(0.0, 1.0) var defense_ignore := 0.0
@export var effect: String = ""
@export var effect_strength := 0.0
@export var effect_turns := 3

## Visual choreography only; does not change damage or targeting.
@export var animation_style: StringName = &"strike"
