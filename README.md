# Snowfall 3D

A stylized third-person winter exploration game prototype for Android, built with Unity 2022.3.62f1.

## Current features

- Landscape Android orientation and a third-person winter explorer.
- Snowy clearing, low-poly pine forest, distant mountains, frozen pond and a warm cabin.
- Real-time snowfall particles with calm weather and changing snowstorms.
- Procedural winter wind ambience that grows stronger during storms.
- Procedural snow-crunch footsteps with a faster cadence while sprinting.
- Five glowing, animated ice crystals to find.
- Three optional glowing snowflakes unlock a polar-light beacon beside the cabin.
- Crystal and bonus snowflake progress is saved on the device and survives restarts.
- A lantern lights up when all five crystals have been found.
- Procedural walk cycle for the character.
- Mobile joystick, touch-drag camera look, jump button, live weather status and pause menu.
- Generated crystal and quest-complete sound effects with a mute toggle for all game audio.
- Cabin chimney with animated smoke, a warm flickering lantern and an opening/closing door.
- Cabin door can be operated with the on-screen interaction button or the E key while nearby.
- Quality preset toggle, saved between launches.

## Open the Unity project

1. Install Unity Hub and Unity Editor 2022.3.62f1 with Android Build Support (SDK, NDK and OpenJDK).
2. Open this repository as a Unity project.
3. On first Editor load, the setup script generates the Main scene, enables it in Build Settings and configures Android landscape settings.
4. Press Play to test with WASD / arrow keys and Space, or build to an Android device.

## Build and download an APK from GitHub

The repository includes the Android APK build workflow. It builds an ARM64 Android APK and uploads it as a downloadable GitHub Actions artifact.

One-time Unity Personal license setup is required for cloud builds. GameCI uses a Unity license file and the associated account credentials. Do not put these values into source files or commit them to the repository.

1. Activate Unity Personal in Unity Hub and obtain the Unity license ULF file.
2. Open this repository on GitHub, then go to Settings, Secrets and variables, Actions.
3. Add these repository secrets:
   - UNITY_LICENSE — the full contents of your ULF license file.
   - UNITY_EMAIL — the email for the Unity account.
   - UNITY_PASSWORD — the Unity account password.
4. Open the repository Actions tab.
5. Select Build Snowfall 3D Android APK, then press Run workflow. The workflow also starts automatically when commits are pushed to main.
6. When the workflow succeeds, open its run and download the Snowfall-3D-Android-APK artifact. The ZIP contains Snowfall3D.apk and its SHA-256 checksum.

The workflow can also be started by pushing a version tag beginning with v. APK artifacts are retained by GitHub for 30 days.

Important: this repository contains the Unity source project and the APK build workflow, not a prebuilt APK. The APK only becomes downloadable after a successful GitHub Actions run with valid Unity secrets. This project has not yet been compiled or device-tested.

## Stage 3 — exploration improvements

- Live compass points toward the nearest uncollected ice crystal and shows its distance.
- HUD crystal counter updates as the player explores.
- Toggleable sprint button for faster traversal on Android touchscreens.
- Existing progress, pause, sound and graphics settings remain available.

## Stage 4 — mobile camera and automated checks

- Added right-side touch-drag camera control with vertical angle limits; the left joystick and right camera area can be used together.
- Added a license-free GitHub Actions preflight that checks required Unity files, project version, package JSON and C# delimiter structure before the Android build job starts.
- Updated the workflow to run automatically on pushes to main and to report exactly which Unity secrets are missing.

## Stage 5 — dynamic winter weather

- Added a repeating calm-snowfall and snowstorm cycle.
- Snowfall density and wind strength increase smoothly as a storm approaches.
- Winter lighting, fog and distant visibility change with the weather.
- A weather label in the HUD reports calm snow, building wind or a strong snowstorm.
- Weather pauses and resumes together with the game pause menu.

## Stage 6 — reactive winter ambience and cleanup

- Added a generated, looping winter-wind ambience with no external audio asset dependency.
- Wind volume and pitch react to the storm intensity.
- The existing sound toggle mutes both wind ambience and crystal sound effects.
- Weather teardown now restores the previous fog, ambient lighting, sun intensity and camera background instead of leaving modified scene settings behind.
- Source validation continues to run before every Android build.

## Stage 7 — interactive winter cabin

- Added a visible chimney with soft procedural smoke.
- Added a warm lantern with subtle light flicker.
- Rebuilt the cabin door around a hinge so it opens and closes smoothly.
- The interaction button appears only when the explorer is close to the cabin; the E key also works in Editor testing.
- The cabin interaction is disabled while the game is in the menu or paused.

## Stage 8 — snow footsteps

- Added a generated snow-crunch footstep effect without external audio files.
- Footsteps play only while the explorer is moving on the ground.
- Sprinting changes the step cadence and increases the footstep intensity.
- Footsteps share the global sound mute setting.

## Stage 9 — bonus snowflake quest and aurora beacon

- Added three optional glowing snowflakes in remote parts of the forest.
- Bonus snowflakes have their own HUD counter and are saved between game sessions.
- The compass switches to the bonus objective after all five main crystals are collected.
- Finding all three bonus snowflakes unlocks a glowing aurora beacon and particles above the cabin.
- The reset-progress helper now clears both main and bonus collectible progress.
- Added source preflight coverage for the new collectible script.

## Stage 10 — stamina-based sprint

- Sprinting now consumes stamina while the player is moving.
- Stamina regenerates automatically while walking or standing still.
- The HUD displays the current stamina percentage and warns with a warm color when it is low.
- Sprint automatically switches off when stamina is depleted; the player can enable it again after recovering.

## Build troubleshooting

A green secret-presence check only confirms that the three GitHub secret fields are non-empty. Each secret has two separate parts: its **Name** is exactly UNITY_LICENSE, UNITY_EMAIL or UNITY_PASSWORD; its **Secret** (value) must be the actual license-file text, account email or account password. Do not type the secret name into its value field. If Unity reports HTTP 401 during activation, verify that UNITY_EMAIL is the email for the same Unity account that owns the Personal license, UNITY_PASSWORD is that Unity account's actual password, and UNITY_LICENSE contains the full contents of the activated Unity_lic.ulf file. If the account is normally accessed through Google, GameCI documents that a separate Unity account password may be needed. Never paste passwords or license contents into chat or commit them to the repository.

## Project structure

- Assets/Scripts/ — world generation, player, mobile controls and camera, weather, cabin interaction, collectibles, progress, audio and animation.
- Assets/Editor/ — scene setup and Android build method.
- Packages/manifest.json — Unity built-in module dependencies.
- ProjectSettings/ProjectVersion.txt — pinned Unity Editor version.
- .github/workflows/ — project preflight and automated Android APK build.
- .github/scripts/ — license-free source/configuration validation.

## Development roadmap

Next stages: improve character and environment visuals, add more exploration activities, and perform performance testing on a real Android device.
