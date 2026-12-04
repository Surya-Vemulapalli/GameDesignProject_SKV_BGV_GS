# Battle integration guide for coding agents

Read this before implementing encounters. Reuse the shared battle scene and Resource definitions; do not copy the battle controller to build each fight. Follow root AGENTS.md. Do not invent new stats, skills, party availability, elemental matchups, or story consequences without the user's approval.

## Entry points and ownership

- `scenes/Battle.tscn`: shared battle UI/controller; F6 previews Kelly, Elementa, Torchy versus Rat Conglomerate.
- `scenes/SewerBattleTest.tscn`: inherited scene; F6 selects two sewer creatures independently, so duplicates are possible.
- `scenes/BattleTransitionDemo.tscn`: mock sewer overworld, looping sewer music, and pixel-shatter into the randomized sewer test.
- `scripts/game_state.gd`: GameState autoload; party, encounter handoff, return scene, and retry snapshot.
- `scripts/battle/fighter_stats.gd`: FighterStats Resource, shared immutable combat definitions.
- `scripts/battle/battler.gd`: per-encounter HP, MP, effects, and combat UI references. Never store current HP in shared FighterStats resources.
- `scripts/battle/skill.gd`: Skill Resource; skill data lives in `assets/battle/skills/`.
- `scripts/battle/battle.gd`: command planning, target selection, resolution, AI, and UI.
- `scripts/battle/battle_effects.gd`: skill animation choreography; presentation does not calculate damage.

## Start a story encounter without a transition

Call from the current overworld scene. Set the active party explicitly: GameState initially contains a prototype hero, not the story roster.

```gdscript
func encounter_jorgan() -> void:
    GameState.party.assign([
        preload("res://assets/battle/characters/kelly.tres"),
        preload("res://assets/battle/characters/elementa.tres"),
        preload("res://assets/battle/characters/torchy.tres"),
    ])
    var foes: Array[FighterStats] = [
        preload("res://assets/battle/enemies/jorgan_sewers.tres"),
        preload("res://assets/battle/enemies/jorgan_henchman.tres"),
        preload("res://assets/battle/enemies/jorgan_henchman.tres"),
        preload("res://assets/battle/enemies/jorgan_henchman.tres"),
    ]
    GameState.start_battle(foes, false) # Explicitly disable retreat for this example.
```

`start_battle()` records the current scene path and changes scenes immediately. Its optional third argument, `members: Array[FighterStats]`, sets the party for this encounter only; an empty array uses `GameState.party`. Supply a nonempty enemy array. Repeated enemy resources are safe: each gets its own Battler, with letter suffixes for duplicate names.

Kelly must be included in every story party. Maximum active party is four; this design rule is the caller's responsibility. The battle currently truncates excess members and warns; it does not enforce Kelly's presence or chapter unlocks. Available definitions: `kelly`, `elementa`, `torchy`, `laminar`, `oozui`, `cristowl`, `bramble`. The chapter-one final boss party is Kelly, Elementa, Torchy.

## Start with pixel shatter

Do not call `start_battle()` first: it would immediately remove the overworld. Prepare its handoff fields, then use the root-owned transition instead. This direct handoff bypasses the position capture in `start_battle()`; integrate position restoration explicitly when using it in a real overworld. The caller must prevent duplicate encounter triggers.

```gdscript
const SHATTER = preload("res://scripts/battle/pixel_shatter_transition.gd")
var entering_battle := false

func enter_with_shatter(foes: Array[FighterStats]) -> void:
    if entering_battle or foes.is_empty():
        return
    entering_battle = true
    # Set GameState.party to the intended story party before this call.
    GameState.pending_party.clear()
    GameState.pending_enemies.assign(foes)
    GameState.can_run = true
    GameState.return_scene = scene_file_path
    var transition = SHATTER.new()
    get_tree().root.add_child(transition)
    transition.play(GameState.BATTLE_SCENE, $SewerMusic)
```

Pass the actual playing overworld AudioStreamPlayer, not null. Shatter captures the rendered viewport, briefly brightens it, fades/stops that music, changes scenes, and scatters the captured tiles over the battle. Battle music starts when Battle enters the tree. This requires rendering; use a graphical Godot run to test it. The overlay blocks input and frees itself afterward. The demo remains separate; normal `start_battle()` calls do not automatically shatter.

## Choose enemies and make test scenes

Use existing definitions under `assets/battle/enemies/`:

- `jorgan_market` and `jorgan_sewers`: same character identity, different encounter stats; each uses Veteran's Strike, Intimidate, Hold Formation.
- `sewer_rat`: Gnaw, Frenzied Bite; 8 MP.
- `lootie`: Snap Shut, Lock Tight.
- `sludge_snake`: Venom Fang, Sludge Spit.
- `sewer_bat`: Dive Bite, Disorienting Screech.
- `bar_thug`, `jorgan_goon`, `jorgan_henchman`: currently basic Attack only.
- `rat_conglomerate`: 1500 HP, infinite MP, 110 offense, 130 defense, 60 speed; four existing skills.

For a fixed F6 test, inherit Battle.tscn and set `preview_party` and `default_enemies` in the Inspector. For a random F6 test, set `random_enemy_pool`; the controller makes exactly two independent picks. An explicit `GameState.pending_enemies` encounter takes precedence over the random pool and defaults. Real overworld triggers should select foes and pass that explicit array. Retry preserves the selected foes rather than rerolling them.

Use `is_boss` deliberately: any enemy with it enables boss music, outward-moving particles, large portrait layout, and disables retreat. Otherwise the battle uses normal music and a randomly chosen particle travel direction. Jorgan is not flagged as a chapter boss. `allow_run=false` disables retreat without changing normal music/backgrounds.

There is no responsive multi-row enemy layout yet. Preview large groups such as six goons and adjust the shared layout if necessary; do not assume they fit simply because the array accepts them.

## Sprites and defeat behavior

FighterStats can reference a static `texture` or `animations: SpriteFrames`; animations take precedence. Frame order, FPS, and looping are in `assets/battle/enemies/*_frames.tres`, referencing extracted PNGs under `assets/sprites/battle/<enemy>/`. Original GIFs remain under `assets/sprites/`. Editing a GIF alone does not update the extracted battle frames.

Zero-based source frame mapping:

| Enemy | idle | death | After death |
| --- | --- | --- | --- |
| Jorgan (Troublemaker.gif) | 4 only | 5 | Retain frame |
| Sewer Rat | Loop 0, 1 | 2 | Retain frame |
| Lootie | Loop 1, 2 | 3 | Retain frame |
| Sludge Snake | Loop 0, 1 | 2 | Retain frame |
| Sewer Bat | Loop 0, 1 | 2 | Retain frame |
| Rat Conglomerate | Loop 0–3 | Play 4–8 once | Hide |

Name animations exactly `idle` and `death`. Death must not loop: the controller awaits `animation_finished`. `hide_on_defeat=false` keeps the final frame visible; default true hides it. Normal animated portraits fit a 140-pixel box; bosses fit 300 pixels, preserving aspect ratio. Party members currently use static PNGs; at 0 HP their portraits darken instead of disappearing.

## Skills and mechanics

Create Skill `.tres` resources in `assets/battle/skills/` and assign them to the fighter's `skills` array. Prefer Inspector editing with the Skill script attached. The default free Attack is created by the controller; do not add it to skills.

- `kind`: DAMAGE, HEAL, UTILITY. `target`: ENEMY, ALLY, SELF, relative to the acting side. `all_targets` affects every living eligible target.
- `mp_cost`, `power`, `heal_amount`, `defense_ignore` control cost/damage/healing. Defense ignore is a fraction, e.g. 0.25.
- `effect`, `effect_strength`, `effect_turns` describe a status. Existing effects include offense/defense up/down, speed down, poison, shield, charge, counter, and fortify. Consult Battler.apply_effect before adding a new effect.
- `element` selects neutral/fire/water/ice/electric/poison presentation. Weakness/resistance multipliers are NOT implemented.
- `animation_style` selects choreography in BattleEffects. Add a matching branch for new bespoke animations. Basic Attack alone uses `basic_attack` and Boom; neutral skills use Neutral; healing uses Heal. Stat arrows follow supported stat changes. Boom is also intentionally retained in the game-over transition.

Base damage is `max(ceil(effective_offense * power - effective_defense * (1 - defense_ignore) * 0.5), 1)`. Each target independently rolls an integer between ceil(90% of base) and floor(110% of base). Charge and guard effects then apply during resolution. `damage_variance` is Inspector-tunable; 0 gives deterministic tests. Healing and poison ticks remain fixed. Skills spend MP once even when hitting multiple targets. Infinite MP bypasses costs without requiring a huge MP value.

All living party members choose actions before resolution; actions execute in speed order. Z/controller A confirms; X/controller B backs out, including to the previous member at the command menu. Enemy AI randomly selects affordable skills, falling back to Attack when none are affordable. It does not intelligently avoid redundant buffs or prioritize tactical combinations.

## Return flow and limitations

Victory or successful retreat loads `GameState.return_scene`. This reloads the scene. `start_battle()` captures the player position/facing; player scenes restore them through `GameState.place_returning_player()`. Story flags/values live in GameState and are saved by SaveManager. Enemy removal and battle results still require explicit story integration. Implement approved persistent overworld/story state before relying on this for progression. There is no battle-result callback/reward API yet. Battle HP/MP are fresh per encounter, not persisted back to FighterStats.

A party wipe opens GameOver; retry reconstructs the same party/enemy definitions with full resources. It does not reroll a random encounter. Do not overwrite the retry snapshot while a battle is in progress.

Summons, waves, mid-battle roster swaps, boss phases, inventory items, elemental matchups, and automated story progression require additional implementation. Existing target controls and layout must be checked for each planned formation.

## Validation and maintenance

Use Godot 4.x. Do not edit `.godot/`. For automated import/runtime checks, copy the project to a temporary location and run Godot there. Copy back new adjacent `.import` or `.uid` metadata when needed, never generated `.godot` caches. Music MP3 imports must retain `loop=true`.

Relevant commands (replace `godot` with your Godot executable and run against the temporary copy):

```sh
godot --headless --path /path/to/temp/project --editor --import --quit
godot --headless --path /path/to/temp/project --script res://scripts/tests/battle_rules_test.gd
godot --headless --path /path/to/temp/project --script res://scripts/tests/enemy_roster_test.gd
godot --headless --path /path/to/temp/project --script res://scripts/tests/battle_effects_test.gd
godot --headless --path /path/to/temp/project --script res://scripts/tests/round_planning_test.gd
```

Also run the planning-navigation, sound-effects, and game-over tests when touching those systems. Visually play the relevant F6 scene to check sprite sizes, long names, animation timing, music, and input. When adding named skills, update the animation coverage expectation; when approved stats change, update numeric test expectations. Preserve other agents' changes. Commit/push only when the user requests it.
