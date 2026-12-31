# Snowfall 3D — Godot 4 edition

This folder contains the first playable prototype migrated from the Unity project.

## Project files
- `project.godot` — Godot project settings.
- `Main.tscn` — main scene.
- `scripts/main.gd` — procedural 3D world, player movement, touch camera, mobile jump button, snow, cabin and collectible crystals.

## Open
Open this folder in Godot 4.3 or newer and run the project (F6/F5).

## Controls
- Android: drag on the left half of the screen to move; drag on the right half to rotate the camera; use the Jump button.
- Keyboard: WASD to move, Space to jump; drag with touch to rotate the camera.

The project currently uses generated primitive meshes, so no external asset downloads are required.
Android APK export and automated CI are the next setup step. The Unity project remains in the repository unchanged as a backup.
