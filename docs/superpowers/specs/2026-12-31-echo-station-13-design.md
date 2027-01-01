# STRIKE X — game design

## Product direction

STRIKE X is an original mobile-first first-person arena game. The initial loop is objective control: move through a compact sci-fi arena, use jumps and short dashes to rotate between lanes, and hold the central beacon to earn points.

The project uses its own name, scene design, procedural environment, icon and UI. It does not reuse another game's maps, models, interface or branding.

## Modes

- Solo Training: a self-contained practice match with three moving runner dummies and local beacon scoring.
- Online Room: direct-IP ENet host/join for up to eight peers. The host owns beacon scoring and distributes player transforms and scoreboard updates.
- Public matchmaking, relay infrastructure and persistent accounts are not part of this prototype.

## Core loop

1. Spawn at the edge of the arena.
2. Navigate cover lanes using movement, sprint, jump and dash.
3. Enter the central beacon radius.
4. Hold the zone to score.
5. In online sessions, contest the zone with other players.

## Controls

### Android
- Left side of the screen: movement pad.
- Swipe on the right side: first-person look.
- JUMP: jump.
- DASH: short directional movement burst.
- PAUSE: pause/resume.

### Desktop
- WASD or arrow keys: move.
- Mouse: look.
- Space: jump.
- Shift: sprint.
- Esc: pause.

## Visual direction

- Dark navy industrial arena with cool cyan highlights.
- Procedural geometry for floor, walls, cover blocks and central beacon.
- Compact HUD with objective and score.
- Readable silhouettes for practice runners and remote players.
- GL Compatibility renderer for Android portability.

## Architecture

- Main.tscn: entry scene.
- scripts/strike_x.gd: arena, player, HUD, input and ENet session prototype.
- tests/strike_x_smoke.gd: headless gameplay smoke test.
- export_presets.cfg: Android ARMv7 and ARM64 export.
- .github/workflows/godot-check.yml: validation and APK artifact workflow.

## Acceptance criteria for the first slice

- Project imports and starts in Godot 4.8 headless mode.
- Main menu exposes Solo Training, Host Room and Join Room.
- Player movement, jump, dash and camera look work.
- Beacon scoring works in solo.
- Host/join uses UDP port 7777 and synchronizes remote player transforms.
- Server distributes beacon scores.
- Smoke test passes.
- Android debug APK is exported by GitHub Actions.
