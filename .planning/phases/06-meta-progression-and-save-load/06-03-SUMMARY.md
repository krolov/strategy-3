---
phase: 06
plan: 03
subsystem: meta-progression-save-load
tags: [save-load, scene-routing, gamestate, main-scene, tdd]
dependency-graph:
  requires:
    - 06-01  ## SaveManager.load_run_with_routing + save_run schema with last_phase/last_scene_path
    - 06-02  ## RunData buffs (independent — does not block this plan, but Wave 2 sibling)
  provides:
    - "GameState.transition_to mid-run save trigger gated to {DUNGEON, COMBAT, SHOP, REWARD, REST}"
    - "GameState.pending_run_outcome consume-once Dictionary field (D-S-01)"
    - "main_scene._on_continue_pressed handler (D-R-03)"
    - "main_scene._resolve_continue_routing pure helper with COMBAT→DUNGEON fallback (D-R-05)"
    - "main_scene.has_active_run() wrapper for Phase 7 Continue button gating (D-R-06)"
  affects:
    - "Phase 7 UI-01: Continue button widget will call has_active_run + _on_continue_pressed"
    - "Phase 6 06-04: CombatScene._finalize_run will write to pending_run_outcome before RunSummaryScene"
tech-stack:
  added: []
  patterns:
    - "consume-once GameState handoff (pending_run_outcome mirrors pending_loot_card_id)"
    - "phase-gated synchronous save trigger inside transition_to (D-R-01)"
    - "pure routing helper extracted from event handler for testability"
key-files:
  created:
    - test/unit/test_gamestate_save_trigger.gd
    - test/unit/test_main_scene_continue.gd
  modified:
    - scripts/autoloads/GameState.gd
    - scenes/main/main_scene.gd
decisions:
  - "Save BEFORE change_scene_to_file (not after): if scene change fails, latest state still on disk (D-R-01)"
  - "COMBAT mid-state cannot be resumed: pending_enemy/pending_room_* are in-memory only; helper rewrites routing to DUNGEON so player returns to room (D-R-05 trade-off)"
  - "Empty save dict → sentinel {phase:-1, scene_path:''} so caller can detect 'no save' without exceptions"
  - "Missing keys in legacy save → defensive DUNGEON defaults (forward-compat per D-V-01)"
  - "Task 3 produces zero new main_scene.gd modifications: helper added in Task 2 only (checker WARNING 5 fix)"
metrics:
  duration_minutes: 11
  tasks_completed: 3
  files_touched: 4
  tests_added: 14
  tests_total_after: 213
  completed_date: 2026-05-20
---

# Phase 6 Plan 03: Mid-Run Save Trigger + Continue Routing Summary

**One-liner:** Wired `GameState.transition_to()` to auto-persist `run.sav` in every in-run phase and added the Continue button handler + pure routing helper on `main_scene.gd` so Phase 7 can route the player back to their last scene (with documented COMBAT→DUNGEON fallback per D-R-05).

## What Was Built

### 1. `GameState.gd` — save injection + run-outcome handoff (Task 1)

- Added `const _IN_RUN_PHASES` = `[DUNGEON, COMBAT, SHOP, REWARD, REST]` exactly per CONTEXT D-R-01.
- `transition_to(phase, scene_path)` now calls `SaveManager.save_run(RunData)` **before** `change_scene_to_file` when `phase in _IN_RUN_PHASES`. Order is deliberate: persist first, swap scene second — if scene swap fails the run state is already on disk.
- `MAIN_MENU`, `DEATH`, `VICTORY` remain pass-through (no save) because entering these phases means the run is over or not started.
- Added `var pending_run_outcome: Dictionary = {}` consume-once field. Mirrors `pending_loot_card_id` pattern. Will be set by `CombatScene._finalize_run` (06-04) and consumed by `RunSummaryScene._ready` (06-04).

### 2. `main_scene.gd` — Continue button handler + pure routing helper (Task 2)

- `has_active_run() -> bool` — pass-through to `SaveManager.has_active_run()`. Phase 7 UI-01 will read this to enable/disable the Continue button widget (D-R-06). Synchronous, no caching.
- `_resolve_continue_routing(data: Dictionary) -> Dictionary` — pure helper, no side effects, no autoload mutations. Returns `{phase: int, scene_path: String}`. Handles four cases:
  - Empty dict → sentinel `{phase: -1, scene_path: ""}` so caller can abort cleanly.
  - `last_phase == DUNGEON` (and SHOP/REWARD/REST) → pass-through.
  - `last_phase == COMBAT` → falls back to `{DUNGEON, dungeon_scene.tscn}` because `GameState.pending_enemy` and `pending_room_*` are in-memory consume-once and not part of `run.sav` schema (D-R-05 trade-off — documented inline).
  - Missing `last_phase`/`last_scene_path` keys → defensive DUNGEON defaults (legacy save forward-compat per D-V-01).
- `_on_continue_pressed()` — Phase 6 delivers handler logic only; Phase 7 wires the actual button widget. Flow: `SaveManager.load_run_with_routing()` → `_resolve_continue_routing(data)` → guard on `phase == -1` → `RunData.populate_from_save(data)` → `GameState.transition_to(routing.phase, routing.scene_path)`.
- `_on_new_game_pressed` and `_ready()` signal wiring untouched.

### 3. GUT tests (Task 3 — no production code touched)

- **`test/unit/test_gamestate_save_trigger.gd` (10 tests):**
  - 5 tests verifying DUNGEON/COMBAT/SHOP/REWARD/REST each create `run.sav`.
  - 3 tests verifying MAIN_MENU/DEATH/VICTORY do NOT create `run.sav`.
  - 2 tests for `pending_run_outcome` default-empty + round-trip semantics.
  - `before_each` clears `run.sav` + `RunData.reset_for_new_run()`. `after_each` deletes `run.sav` and clears `pending_run_outcome`.
  - Tests pass `""` as `scene_path` so `change_scene_to_file` is a no-op (preserves test isolation).
- **`test/unit/test_main_scene_continue.gd` (4 tests):**
  - Targets the pure `_resolve_continue_routing` helper directly via `MainScene.new()`.
  - Covers: empty-dict sentinel, DUNGEON pass-through, COMBAT→DUNGEON fallback, missing-keys defaults.
  - No `change_scene_to_file` calls anywhere (helper is pure).

## Test Results

```
GUT 213/213 passing (asserts: 750, time: ~5s)
Pre-plan baseline:    199/199 (end of 06-02)
New tests this plan:  +14 (10 save-trigger + 4 routing)
```

## Acceptance Criteria — Verification

Verified via the plan's `<verify><automated>` greps:

- Task 1: `_IN_RUN_PHASES` const, `pending_run_outcome` field, `if phase in _IN_RUN_PHASES`, `SaveManager.save_run(RunData)` → ALL 4 PRESENT.
- Task 2: `has_active_run`, `_on_continue_pressed`, `_resolve_continue_routing`, `load_run_with_routing`, `populate_from_save`, `GameState.Phase.COMBAT`, `GameState.transition_to`, `_resolve_continue_routing` → ALL 8 PRESENT.
- Task 3: test files exist; ≥8 save-trigger tests (10 actual); ≥4 routing tests (4 actual); `_resolve_continue_routing` present in `main_scene.gd` (added in Task 2, not Task 3).

## Commits

| Commit  | Type      | Description                                                  |
| ------- | --------- | ------------------------------------------------------------ |
| afb74c9 | test      | RED: failing tests for GameState save trigger gating         |
| 30601b1 | feat      | GREEN: inject save_run into transition_to + pending_run_outcome |
| 025725b | test      | RED: failing tests for main_scene continue routing helper    |
| 81c2fd5 | feat      | GREEN: Continue handler + _resolve_continue_routing helper   |

TDD gate sequence: RED → GREEN cycles for both Task 1 and Task 2. No REFACTOR cycle needed (final implementations were already minimal and well-commented).

## Deviations from Plan

**None — plan executed exactly as written.**

- No auto-fixes (Rule 1/2/3) triggered.
- No architectural changes (Rule 4) needed.
- No auth gates.
- Task 3 followed the explicit checker WARNING 5 fix: test files only, zero new modifications to `main_scene.gd`. The helper was added entirely in Task 2.

## Known Stubs

**None.** All code paths are real and wired. The Continue button widget itself is intentionally deferred to Phase 7 UI-01 (out of scope per CONTEXT.md §domain "Out of scope") — Phase 6 delivers the handler logic so Phase 7 only needs to wire the button signal.

## Threat Flags

**None.** No new network endpoints, no new auth paths, no new file access patterns at trust boundaries. The save call goes through the existing `SaveManager.save_run` which is already in the threat model.

## Requirements Closed

- **META-01** (permadeath flow precondition: mid-run save infrastructure) — mid-run save trigger now operational.
- **META-05** (currency earned per floor/boss precondition: routing on Continue) — Continue routing wired; CombatScene df-award + RunSummaryScene flow lands in 06-04.

## Hand-off Notes for 06-04

- `GameState.pending_run_outcome` is ready to receive `{victory, floor, kills, df_earned, deck}` from `CombatScene._finalize_run`.
- `CombatScene._finalize_run` must call `SaveManager.delete_run()` AFTER computing df and snapshotting outcome, BEFORE calling `RunData.reset_for_new_run()`. Order matters (R-01 in CONTEXT).
- DO NOT add a save call in CombatScene — `transition_to(DEATH/VICTORY, ...)` correctly skips save because both phases are excluded from `_IN_RUN_PHASES`.

## Self-Check: PASSED

- Files exist:
  - FOUND: scripts/autoloads/GameState.gd
  - FOUND: scenes/main/main_scene.gd
  - FOUND: test/unit/test_gamestate_save_trigger.gd
  - FOUND: test/unit/test_main_scene_continue.gd
- Commits exist:
  - FOUND: afb74c9 (Task 1 RED)
  - FOUND: 30601b1 (Task 1 GREEN)
  - FOUND: 025725b (Task 2 RED)
  - FOUND: 81c2fd5 (Task 2 GREEN)
- Tests: 213/213 GUT passing.
