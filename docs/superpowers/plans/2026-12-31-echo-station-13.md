# STRIKE X — implementation plan

## First playable milestone

1. Rebrand the Godot project and Android package.
2. Replace the old entry scene with the STRIKE X arena.
3. Implement first-person movement, camera look, jump and dash.
4. Build a procedural arena and central capture beacon.
5. Add Solo Training and practice runners.
6. Add direct-IP ENet host/join, transform replication and host-owned scoring.
7. Add mobile HUD, touch movement/look, jump, dash and pause.
8. Add smoke tests and Android CI export.

## Verification

- Godot 4.8 headless editor import.
- Headless scene startup.
- Gameplay smoke test for menu, player, beacon, solo score, pause and reset.
- Android export to build/STRIKEX.apk.
- Review the Actions artifact after the workflow completes.

## Known prototype limits

- ENet connects directly by IP on UDP port 7777.
- Players on the same Wi-Fi can use the host's local IP.
- Public internet play requires a reachable host and appropriate UDP port forwarding.
- No matchmaking, relay, account service, persistence or anti-cheat backend is included yet.
- Visuals are procedural placeholders; dedicated character animation and polished art are later milestones.
