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

## Start a story encounter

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

`start_battle()` records the current scene path and starts the transition. Its optional third argument, `members: Array[FighterStats]`, sets the party for this encounter only; an empty array uses `GameState.party`. Supply a nonempty enemy array. Repeated enemy resources are safe: each gets its own Battler, with letter suffixes for duplicate names.

Kelly must be included in every story party. Maximum active party is four; this design rule is the caller's responsibility. The battle currently truncates excess members and warns; it does not enforce Kelly's presence or chapter unlocks. Available definitions: `kelly`, `elementa`, `torchy`, `laminar`, `oozui`, `crystowl`, `bramble`. The chapter-one final boss party is Kelly, Elementa, Torchy.

## Automatic pixel-shatter transition

`GameState.start_battle()` captures the player's return position, stops player movement, fades the active scene or shared music player, and runs pixel shatter before entering Battle. All story encounters should call this shared entry point; do not manually change to Battle or add a second transition. It works with scenes that have no music. Retry uses the same transition while retaining the encounter snapshot. Headless automated runs skip the graphical capture only.

The standalone BattleTransitionDemo still demonstrates its own mock overworld handoff. F6 directly on Battle starts in battle without an outgoing scene to transition from.

The sewer now uses main's six rooms (`Sewer.tscn` through `Sewer6.tscn`), platforms, gravity-based movement, and ladder links. `sewer_encounters.gd` chooses an interval of 8-32 grounded walking steps (32 pixels per step), resetting on room entry and battle return. Standing still, falling, and cutscenes do not count. The enemy pool and party remain Inspector-configurable. The story-side manhole gate still requires both companions to have been recruited.

## Choose enemies and make test scenes

Use existing definitions under `assets/battle/enemies/`:

- `jorgan_market` and `jorgan_sewers`: same character identity, different encounter stats; each uses Veteran's Strike, Intimidate, Hold Formation.
- `sewer_rat`: Gnaw, Frenzied Bite; 8 MP.
- `lootie`: Snap Shut, Lock Tight.
- `sludge_snake`: Venom Fang, Sludge Spit.
- `sewer_bat`: Dive Bite, Disorienting Screech.
- `bar_thug`, `jorgan_goon`, `jorgan_henchman`: two skills each. The Jungle, Desert, Canyon and Mountain Beasts retain their `*_placeholder` IDs. Swamp Beast uses `swamp_beast`, while `swamp_placeholder` remains Swamp Frog. These six enemies are outside the current random encounter pools. Harold, the criminal leader and each biome boss have four skills and infinite MP. Nightmare Dragon has five skills. Cortexa retains its six cumulative moves.
- `rat_conglomerate`: 1500 HP, infinite MP, 110 offense, 130 defense, 60 speed; four existing skills.

For a fixed F6 test, inherit Battle.tscn and set `preview_party` and `default_enemies` in the Inspector. For a random F6 test, set `random_enemy_pool`; the controller makes exactly two independent picks. An explicit `GameState.pending_enemies` encounter takes precedence over the random pool and defaults. Real overworld triggers should select foes and pass that explicit array. For step-triggered fights, pass true as the fifth argument to start_battle() to mark a random encounter.

Use `is_boss` deliberately: any enemy with it enables boss music, outward-moving particles, large portrait layout, and disables retreat. Otherwise the battle uses normal music and a randomly chosen particle travel direction. Jorgan is not flagged as a chapter boss. An enemy's `battle_music` (if set) replaces the normal or boss music for any battle it is in; the five Chapter 3 biome bosses use `Pristine_Biome_Boss.mp3`. `allow_run=false` disables retreat without changing normal music/backgrounds.

Both sides use `battle_formation.gd`: three members form a triangle, four form a square, and larger enemy groups use three columns. Each card includes the sprite, full name, HP, MP, and status.

## Sprites and defeat behavior

Set `battle_flip_h=true` for right-facing source art (such as the default male henchman) so enemies face the party on the left. Already left-facing enemies keep the default false. This affects battle portraits only.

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

Chapter 2 and later use the sheets and SpriteFrames in `assets/sprites/chapter2_plus/`. Standard enemies loop all frames except the final defeat pose. The directional human sheets use left-facing battle poses. Bramble uses four frames per facing in down, right, left, up order and the first right-facing frame in battle. Cortexa uses `idle`, then `phase_2` through `phase_5` (four frames each). Its non-looping `death` animation plays frames 21-24 before hiding. The existing HP thresholds and cumulative skill unlocks remain in effect.

## Skills and mechanics

Defend restores up to `defend_mp_restore` MP on execution, capped at maximum MP. Edit the amount on the Battle scene root. A gold outline marks the party member choosing an action. Skill descriptions use the smaller HUD font and wrap without scrolling.

Create Skill `.tres` resources in `assets/battle/skills/` and assign them to the fighter's `skills` array. Prefer Inspector editing with the Skill script attached. The default free Attack is created by the controller; do not add it to skills.

- `kind`: DAMAGE, HEAL, UTILITY. `target`: ENEMY, ALLY, SELF, relative to the acting side. `all_targets` affects every living eligible target.
- `mp_cost`, `power`, `heal_amount`, `defense_ignore` control cost/damage/healing. Defense ignore is a fraction, e.g. 0.25.
- `effect`, `effect_strength`, `effect_turns` describe a status. Existing effects include offense/defense up/down, speed down, poison, shield, charge, counter, and fortify. Opposite effects cancel: gaining offense/defense up while the matching down is active (or the reverse) removes both (`Battler.OPPOSITES`). `flinch` (with `effect_chance`) makes a target that has not acted yet this round lose its action that round; it never shows as a status. A fighter's `flinch_kelly_multiplier` multiplies its flinch chance against Kelly (Cortexa: 2). Consult Battler.apply_effect before adding a new effect. `effect_chance` (0-1, default 1) rolls once per target, or once per use with `effect_on_self`, which puts the effect on the user instead of the targets (e.g. Varkle's Sharp Claw).
- `element` selects neutral/fire/water/ice/electric/poison presentation. Direct damage follows fire → ice → poison → electric → water → fire. Each arrow deals 1.5× against the target's `defense_element`, the reverse deals 0.5×, and all other pairs deal 1×. Both sides use the most common element across skills and form skills, excluding heals and neutral moves. Ties (including Elementa) and empty lists stay neutral.
- `animation_style` selects choreography in BattleEffects. Add a matching branch for new bespoke animations. Basic Attack alone uses `basic_attack` and Boom; neutral skills use Neutral; healing uses Heal. Stat arrows follow supported stat changes. Boom is also intentionally retained in the game-over transition.

Base damage is `max(ceil(effective_offense * power - effective_defense * (1 - defense_ignore) * 0.5), 1)`. Multiply by the matchup multiplier and round up before variance. Each target independently rolls an integer between ceil(90% of base) and floor(110% of base). Charge and guard effects then apply during resolution. `damage_variance` is Inspector-tunable; 0 gives deterministic tests. Healing and poison ticks remain fixed. Skills spend MP once even when hitting multiple targets. Infinite MP bypasses costs without requiring a huge MP value.

Boss forms: a fighter with `form_textures` changes form as it loses HP, one equal share of max HP per form; the battle swaps its picture and says it changes form. `form_skills[i]` is the move form i brings, and earlier forms' moves stay available (`Battler.usable_skills()`). Cortexa uses this.

All living party members choose actions before resolution; actions execute in speed order. Z/controller A confirms; X/controller B backs out, including to the previous member at the command menu. Enemy AI randomly selects affordable skills, falling back to Attack when none are affordable. It does not intelligently avoid redundant buffs or prioritize tactical combinations.

## Return flow and limitations

Victory or successful retreat loads `GameState.return_scene`. This reloads the scene. `start_battle()` captures the player position/facing; player scenes restore them through `GameState.place_returning_player()`. Story flags/values live in GameState and are saved by SaveManager. For story encounters, pass an optional fourth `victory_flag` argument to `start_battle()`. The battle sets it only after all enemies are defeated; retry retains it, and reset/clear_retry removes it. Scene controllers resume progression from these saved flags. Battle HP/MP are fresh per encounter, not persisted back to FighterStats.

A party wipe opens GameOver. Try Again restarts scripted battles with full resources. For random encounters it reloads the same room at the entrance used, with a fresh step counter and no immediate battle. Do not overwrite the retry snapshot while a battle is in progress.

Summons, waves, mid-battle roster swaps, inventory items, and automated story progression require additional implementation. Existing target controls and layout must be checked for each planned formation.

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

## Bar-team handoff and school sequence

The merged `bar_scene.gd` now starts its two-thug encounter through `GameState.start_battle()` with `bar_battle_won` as the victory flag. Its aftermath sets `GameState.set_flag("bar_fight_won")` before the player leaves for `res://scenes/Overworld.tscn`. For other callers, use `SceneDoor._pending_spawn = "FromBar"` and `_pending_facing = "down"` if changing scenes directly. Do not set this flag merely because a fight was started.

`Chapter1Town` in Overworld then runs the explosion, fade-to-black travel, school investigation, note, and recruitment. `bar_invited` is set only after Dahlia's post-planting lunch conversation. The bar entrance requires that invitation and closes to the player after `bar_fight_won`. The school and decorative houses have collision but no enterable doors. The school note sets `school_note_read`; talking to both companions outside the bar sets `recruited_torchy`, `recruited_elementa`, and finally `sewer_party_ready`. Both the manhole prompt and its Yes action enforce this final flag.

Run `scenes/PostBarStoryTest.tscn` with F6 for the full sequence starting just after leaving the bar. This test deliberately resets **in-memory** story state and seeds the earlier milestones; it does not write a save file. Advance dialogue with Z/A, approach the note to read it, then talk to both companions outside the bar and enter the east-side manhole. Normal play does not automatically seed the bar-victory flag.

## Story guidance and visible companions

`StoryGuidance` shows bobbing dialogue-font GO HERE markers for active story destinations only. It hides them on reaching the destination and clears obsolete markers when the story stage changes. The post-bar stages point to the note, each unrecruited companion, then the manhole. `PartyFollowers` creates non-colliding visual companions after the recruitment flags are set, follows Kelly's recent path, and rebuilds them on scene changes; it does not add extra combatants or change battle party limits.

## Chapter-one sewer story

`sewer_story.gd` is attached to level 3 (`stage = "jorgan"`) and level 6 (`stage = "rescue"`). Level 3 runs Jorgan plus three henchmen, with normal battle music and no retreat. There is no preceding goon battle. Henchmen use the existing default green male sprite. Flags are `jorgan_sewer_won` and `jorgan_sewer_explained`; its downward ladder requires the last flag. Level 6 has no random encounters and uses main's `Kids` sprites and `StoryMarkers` for rescue placement. It shows the children and three tinted rats, plays the squeaks and merge animation, and starts the existing Rat Conglomerate boss with Kelly, Elementa, and Torchy. `rat_conglomerate_won` leads to `Chapter1Ending.tscn`, the homecoming dialogue, and the `CHAPTER 1 END` card; `chapter1_complete` records completion.

Run `scripts/tests/sewer_story_test.gd` for progression, formation, follower-facing, and ending checks. The test advances dialogue and simulates victory through the shared result method; it does not play full battles or establish combat balance. Run battle rule tests separately. Recruited Elementa is removed from the farm by `Chapter1Intro.has_left()`. Sewer followers use horizontal animation even when their path changes height.

### Finale F6 previews

- `scenes/SewerBottomTest.tscn`: starts the recruited trio at level 6's normal `FromAbove` entrance from level 5. Walk right, advance dialogue with Z/A, watch the rats merge, then fight the boss normally. Winning continues into the homecoming.
- `scenes/AfterRatConglomerateTest.tscn`: skips the fight and starts the actual post-victory fade from the sewer to the house, family dialogue, and chapter-end card.

Both entry points reset and seed in-memory progress only; they do not write saves. They load the real sewer scene, so battle returns and retries do not rerun the test setup.

## Chapter flow and safe checkpoints

Market victory uses `market_battle_won` before the burglar's exit and seed reward. The vendor cannot begin this fight before the family's seed errand. The bar uses `bar_battle_won`, then Dahlia's scolding and Torchy's intervention, then `bar_fight_won` to trigger the school sequence on exit. The bar locks movement until its sequence finishes. The final rescue waits for Kelly **and both recruited followers** to reach the children's floor height.

Pause is disabled in the shared battle controller, including inherited test battles. Saving is additionally disabled when no controllable player is present, during dialogue/cutscenes, and during the chapter ending. New games and loads clear transient battle/door state, preserving only the loaded story flags. The ending scene is the endpoint of this chapter.

`chapter1_connections_test.gd` exercises family conversations, market victory/reward, planting, lunch, the bar fight/aftermath, and the automatic school handoff. `post_bar_story_test.gd` covers investigation/recruitment/manhole gating. `sewer_walkthrough_test.gd` physically walks all six rooms and verifies the full-party landing trigger (random encounters disabled only inside this traversal test). `sewer_story_test.gd` covers Jorgan, transformation, victory handoff, and the homecoming. Battle wins in story tests are simulated through the victory API; these checks do not establish difficulty balance.
