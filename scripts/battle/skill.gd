class_name Skill
extends Resource
## A move a fighter can use in battle. Create new skills as .tres files in res://assets/battle/skills/.

enum Kind { DAMAGE, HEAL }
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
