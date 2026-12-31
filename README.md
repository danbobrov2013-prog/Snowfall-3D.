# Snowfall 3D

A stylized third-person winter exploration prototype for Android, built with Unity.

## Stage 1 — playable winter prototype

- Landscape Android orientation.
- Third-person snow explorer with keyboard support in the Unity Editor.
- On-screen virtual joystick and jump button for touch devices.
- Procedurally created snowy clearing, pine forest, distant mountains, frozen pond and a warm cabin.
- Real-time falling snow particles.
- Five glowing, rotating ice crystals to collect.
- Cabin lantern lights up when all five crystals are collected.
- Main menu and mobile HUD generated at runtime.

## Open the project

1. Install Unity Hub and Unity Editor version 2022.3.62f1 with the Android Build Support module.
2. Open this repository as a Unity project.
3. On first Editor load, the setup script creates the Main scene, adds it to Build Settings and configures landscape Android settings.
4. Press Play to test with WASD / arrow keys and Space.
5. To create an Android package, switch the active build target to Android and use Build Settings.

The repository contains the Unity source project, not a prebuilt APK. A Unity Editor installation with Android Build Support is required to compile an APK/AAB.

## Project structure

- Assets/Scripts — runtime world, player, camera and touch controls.
- Assets/Editor — first-open project and scene setup.
- Packages/manifest.json — built-in Unity module dependencies.
- ProjectSettings — Unity editor version.

## Next development stage

Next: add sound design, character animation, a larger explorable map, settings and graphics presets, then profile performance on a real Android device.
