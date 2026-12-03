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
