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
### Audio Importing
All music for backgrounds of scenes should loop by default
For looping MP3 music, enable `loop=true` in the audio file's Godot import settings (Inspector > Import tab), then click **Reimport**. Godot writes this setting to the adjacent `.mp3.import` file; the scene's `AudioStreamPlayer` should then reference the imported stream. Do not assume MP3 streams loop by default.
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

## Story
The story below is the intended design. Use its characters, locations, and events when building scenes, dialogue, and fights. "You" and Kelly are used interchangeably: the player character is Kelly.

### Chapter 1 (partial)
First scene: He wakes up from a bed, then he wakes up his wife. He interacts with his kids and his wife. He also interacts with his pet dragon Elementa. Then after he talks to all 4 of them and goes around the house, the wife will call you to do the task. Helping your wife buy items (the seeds) for the farm.

First fight: Random human harassing the slime man selling the seeds. The person pulls out a weapon and threatens not only the sales slime, but also Kelly. Kelly then fights the person and defeats them.

Then, after he gets the task done, he goes back home and gives his wife the seeds. She then plants the seeds in the garden area, and (this is where the instructions for growing the crops will be). Kelly takes the kids to school, and then proceeds to head to the bar with his wife. Then, there are some people who are friends with the guy you defeated who want to take revenge against you, so it leads to you getting into a fight in the bar against them. After the battle, your wife gets mad at you for picking a fight against them in a public place. Even after they are defeated, they don't relent and threaten to kill your wife, but one of the regulars who likes to go by the name Torchy (a bullperson) decides to step in and burns them away and sends them afar. He turns out to be one of Kelly's friends during the war. The bar knew what happened at the market area and was forgiving to Kelly, especially since he was rich enough to cover any potential damages that could happen.

Then, on the way to pick up the kids from school, they see an explosion in the direction they are heading. They are worried. They then speed their car to the school and send a signal to Elementa. They see the situation around the area, and they see that no one is hurt, but their kids are missing. Kelly sees a note saying, "If you want to see your kids, go to the sewers and find them". So you decide to figure out what happened to them while your wife goes to the bar for protection.

You figure that this is mostly a trap to try to kill you, so you ask Torchy and Elementa to join you through the sewers. (This is the first area that has random encounters).
## Battle System Integration
Before creating or modifying encounters, read [docs/BATTLE_SYSTEM.md](docs/BATTLE_SYSTEM.md). It documents the shared scene and GameState handoff, party/enemy resources, sprite frame mappings, skill authoring, transitions, tests, and current limitations. Reuse this system rather than duplicating battle logic.
