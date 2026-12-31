# ЭХО: Станция 13 — план реализации

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans or superpowers:subagent-driven-development to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Создать с нуля мобильную 3D-головоломку от первого лица «ЭХО: Станция 13» с тремя терминалами, сканером, патрульными дронами и Android APK.

**Architecture:** `Main.tscn` будет запускать новый `scripts/echo_station.gd`; старый Snowfall main script удаляется и больше не подключается. Вся игровая логика, процедурная станция, интерфейс и контроллер игрока разделены внутри нового скрипта на небольшие функции. Отдельный SceneTree smoke-test прогоняет состояния, неверный и правильный ввод, открытие лифта, паузу и поражение.

**Tech Stack:** Godot 4.8, GDScript, GL Compatibility, GitHub Actions, Android export.

**Spec:** `docs/superpowers/specs/2026-12-31-echo-station-13-design.md`

## Global Constraints
- Godot 4.8 и GL Compatibility.
- Горизонтальная ориентация Android.
- Без внешних ассетов и сторонних зависимостей.
- Экспорт Android ARM64 и ARMv7.
- Не изменять `main` до отдельного решения пользователя.

## Review Focus
- Неверный символ должен безопасно сбрасывать текущую последовательность.
- Нельзя активировать один терминал повторно или пропускать предыдущую дверь.
- ЭХО не должно открывать подсказку постоянно или обходить кулдаун.
- Урон от дронов ограничен одним событием столкновения и корректно перемещает игрока на checkpoint.
- Пауза, поражение и рестарт должны останавливать/возобновлять все игровые таймеры без зависших состояний.

---

### Task 1: Закрепить игровой контракт

**Files:**
- Create: `tests/echo_station_smoke.gd`
- Modify: `.github/workflows/godot-check.yml`

**Interfaces:**
- Test consumes `Main.tscn` and the public methods/properties documented below.
- Produces a CI gate before Android export.

- [ ] Проверить стартовое состояние `menu` и наличие трёх терминалов.
- [ ] Проверить запуск, ЭХО, запрет неправильного ввода, правильные комбинации `[1,3,2]`, `[2,1,3]`, `[3,2,1]`.
- [ ] Проверить открытие выхода, победу, паузу/возобновление и поражение после трёх столкновений.
- [ ] Добавить запуск `godot --headless --path . --script res://tests/echo_station_smoke.gd` в CI.

### Task 2: Создать самостоятельную станцию и контроллер

**Files:**
- Create: `scripts/echo_station.gd`
- Modify: `Main.tscn`
- Modify: `project.godot`
- Delete: `scripts/main.gd`

- [ ] Создать игрока CharacterBody3D с камерой от первого лица, гравитацией и коллизиями.
- [ ] Создать коридор из трёх секторов, двери, пол, стены, потолок, трубы, свет и процедурные терминалы.
- [ ] Добавить мышь/WASD и сенсорное перемещение/обзор.

### Task 3: Реализовать ЭХО, головоломки и патруль

**Files:**
- Modify: `scripts/echo_station.gd`

- [ ] Добавить расширяющееся кольцо импульса и временно видимые кодовые подсказки.
- [ ] Добавить последовательные терминалы, ввод трёх символов и безопасный сброс неверного кода.
- [ ] Добавить дроны, три единицы целостности сигнала и контрольные точки.
- [ ] Добавить состояния menu/playing/puzzle/paused/won/lost и полный HUD.

### Task 4: Подготовить Android-релиз

**Files:**
- Modify: `export_presets.cfg`
- Modify: `.github/workflows/godot-check.yml`
- Modify: `README.md`

- [ ] Переименовать пакет в `com.danbobrov.echostation13`, приложение — `Echo Station 13`.
- [ ] Обновить APK path и artifact name.
- [ ] Документировать управление, цель и получение APK.
- [ ] Запустить headless validation, smoke-test и Android export; проверить результат последнего workflow.

