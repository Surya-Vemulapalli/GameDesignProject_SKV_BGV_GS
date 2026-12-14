class_name FighterStats
extends Resource
## Shared definitions for party members and enemies under res://assets/battle/.
## Battler holds temporary HP, MP, and defending state separately.

@export var character_id: StringName
## Available attack elements, not defensive weaknesses or damage multipliers.
@export var attack_elements: PackedStringArray = []
@export var display_name := "Fighter"
## Sprite shown on the battlefield.
@export var texture: Texture2D
@export var animations: SpriteFrames
## Flip right-facing source art toward the opposing side; applies only in battle.
@export var battle_flip_h := false
## False leaves the final defeat frame visible on the battlefield.
@export var hide_on_defeat := true
@export var infinite_mp := false
## Selects boss music for encounters containing this fighter.
@export var is_boss := false
## The party can't run from encounters containing this fighter (bosses never allow it either).
@export var blocks_retreat := false
@export var max_hp := 30
@export var max_mp := 0
@export_range(1, 9999, 1) var offense: int = 5
@export_range(1, 9999, 1) var defense: int = 3
## Higher speed acts earlier in each round.
@export_range(1, 9999, 1) var speed: int = 5
@export var skills: Array[Skill] = []
## Bosses that change form as they lose HP: one battle texture per form, in order. The first form
## shows at full HP; each later form takes over after another equal share of max HP is lost.
@export var form_textures: Array[Texture2D] = []
## The new move each form brings, in the same order as form_textures; earlier forms' moves stay.
@export var form_skills: Array[Skill] = []
## Multiplies this fighter's chance to flinch Kelly (Cortexa's attacks: 2).
@export var flinch_kelly_multiplier := 1.0
## Music for battles this enemy is in, replacing the usual battle or boss music. Empty = default.
@export var battle_music: AudioStream


## Use the most common element across all forms. Ties and untyped kits stay neutral.
func defense_element() -> String:
	var counts := {}
	var highest := 0
	var affinity := "neutral"
	for skill in skills + form_skills:
		if skill == null or skill.kind == Skill.Kind.HEAL or skill.element == "neutral":
			continue
		var count: int = counts.get(skill.element, 0) + 1
		counts[skill.element] = count
		if count > highest:
			highest = count
			affinity = skill.element
		elif count == highest:
			affinity = "neutral"
	return affinity


func get_stat_total() -> int:
	return offense + defense + speed
