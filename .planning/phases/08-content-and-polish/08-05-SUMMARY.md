---
phase: 08-content-and-polish
plan: "05"
subsystem: progression-ui
tags:
  - progression
  - ui
  - card-registry
  - relic-registry
  - bug-fix
dependency_graph:
  requires:
    - 08-03
    - 08-04
  provides:
    - real-names-in-progression-screen
    - WR-01-fix
    - WR-02-fix
  affects:
    - scenes/progression/progression_scene.gd
    - test/unit/test_progression_scene_filter.gd
tech_stack:
  added: []
  patterns:
    - CardRegistry.get_card(id) for real name lookup with null/empty/"???" fallback
    - RelicRegistry.get_relic(id) for real relic name lookup with fallback
    - e["btn"].get_parent() != row identity filter (WR-01 fix)
    - _item_rows.filter() for deferred-safe empty-state check (WR-02 fix)
key_files:
  modified:
    - scenes/progression/progression_scene.gd
    - test/unit/test_progression_scene_filter.gd
decisions:
  - "D-D-01 resolved: progression screen reads real card_name via CardRegistry.get_card(id) with fallback to 'Unlockable Card N'"
  - "WR-01 fixed: row.get_child(2) replaced with e[btn].get_parent() != row — no child-index assumption"
  - "WR-02 fixed: get_child_count() replaced with _item_rows.filter() in cards and relics tabs — deferred-safe"
metrics:
  duration: "~7 minutes"
  completed: "2026-05-20"
  tasks: 2
  files_modified: 2
---

# Phase 8 Plan 05: Progression Screen Real Names + WR-01/WR-02 Fixes Summary

**One-liner:** Progression screen now reads real card/relic names from CardRegistry/RelicRegistry with fallback, and two fragile filter patterns (WR-01 child-index, WR-02 get_child_count) are hardened.

## Tasks Completed

| Task | Name | Commit | Files |
|------|------|--------|-------|
| 1 | Update progression_scene.gd — real names + WR-01 + WR-02 fixes | ce929b4 | scenes/progression/progression_scene.gd |
| 2 | Update test_progression_scene_filter.gd to verify real-name behavior | 7eb06b7 | test/unit/test_progression_scene_filter.gd |

## What Was Built

### Task 1 — progression_scene.gd

Five targeted changes applied:

1. **Real card names (D-D-01 resolved):** `_build_cards_tab` now calls `CardRegistry.get_card(id)` and uses `card.card_name` if non-null/non-empty/non-"???", falling back to `"Unlockable Card %d"`.

2. **Real relic names:** `_build_relics_tab` now calls `RelicRegistry.get_relic(id)` and uses `relic.relic_name` with same fallback logic.

3. **WR-01 fix in `_on_buy_pressed`:** Replaced `e["btn"] != row.get_child(2)` with `e["btn"].get_parent() != row`. The old code was fragile — inserting a node before the button at index 2 would break the filter. The new code uses HBoxContainer parent identity which is stable.

4. **WR-02 fix in `_build_cards_tab`:** Replaced `_cards_vbox.get_child_count() == 0` with `_item_rows.filter(func(e): return e["vbox"] == _cards_vbox).is_empty()`. The old code was deferred-unsafe (queue_free removes child from scene tree asynchronously).

5. **WR-02 fix in `_build_relics_tab`:** Same pattern for `_relics_vbox`.

Updated class doc comment from "Never read card .tres card_name — placeholder value is '???'" to "Phase 8 D-D-01 resolved: real card_name read via CardRegistry.get_card(id) with fallback."

Note: `_build_buffs_tab` still uses `get_child_count()` — this was out of scope per plan (buffs tab was not listed in WR-02 fix targets). Logged as deferred item.

### Task 2 — test_progression_scene_filter.gd

Three targeted changes:

1. **Test 1** already had the correct size assertion (`assert_eq(card_ids.size(), 12, ...)`) from a prior plan — no change needed.

2. **Test 5 replaced:** Old `test_synthesized_card_names_are_not_placeholder` (which tested a local string construction, not the registry) replaced with `test_card_names_read_from_registry_are_not_placeholder`. New test iterates `_CARD_IDS`, calls `CardRegistry.get_card(id)`, and asserts `card_name != "???"` and not empty (skips null — pre-Wave 1 acceptable state).

3. **Test 6 replaced:** Same pattern for `_RELIC_IDS` / `RelicRegistry.get_relic(id)` / `relic_name`.

Tests 2, 3, 4, 7, 8, 9 were not modified.

## Verification

- All 311 GUT unit tests pass after both tasks
- `CardRegistry.get_card(id)` present in progression_scene.gd
- `RelicRegistry.get_relic(id)` present in progression_scene.gd
- `row.get_child(2)` removed (WR-01)
- `e["btn"].get_parent() != row` present (WR-01 fix)
- `_cards_vbox.get_child_count()` and `_relics_vbox.get_child_count()` removed (WR-02)
- `_item_rows.filter` appears 6 times (WR-02 fixes + existing _on_buy_pressed usage)

## Deviations from Plan

### Note: _build_buffs_tab get_child_count() not fixed

- **Found during:** Task 1 verification
- **Issue:** `_buffs_vbox.get_child_count()` still exists in `_build_buffs_tab` (line 82). The plan only scoped WR-02 fix to cards and relics tabs.
- **Action:** Left as-is per scope boundary. Logged as deferred item.
- **Impact:** None for this plan's acceptance criteria (which only checks `_cards_vbox.get_child_count()` and `_relics_vbox.get_child_count()`).

## Known Stubs

None — this plan resolves the D-D-01 stub (synthesized names) by reading real names from registries.

## Threat Surface Scan

No new trust boundaries introduced. Changes are read-only registry lookups (CardRegistry.get_card, RelicRegistry.get_relic) — already used throughout the codebase. No new network endpoints, file access, or auth paths.

## Self-Check: PASSED

- [x] scenes/progression/progression_scene.gd exists and contains `CardRegistry.get_card(id)`
- [x] test/unit/test_progression_scene_filter.gd exists and contains `card_name != "???"`
- [x] Commit ce929b4 exists (Task 1)
- [x] Commit 7eb06b7 exists (Task 2)
- [x] 311 GUT tests pass
