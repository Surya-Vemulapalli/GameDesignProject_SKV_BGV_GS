# Pristine the Game
This is a Godot-based RPG game that is currently in development. The game features a variety of characters including monsters, NPCs, and player-controlled characters. The game is designed to provide an immersive experience with a rich storyline and engaging gameplay mechanics.

## External Resources
When being asked by the user to integrate an external resource (e.g. a third-party font, but not a soundtrack with no provided source), the agent must document the source of the resource and provide a link to the original source in RESOURCES.md. This ensures that proper credit is given to the creators of the resource and allows users to access the original content if they wish.

## Technical and Organization Requirements
Use Godot 4.x.
Use GDScript.
Use Godot's normal scene/node architecture.
Prefer simple solutions appropriate for a small game.
Do not add external plugins or dependencies without permission.
Do not modify files inside the .godot/ directory.
Do not use curly quotes in dialogue or other on-screen text.
### Audio Importing
All music for backgrounds of scenes should loop by default
For looping MP3 music, enable `loop=true` in the audio file's Godot import settings (Inspector > Import tab), then click **Reimport**. Godot writes this setting to the adjacent `.mp3.import` file; the scene's `AudioStreamPlayer` should then reference the imported stream. Do not assume MP3 streams loop by default.
### Battles
Every battle (story fights like Jorgan's, random encounters, retries) must open with the team's pixel-shatter battle transition (`scripts/battle/pixel_shatter_transition.gd`). Start battles with `GameState.start_battle()` (or `GameState.retry_battle()`), which plays the transition; do not switch to `Battle.tscn` with `change_scene_to_file` directly.
### Project Structure
scenes/ — All Godot scene files (.tscn) should be stored here.
assets/ — All game assets (except the game icon) should be stored here, including images, sprites, sound effects, music, and fonts.
scripts/ — All GDScript files (.gd) should be stored here.
Do not place scenes, assets, or scripts in the project root unless there is a specific reason to do so.

The project.godot file should remain in the project root.

## Development Guidelines
When making changes:

Inspect the existing project before modifying it.
Preserve existing behavior unless the requested change requires modifying it.
Make the smallest reasonable change that accomplishes the requested task.
Avoid unrelated refactoring without permission.
Prefer readable code over clever code.
Expose gameplay values in the Inspector when they are likely to need playtesting and tuning.
Do not add features that were not requested.
Follow the project's directory structure when creating new files.

## Important Design Principle
Do not make game-design decisions unless specifically asked.

If a requested feature requires an unspecified design decision, identify the decision and ask for guidance rather than inventing substantial new gameplay.

Implementation should support the intended design, not determine it.

## Gameplay
The mechanics below are the intended design, like the Story section.

You can find loot in rusted boxes that can give healing items, equippable items, or could be an enemy.

Sewer enemies: sewer bat, sewer rat, sludge snake, looties.

There is no inventory or leveling up.

Flinch: a battle effect that leaves the afflicted target unable to move. It only lasts for the turn it is inflicted, and only works if the target has not acted yet that turn (it is hit by a move that can cause flinching before its own move).

## Story
The story below is the intended design. Use its characters, locations, and events when building scenes, dialogue, and fights. "You" and Kelly are used interchangeably: the player character is Kelly.

### Chapter 1 (partial)
First scene: He wakes up from a bed, then he wakes up his wife. He interacts with his kids and his wife. He also interacts with his pet dragon Elementa. Then after he talks to all 4 of them and goes around the house, the wife will call you to do the task. Helping your wife buy items (the seeds) for the farm.

First fight: Random human harassing the slime man selling the seeds. The person pulls out a weapon and threatens not only the sales slime, but also Kelly. Kelly then fights the person and defeats them.

Then, after he gets the task done, he goes back home and gives his wife the seeds. She then plants the seeds in the garden area, and (this is where the instructions for growing the crops will be). Kelly takes the kids to school, and then proceeds to head to the bar with his wife. Then, there are some people who are friends with the guy you defeated who want to take revenge against you, so it leads to you getting into a fight in the bar against them. After the battle, your wife gets mad at you for picking a fight against them in a public place. Even after they are defeated, they don't relent and threaten to kill your wife, but one of the regulars who likes to go by the name Torchy (a bullperson) decides to step in and burns them away and sends them afar. He turns out to be one of Kelly's friends during the war. The bar knew what happened at the market area and was forgiving to Kelly, especially since he was rich enough to cover any potential damages that could happen.

Then, on the way to pick up the kids from school, they see an explosion in the direction they are heading. They are worried. They then speed their car to the school and send a signal to Elementa. They see the situation around the area, and they see that no one is hurt, but their kids are missing. Kelly sees a note saying, "If you want to see your kids, go to the sewers and find them". So you decide to figure out what happened to them while your wife goes to the bar for protection.

You figure that this is mostly a trap to try to kill you, so you ask Torchy and Elementa to join you through the sewers. (This is the first area that has random encounters).

You see the leader of the group who tried to attack you multiple times. Turns out, he was also a military vet (Jorgan) who got dishonorably discharged because you ratted him out to the general of the army for spying on people.  He will send a group of 6 goons to attack you first, then he will team up with 3 henchmen and attack you directly (Your party vs. him and his 3 henchmen). 

After you defeat him, he says that his kids are being blocked off by a science experiment that he was working on, which was a project that was scrapped by the military. This would create a conglomerate animal that would fuse with each other and would cause a hive mind. After testing it, they realized that this was way too powerful and decided to scrap the plans altogether. You ratted him out before he even had the chance to leak this project. He decided to make one himself. 

You then go to the deepest part of the sewers and find your kids; you are about to leave with them, but then suddenly you see some sewer rats, but they are a different color than normal, and they seem to be forming into one giant blob. Then the boss fight ensues. The issue is that most attacks get easily blocked by the blob, but the blob can’t do much damage in return. You would have to pierce through their defenses.

### Chapter 2 (Meeting the squad)
There’s missing goods in other people’s farms and stores

They’ve been going in a certain path and your house is next and you do have a farm

You camp out and see an owl (Crystowl) and hedgehog (Bramble) working together to steal things

The rest of the chapter is a chase where you try to catch the owl and hedgehog and you fight enemies on the way

When you catch them, you find this abusive old guy beating them who is their owner and has been making them go around and steal things for him (because he is fat and lazy but he is really strong)

You defeat him with the hedgehog and owl on your side

Final Boss of Chapter 2 P1: Fat Dude (No elemental powers)
Area: Fat Dude’s basement

P2:
Make it so you meet the bullman, lizardman, and slimeman here (in three separate encounters) (You already meet the Bullman (Torchy))
Idea: There is a group of criminals causing trouble in town and you find the three race party members through this
You fight a poisoned criminal part of a criminal group and find the slimeman is responsible for poisoning them, he/she tells you about what they are doing
You find their base and its on fire, the bullman being responsible for it because he’s pissed and you fight some criminals with him
The lizardman is with the criminals and is brainwashed by the boss, the leader of the criminal group, and when you convince him how terrible they are and he joins your side

Final boss of Chapter 2 P2: Unnamed Criminal Group leader (Electricity user)
Area: Their burning base

At the end of Chapter 2 P2, both of Kelly's kids fade away.

### Chapter 3
The sky becomes more pink at the beginning of Chapter 3. Kelly's kids faded away at the end of Chapter 2. Turns out, they are not the only people who faded away, many other people have faded away. In the beginning of Chapter 3, Kelly and Dahlia go to the town hall and meet with the other parents whose children also disappeared in that moment. There is a town council meeting where we discuss how to figure out what is causing this. So you and the squad all go to investigate. Dahlia stays at the town hall.

North of the outskirts there is a fork in the road with five roads: the jungle, the desert, the canyon, the swamp, and the snowy mountain. The player can explore them in any order. There, you will see a gap in each of them where you will investigate. Inside, there is a boss in each.

At the fork there is a sign-post where you can swap party members around (Kelly is always in the party; all six companions, Elementa, Torchy, Crystowl, Bramble, Laminar and Oozui, are available). In each area, the scene before the boss fight has a teleport point that takes you back to the fork; once you have reached an area's teleport point, the fork's teleport point can also take you back there.

Jungle boss: Lightning tapir
Desert boss: Aquatic Scarab
Canyon boss: Fiery Moth
Swamp boss: Radioactive Fish
Mountain Boss: Cryogenic Vulture

You collect 5 treasures, one from each boss.

Then when you go back to Remi Town, most of the town has disappeared: only Kelly's house is left (even its fence is gone), and there are holes and glowing magenta cracks in the ground. Everyone died and there is a pile of magenta mist where the town is. Dahlia is still in the house, grieving; after Kelly talks to her, she fades away too. When Kelly steps out of the house, he enters the null realm, and that is when the ominous message appears: "ONCE YOU GO IN, YOU CAN NEVER COME BACK". You enter in with your squad, who walk with you there. They, along with you, are the only ones left. You traverse through this area known as the null realm. There the enemies are incredibly strong. Its random encounters are corrupted versions of earlier enemies (Corrupted Sewer Bat, Corrupted Sewer Rat, Corrupted Varkle), covered in corruption patches.

There is a mini-boss in the middle:

Nightmare Dragon

The null realm is eight scenes of floating, cracked islands with pink crystals, joined by portals. The Nightmare Dragon has its own arena between the fourth and fifth scenes, blocking the bridge onward until it is beaten.

There you will find the cause of all of this. A mysterious creature that looks like a brain, but it seems to be equipped with military grade artillery. All of its attacks have a doubled chance to flinch Kelly.

Final boss: Cortexa
Cortexa has an attack called Short Circuit, which can cause flinching (10%). Because Cortexa's attacks have a doubled chance to flinch Kelly, Short Circuit's flinch chance is 20% against Kelly and 10% against everyone else.
Cortexa's art (assets/images/Cortexa piskel): the first frame, the plain brain, is its overworld sprite; the other five frames are its forms in battle, one per phase of the fight.

Then after you defeat the boss, the whole squad (all six companions, not just the battle party) is out with Kelly and celebrates. Then you see a bright colored door, and you and the party think they are going back to their fixed world, however, as they reach the door they all start fading away and everyone but Kelly turns to dust. Then Kelly is confronted with an ominous voice. The voice reveals the truth about this entire world, that none of this was real. This was all a dream he was having, and the reason why the dream is ending is that the real Kelly is right about to pass away and this entire dream sequence was happening as he was slowly dying from his wounds in battle. His friend wasn't the one who died in battle, he did. Jorgan betrayed the army and was the one who killed Kelly. The world itself then fades away, and then Kelly is fading away; the voice says to Kelly right when he is about to fade away "Goodbye Kelly". And there is a The End screen with Kelly's dead body.

## Battle System Integration
Before creating or modifying encounters, read [docs/BATTLE_SYSTEM.md](docs/BATTLE_SYSTEM.md). It documents the shared scene and GameState handoff, party/enemy resources, sprite frame mappings, skill authoring, transitions, tests, and current limitations. Reuse this system rather than duplicating battle logic.
