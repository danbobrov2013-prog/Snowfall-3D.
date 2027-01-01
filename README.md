# STRIKE X

**STRIKE X** is an original first-person 3D arena game prototype for Android, built with Godot 4.8 and GDScript. The first playable slice focuses on movement, parkour-style dashes, beacon control, and direct-IP multiplayer.

## Current build

- First-person camera with mouse and touch look.
- Android movement pad, jump, dash, and pause controls.
- Compact sci-fi arena built from procedural 3D geometry.
- Beacon-control objective and score loop.
- Solo training mode with three moving practice runners.
- Direct-IP ENet multiplayer prototype: host or join a room, up to 8 peers, replicated player positions, and server-owned beacon scoring.
- GL Compatibility renderer for broad Android device support.
- No external art packs or paid plugins required.

## Controls

### Android

- Left side: move.
- Swipe on the right side: look around.
- JUMP: jump.
- DASH: short directional burst.
- PAUSE: pause or resume.
- Stay inside the central beacon ring to earn points.

### Desktop

- WASD / Arrow keys: move.
- Mouse: look.
- Space: jump.
- Shift: sprint.
- Esc: pause.
- Click once to capture the mouse.

## Game modes

### Solo Training

Launches the arena with three moving practice runners. Capture the central beacon to increase your score.

### Online Room

1. One player selects HOST ROOM. The game listens on UDP port 7777.
2. Other players enter the host's IP address and select JOIN ROOM.
3. For devices on the same Wi-Fi, use the host device's local network IP.
4. For connections over the public internet, the host network must allow/forward UDP port 7777. This prototype uses direct IP and does not include a matchmaking or relay service.

The host simulates beacon scoring and distributes player positions and scores. Keep the game version the same on all devices.

## Android APK

GitHub Actions validates the project, runs a headless gameplay smoke test, and exports a debug APK on pushes to main.

1. Open the repository's Actions tab.
2. Open the latest STRIKE X — Godot 4.8 and Android APK run.
3. Download the STRIKEX-Android-APK artifact.
4. Extract the archive and install STRIKEX.apk on an Android device.

The workflow uses Godot 4.8 export templates and Android SDK build tools. A successful workflow run is the authoritative APK build check.

## Local development

- Godot 4.8.0.
- Renderer: GL Compatibility.
- Main scene: Main.tscn.
- Gameplay: scripts/strike_x.gd.
- Smoke test: tests/strike_x_smoke.gd.

Open the repository folder in Godot 4.8 and run the project. To export locally, install the matching Godot Android export templates and configure the Android SDK in Editor Settings.

## Repository layout

    STRIKE_X/
    ├── assets/strike_x_icon.svg
    ├── scripts/strike_x.gd
    ├── tests/strike_x_smoke.gd
    ├── Main.tscn
    ├── project.godot
    ├── export_presets.cfg
    └── .github/workflows/godot-check.yml
