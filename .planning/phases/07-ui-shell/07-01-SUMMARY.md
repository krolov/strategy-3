---
phase: 07-ui-shell
plan: 01
subsystem: test-scaffolding
tags: [tdd, gut, ui-01, ui-05, red-phase, wave-1]
dependency_graph:
  requires: []
  provides:
    - UI-01 automated verification gate (test_main_scene_new_run_flow.gd)
    - UI-05 automated verification gate (test_progression_scene_filter.gd)
  affects:
    - Plan 02 (main_scene new-run flow — must turn 3 RED smoke tests GREEN)
    - Plan 03 (progression_scene — must turn 2 RED smoke tests GREEN)
tech_stack:
  added: []
  patterns:
    - GUT typed-array assignment via Array[String] intermediate variable
    - FileAccess null guard before get_as_text() to prevent engine errors in RED smoke tests
key_files:
  created:
    - test/unit/test_main_scene_new_run_flow.gd
    - test/unit/test_progression_scene_filter.gd
  modified: []
decisions:
  - "GDScript 4 typed Array[String] cannot accept untyped Array literal assignment — must use typed intermediate variable before assigning to MetaData.unlocked_cards"
  - "Null guard (if file == null: return) added after assert_not_null in smoke tests — prevents engine 'Cannot call method on null' errors while keeping test RED correctly"
metrics:
  duration: 150s
  completed: "2026-05-20"
  tasks_completed: 2
  files_created: 2
  files_modified: 0
requirements:
  - UI-01
  - UI-05
---

# Phase 7 Plan 01: GUT Test Scaffolding (UI-01 + UI-05) Summary

**One-liner:** Two GUT RED-phase test files establishing automated verification gates for main_scene new-run confirmation flow and progression_scene tab filtering with MetaData API.

## What Was Built

Created two GUT test scaffold files that establish automated pass/fail gates for Plans 02 and 03:

**test/unit/test_main_scene_new_run_flow.gd** (UI-01 gate, 5 tests):
- Tests 1-2 pass immediately: verify `SaveManager.has_active_run()` false/true behavior that gates the Phase 7 ConfirmationDialog
- Tests 3-5 are RED smoke gates: verify `_start_new_run`, `_on_new_run_confirmed`, `_confirm_dialog` identifiers absent until Plan 02 adds them

**test/unit/test_progression_scene_filter.gd** (UI-05 gate, 9 tests):
- Tests 1-7 pass immediately: exercise MetaData API directly — card filter logic, empty-state detection, affordability (zero/exact/post-purchase), buff filter
- Tests 8-9 are RED smoke gates: verify `_build_cards_tab` and `_refresh_affordability` identifiers absent until Plan 03 creates progression_scene.gd

## Verification Results

Full suite run (32 test scripts, 250 tests):
- Passing: 245
- Failing: 5 (exactly the expected RED smoke gates)
- No existing tests broken

```
test_main_scene_new_run_flow.gd: 2/5 pass, 3 fail RED (Plan 02 gates)
test_progression_scene_filter.gd: 7/9 pass, 2 fail RED (Plan 03 gates)
```

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] GDScript 4 typed Array assignment type mismatch**
- **Found during:** Task 2 verification run
- **Issue:** `MetaData.unlocked_cards` is typed `Array[String]`. Assigning untyped Array literals (`["unlockable_card_01"]`) or calling `.duplicate()` on an untyped const Array caused runtime type error: "Invalid assignment of property or key 'unlocked_cards' with value of type 'Array' on a base object of type 'Node (MetaData.gd)'"
- **Fix:** Changed to use typed intermediate: `var owned: Array[String] = ["unlockable_card_01"]` before assignment; replaced `_CARD_IDS.duplicate()` with explicit typed array construction via for-loop
- **Files modified:** test/unit/test_progression_scene_filter.gd
- **Commit:** 3c28679

**2. [Rule 2 - Missing critical functionality] Null guard in FileAccess smoke tests**
- **Found during:** Task 2 verification run
- **Issue:** When `progression_scene.gd` is absent, `FileAccess.open()` returns null. Without a guard, calling `file.get_as_text()` produces engine "Cannot call method on null" unexpected error in GUT output, obscuring the clean fail message
- **Fix:** Added `if file == null: return` after `assert_not_null()` in both smoke test functions, matching the intent of the test while keeping the failure clean
- **Files modified:** test/unit/test_progression_scene_filter.gd
- **Commit:** 3c28679

## TDD Gate Compliance

This plan is the RED phase of a TDD cycle spanning Plans 01-03:
- Plan 01 (this plan): RED — tests written, known failing smoke gates
- Plan 02: GREEN — main_scene implementation turns tests 3-5 GREEN
- Plan 03: GREEN — progression_scene implementation turns tests 8-9 GREEN

Both test files verified RED with correct failure messages referencing the Plan that will fix them.

## Self-Check: PASSED

Files created:
- test/unit/test_main_scene_new_run_flow.gd: FOUND
- test/unit/test_progression_scene_filter.gd: FOUND

Commits:
- d5f3d18 (Task 1): FOUND
- 3c28679 (Task 2): FOUND

Test counts verified:
- test_main_scene_new_run_flow.gd: 5 test functions
- test_progression_scene_filter.gd: 9 test functions
