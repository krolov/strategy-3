---
phase: 01-foundation
plan: "03"
subsystem: autoloads
tags: [godot, gdscript, autoloads, signal-bus, save-system, architecture]

# Dependency graph
requires:
  - 01-01 (project skeleton with scripts/autoloads/ directory)
provides:
  - Events.gd: global signal bus with 6 permanent API signals
  - GameState.gd: scene phase router with Phase enum and transition_to()
  - RunData.gd: in-run data container with D-11 8-field schema
  - MetaData.gd: cross-run meta-progression data container
  - SaveManager.gd: file I/O service with 6 methods and forward-compatible deserialization
  - CardRegistry.gd: card ID lookup stub (returns null in Phase 1)
affects:
  - all subsequent phases (consume Events signals, RunData fields, SaveManager methods)
  - 01-04 (CardData resource connects to CardRegistry)
  - 01-05 (TileMapLayer scene will emit Events signals)
  - 01-06 (GUT tests will exercise RunData and SaveManager logic)

# Tech tracking
tech-stack:
  added:
    - "GDScript autoload singletons pattern (extends Node, not RefCounted)"
    - "FileAccess.store_var() / get_var() for save files"
    - "Forward-compatible Dictionary.get(key, default) deserialization pattern"
  patterns:
    - "Signal bus (Events.gd) — all cross-system communication via named signals, zero direct coupling"
    - "Data/IO separation — RunData and MetaData hold data; SaveManager owns all FileAccess calls (D-04)"
    - "String IDs in deck/relics arrays — never store Resource objects in save files (D-12)"
    - "push_error() on file open failure — graceful degradation, not crash (T-03-03 mitigated)"
    - ".get(key, default) in populate_from_save() — older saves survive schema additions silently"

key-files:
  created:
    - scripts/autoloads/Events.gd
    - scripts/autoloads/GameState.gd
    - scripts/autoloads/CardRegistry.gd
    - scripts/autoloads/RunData.gd
    - scripts/autoloads/MetaData.gd
    - scripts/autoloads/SaveManager.gd
  modified: []

key-decisions:
  - "Events signal names are permanent API contracts — downstream phases connect to room_entered, combat_ended, player_died, card_played, run_ended, deck_reshuffled in _ready()"
  - "SaveManager is the sole class that touches user:// paths — RunData and MetaData are pure data containers (D-04)"
  - "deck and relics fields use Array[String] with card/relic IDs, never Resource objects — critical for save file forward-compatibility (D-12)"
  - "populate_from_save() uses .get(key, default) throughout — older saves survive schema additions without KeyError crashes (Pitfall 5 from RESEARCH.md)"
  - "delete_run() uses DirAccess.remove_absolute(ProjectSettings.globalize_path()) — the correct Godot 4 API for deleting user:// files"

requirements-completed:
  - FOUN-01
  - FOUN-04

# Metrics
duration: 9min
completed: 2026-05-17
---

# Phase 01 Plan 03: Autoload Stubs Summary

**6 GDScript autoloads establishing the permanent architectural API: Events signal bus, GameState scene router, RunData and MetaData data containers, SaveManager file I/O service, and CardRegistry card lookup stub**

## Performance

- **Duration:** ~9 min
- **Started:** 2026-05-17T18:19:27Z
- **Completed:** 2026-05-17T18:28:49Z
- **Tasks:** 2
- **Files created:** 6

## Accomplishments

- Created Events.gd with 6 typed signals that form the permanent cross-system API contracts for all 8 phases
- Created GameState.gd with Phase enum and transition_to() — the single point of scene transitions, holding no run data
- Created CardRegistry.gd with register_card/get_card stub — callers must null-check; Phase 8 will populate it
- Created RunData.gd with all 8 D-11 fields using typed Array[String] for deck and relics (never Resource objects)
- Created MetaData.gd as a pure data container with no file I/O methods (SaveManager owns all I/O per D-04)
- Created SaveManager.gd with all 6 public methods, push_error on file failures, and plain Dictionary serialization
- Applied forward-compatible .get(key, default) deserialization in both populate_from_save() methods
- Applied all STRIDE threat mitigations: get_var() without allow_objects=true, String ID arrays, push_error + return {} on file failures

## Task Commits

1. **Task 1: Create Events, GameState, and CardRegistry autoloads** - `1660324` (feat)
2. **Task 2: Create RunData, MetaData, and SaveManager autoloads** - `25b115d` (feat)

**Plan metadata:** committed as part of SUMMARY.md final commit

## Files Created/Modified

- `/scripts/autoloads/Events.gd` - Signal bus: 6 permanent API signals with typed parameters
- `/scripts/autoloads/GameState.gd` - Scene router: Phase enum (7 values) + transition_to() method
- `/scripts/autoloads/CardRegistry.gd` - Card lookup stub: register_card/get_card, returns null in Phase 1
- `/scripts/autoloads/RunData.gd` - In-run data: 8-field D-11 schema + reset_for_new_run() + populate_from_save()
- `/scripts/autoloads/MetaData.gd` - Meta data: 4-field container + populate_from_save(), no I/O methods
- `/scripts/autoloads/SaveManager.gd` - File I/O: save_run, load_run, save_meta, load_meta, has_active_run, delete_run

## Decisions Made

- Used `##` double-hash prefix on doc comments throughout — GDScript convention for exported documentation
- GameState.gd intentionally has only `current_phase` field and `transition_to()` — no run content fields; that constraint is enforced by the D-02 decision
- CardRegistry returns `null` with a deliberate `## ALWAYS call .deep_duplicate()` comment — sets the contract for Phase 8 callers before the resource type exists
- `delete_run()` uses `DirAccess.remove_absolute(ProjectSettings.globalize_path(RUN_SAVE_PATH))` rather than `FileAccess` — this is the correct Godot 4.x API for file deletion

## Deviations from Plan

None - plan executed exactly as written. All interfaces match the specifications in the plan's `<interfaces>` block exactly.

## Threat Model Coverage

All T-03-xx threats mitigated as designed:
- T-03-01: `file.get_var()` called without `allow_objects=true` — no class instantiation possible from save data
- T-03-02: `deck` and `relics` are `Array[String]` — tampered IDs require CardRegistry lookup returning null, callers must null-check
- T-03-03: `FileAccess.open()` null-check + `push_error()` + `return {}` in both load methods; `.get(key, default)` prevents KeyError on partial/corrupt data
- T-03-04: accepted (single-player local game, no PII)

## Known Stubs

- `CardRegistry.get_card()` returns null for all IDs — intentional Phase 1 stub; Phase 8 will populate `_cards` dictionary at boot via `register_card()` calls
- `Events.card_played` signal uses `CardData` type parameter — `CardData` class will be defined in Plan 01-04; this is a forward reference that Godot resolves at runtime

## User Setup Required

None - autoload .gd files exist on disk. Godot will parse them at project open. The 6 autoloads were already registered in project.godot during Plan 01-01.

## Next Phase Readiness

- All 6 autoloads are now script-complete; Godot editor will load them without errors
- Events signal names are locked — downstream plans can safely write `Events.room_entered.connect(...)` 
- RunData field names are locked — downstream plans can safely write `RunData.deck.append(id)`
- SaveManager API is locked — downstream plans can safely call `SaveManager.save_run(RunData)`
- Plan 01-04 (CardData + CardEffect resources) and Plan 01-05 (TileMapLayer dungeon prototype) can proceed

---

## Self-Check: PASSED

- `scripts/autoloads/Events.gd` exists: FOUND
- `scripts/autoloads/GameState.gd` exists: FOUND
- `scripts/autoloads/CardRegistry.gd` exists: FOUND
- `scripts/autoloads/RunData.gd` exists: FOUND
- `scripts/autoloads/MetaData.gd` exists: FOUND
- `scripts/autoloads/SaveManager.gd` exists: FOUND
- Events.gd has 6 signals: CONFIRMED
- GameState.gd has no hp/deck/gold var fields: CONFIRMED
- RunData.gd has typed `Array[String]` for deck and relics: CONFIRMED
- MetaData.gd has no save_run/load_run methods: CONFIRMED
- SaveManager.gd has all 6 public methods: CONFIRMED
- SaveManager.gd uses plain Dictionary in store_var: CONFIRMED
- All files under 100 lines: CONFIRMED (max: SaveManager at 61 lines)
- Commit `1660324` exists: FOUND
- Commit `25b115d` exists: FOUND

---
*Phase: 01-foundation*
*Completed: 2026-05-17*
