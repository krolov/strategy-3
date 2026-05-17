---
phase: 01-foundation
plan: "05"
subsystem: testing
tags: [gut, save-system, unit-tests, foun-04]
dependency_graph:
  requires: [01-03]
  provides: [save-system-tests]
  affects: [01-07]
tech_stack:
  added: []
  patterns: [GUT 9.6.0 extends GutTest, after_each cleanup, forward-compat save loading]
key_files:
  created:
    - test/unit/test_save_manager.gd
  modified: []
decisions:
  - "Used global autoload singletons (SaveManager, RunData, MetaData) directly in tests rather than mocking — correct for Godot GUT integration tests against autoloads"
  - "after_each() deletes both run.sav and meta.sav to prevent cross-test contamination (T-05-01 mitigation)"
  - "Forward-compat test writes a raw Dictionary without status_effects key via FileAccess to simulate an old save file (T-05-02 mitigation)"
metrics:
  duration: "~10 minutes"
  completed_date: "2026-05-17"
  tasks_completed: 1
  tasks_total: 1
  files_created: 1
  files_modified: 0
---

# Phase 01 Plan 05: Save Manager Tests Summary

GUT unit tests for two-file save schema (FOUN-04): full round-trip for RunData and MetaData via SaveManager, forward-compatible loading of saves with missing keys, and the has_active_run/delete_run lifecycle.

## What Was Built

`test/unit/test_save_manager.gd` — 8 GUT test functions covering all FOUN-04 success criteria:

| Test | Behavior Verified |
|------|-------------------|
| `test_save_run_and_load_run_preserves_all_fields` | All 8 RunData fields survive save/load round-trip |
| `test_populate_from_save_applies_loaded_data_to_run_data` | populate_from_save() correctly restores RunData fields |
| `test_load_run_with_missing_status_effects_key_returns_safe_default` | Forward-compat: old save missing status_effects key defaults to {} |
| `test_save_meta_and_load_meta_preserves_all_fields` | All 4 MetaData fields survive save/load round-trip |
| `test_has_active_run_false_when_no_save_exists` | has_active_run() returns false with no save file |
| `test_has_active_run_true_after_save` | has_active_run() returns true after save_run() |
| `test_delete_run_removes_save_file` | delete_run() removes file; has_active_run() returns false after |
| `test_load_run_returns_empty_dict_when_no_save_exists` | load_run() returns {} when no file exists |

`after_each()` cleanup deletes both `user://run.sav` and `user://meta.sav` after every test to prevent cross-test contamination.

## Decisions Made

- Used global autoload singletons (SaveManager, RunData, MetaData) directly in tests — correct for GUT integration tests against Godot autoloads registered in project.godot
- after_each() deletes both save files to prevent cross-test contamination (T-05-01 mitigation)
- Forward-compat test writes a raw Dictionary without the `status_effects` key via FileAccess to simulate an old save file format (T-05-02 mitigation)

## Threat Model Coverage

| Threat | Mitigation |
|--------|-----------|
| T-05-01: Cross-test save file contamination | `after_each()` deletes both run.sav and meta.sav after every test |
| T-05-02: Forward-compat test with old/missing key | `test_load_run_with_missing_status_effects_key_returns_safe_default` explicitly writes a Dictionary with a missing key and asserts safe defaults |

## Deviations from Plan

None — plan executed exactly as written. The test file matches the specification in the plan's `<action>` block.

## Known Stubs

None. This plan creates test code only; no production stubs were introduced.

## Threat Flags

None. No new network endpoints, auth paths, file access patterns, or schema changes at trust boundaries were introduced beyond what is explicitly tested.

## Self-Check: PASSED

- [x] test/unit/test_save_manager.gd exists at `/Users/krolov/study/strategy-3/test/unit/test_save_manager.gd`
- [x] File contains `extends GutTest`
- [x] File contains 8 `test_*` functions (exceeds minimum of 7)
- [x] File contains `func after_each()` for cleanup
- [x] File contains `func test_save_run_and_load_run_preserves_all_fields`
- [x] File contains `func test_load_run_with_missing_status_effects_key_returns_safe_default`
- [x] File contains `func test_delete_run_removes_save_file`
- [x] File references `SaveManager.save_run`, `SaveManager.load_run`, `SaveManager.has_active_run`, `SaveManager.delete_run`
- [x] File references `RunData.populate_from_save` and `MetaData`
