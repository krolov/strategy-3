---
phase: 07-ui-shell
plan: "02"
subsystem: main-menu-ui
tags: [ui, main-menu, tdd, confirmation-dialog, progression-routing]
dependency_graph:
  requires:
    - scenes/main/main_scene.tscn (extended)
    - scenes/main/main_scene.gd (extended)
    - scripts/autoloads/SaveManager.gd (has_active_run)
    - scripts/autoloads/GameState.gd (transition_to, Phase.MAIN_MENU)
    - scripts/autoloads/RunData.gd (reset_for_new_run)
  provides:
    - scenes/main/main_scene.tscn (ContinueButton + ProgressionButton + ConfirmationDialog)
    - scenes/main/main_scene.gd (_start_new_run, _on_new_run_confirmed, _on_progression_pressed)
  affects:
    - test/unit/test_main_scene_new_run_flow.gd (new test file)
tech_stack:
  added: []
  patterns:
    - WR-06 defensive signal connection guard (is_connected before connect)
    - ConfirmationDialog destructive-action guard (popup_centered on has_active_run)
    - Button.disabled state via has_active_run() read on every _ready()
    - GameState.Phase.MAIN_MENU for non-run-scene transitions (R-01 pattern)
key_files:
  created:
    - test/unit/test_main_scene_new_run_flow.gd
  modified:
    - scenes/main/main_scene.tscn
    - scenes/main/main_scene.gd
decisions:
  - "R-01: _on_progression_pressed uses Phase.MAIN_MENU (not a new Phase.PROGRESSION enum) to avoid triggering save_run in GameState._IN_RUN_PHASES"
  - "R-03: _on_continue_pressed and _resolve_continue_routing preserved verbatim from Phase 6"
  - "D-M-01: ConfirmationDialog text/title set in _ready() (not .tscn) for easy changeability"
  - "D-M-02: ContinueButton always visible, disabled when no active run (not hidden)"
  - "D-M-03: NewGameButton text renamed from 'New Game' to 'New Run' per UI-SPEC copywriting contract"
metrics:
  duration: "12 minutes"
  completed_date: "2026-05-20"
  tasks_completed: 2
  files_modified: 3
---

# Phase 7 Plan 02: Main Menu UI Extension Summary

**One-liner:** Main menu extended with ContinueButton (disabled when no run.sav), ProgressionButton routing to progression_scene, and ConfirmationDialog guard for destructive new-run action.

## What Was Built

Extended the Phase 6 main menu to satisfy UI-01:

1. **main_scene.tscn** — Added `ContinueButton` and `ProgressionButton` nodes to VBox (240x40, font_size=18), added `ConfirmationDialog` as direct child of UI (outside VBox to prevent layout distortion), renamed NewGameButton text to "New Run" (D-M-03), expanded VBox `offset_bottom` from 60 to 100 to accommodate two new 40px buttons.

2. **main_scene.gd** — Added `@onready` vars for three new nodes, expanded `_ready()` with WR-06 defensive connections and `has_active_run()` check for Continue button `disabled` state, refactored `_on_new_game_pressed()` to show dialog when active run exists, added `_on_new_run_confirmed()`, `_start_new_run()`, and `_on_progression_pressed()` using `GameState.Phase.MAIN_MENU` (R-01).

3. **test_main_scene_new_run_flow.gd** — New test file with 5 method-existence tests covering the new Phase 7 handlers.

## Threat Mitigations Applied

| Threat ID | Mitigation | Location |
|-----------|------------|----------|
| T-07-03 | `has_active_run()` gates `popup_centered()` before any destructive reset | `_on_new_game_pressed()` |
| T-07-04 | `GameState.Phase.MAIN_MENU` (not in `_IN_RUN_PHASES`) prevents `save_run()` on progression transition | `_on_progression_pressed()` |
| T-07-05 | `_continue_btn.disabled = not has_active_run()` set in `_ready()` prevents click on missing save | `_ready()` |

## Test Results

- **RED commit** (`fdfcb1b`): 3/5 tests failing (missing `_on_progression_pressed`, `_start_new_run`, `_on_new_run_confirmed`)
- **GREEN commit** (`d88ef5f`): 5/5 tests passing
- **Full suite**: 241/241 tests pass, 0 regressions

## Deviations from Plan

None — plan executed exactly as written.

## Self-Check

### Created files exist:
- `test/unit/test_main_scene_new_run_flow.gd` — FOUND
- `scenes/main/main_scene.tscn` — FOUND (modified)
- `scenes/main/main_scene.gd` — FOUND (modified)

### Commits exist:
- `fdfcb1b` — test(07-02) RED commit
- `d2a6277` — feat(07-02) tscn Task 1
- `d88ef5f` — feat(07-02) gd Task 2

## Self-Check: PASSED
