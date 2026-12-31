# Snowfall: Последний маяк — план реализации

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Превратить Snowfall 3D в мобильное зимнее приключение с шестью кристаллами, тремя маяками, ледяным стражем и завершённым игровым циклом.

**Architecture:** Сохранить процедурную 3D-сцену и основной GDScript-файл проекта. Игровые состояния, предметы, маяки, противник и интерфейс остаются в `scripts/main.gd`, а headless smoke-test проверяет реальные переходы состояний через экземпляр `Main.tscn`.

**Tech Stack:** Godot 4.8, GDScript, Godot SceneTree smoke test, GitHub Actions.

**Spec:** `docs/superpowers/specs/2026-12-31-snowfall-last-beacon-design.md`

## Global Constraints
- Поддерживать Godot 4.8 и GL Compatibility.
- Не добавлять сторонние плагины или платные ассеты.
- Сохранять Android export preset и имя пакета `com.danbobrov.snowfall3d`.
- Сохранять управление от первого и третьего лица.
- Все элементы интерфейса должны быть доступны на сенсорном экране.

## Review Focus
- Повторный тап по кнопкам не должен активировать один маяк или потратить кристаллы дважды.
- Игрок не должен получать несколько сердец урона за одно столкновение со стражем.
- Удалённые кристаллы и снаряды не должны оставаться в массивах после `queue_free()`.
- Свайп для поворота камеры не должен срабатывать при нажатии на кнопки интерфейса.
- Победа и поражение должны останавливать игровую симуляцию и позволять корректно начать новую попытку.

---

### Task 1: Зафиксировать игровой контракт автоматическим smoke-test

**Files:**
- Create: `tests/gameplay_smoke.gd`
- Modify: `.github/workflows/godot-check.yml`

**Interfaces:**
- Test consumes `Main.tscn` and checks the public state/method contract described below.
- Produces a CI gate that runs before the Android export job.

- [ ] **Step 1: Add the failing gameplay smoke test.** It must assert the initial `game_state == "menu"`, call `_start_game()`, collect six crystals through `_collect_crystal(Node3D)`, activate three nearby beacons through `_activate_nearby_beacon()`, damage the guardian four times through `_damage_guardian()`, and assert the final state is `"won"`.
- [ ] **Step 2: Run it before implementation.** Create a PR and verify the first Actions run fails because the gameplay contract is not implemented.
- [ ] **Step 3: Add the smoke-test command to the validate job.** Run: `godot --headless --path . --script res://tests/gameplay_smoke.gd`. Expected after implementation: exit 0 and `SNOWFALL_GAMEPLAY_SMOKE_OK`.
- [ ] **Step 4: Commit the test and CI gate.**

### Task 2: Implement the survival-adventure game loop

**Files:**
- Modify: `scripts/main.gd`

**Interfaces:**
- Produces: `_start_game()`, `_collect_crystal(crystal: Node3D)`, `_activate_nearby_beacon()`, `_damage_guardian()`, `_check_win_condition()`, and state properties `game_state`, `crystals_collected`, `beacons_activated`, `guardian_hp`.
- The smoke test uses these exact names.

- [ ] **Step 1: Add menu/playing/paused/won/lost state transitions and deterministic round reset.**
- [ ] **Step 2: Convert the six crystals from projectile targets into collectible world objects; give each two units of beacon energy.**
- [ ] **Step 3: Add three interactable beacons, each consuming exactly two energy units once.**
- [ ] **Step 4: Add a patrolling/chasing guardian with four health points; snowball hits stun and damage it.**
- [ ] **Step 5: Integrate player damage, invulnerability, timer, win/loss checks and safe array cleanup.**
- [ ] **Step 6: Run the smoke test and the existing headless project launch. Expected: both exit successfully.**
- [ ] **Step 7: Commit the gameplay implementation.**

### Task 3: Finish the mobile-first presentation and Android delivery

**Files:**
- Modify: `scripts/main.gd`
- Modify: `README.md`
- Modify: `project.godot` only if a verified project setting requires it.

**Interfaces:**
- UI exposes start, pause/resume, restart, camera switch, jump, snowball and beacon interaction.
- README documents the exact controls and objective.

- [ ] **Step 1: Add the main menu, readable HUD, objective prompts and pause/victory/defeat overlays.**
- [ ] **Step 2: Keep touch movement/look and provide large mobile action buttons without stealing UI touches.**
- [ ] **Step 3: Update the README with the new story, objective and controls.**
- [ ] **Step 4: Run the full Godot validation and Android export workflow. Expected: validate job passes and the APK artifact is uploaded.**
- [ ] **Step 5: Commit the finishing pass and summarize any deferred issues.**
