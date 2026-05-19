---
phase: 05-card-upgrades-and-balance
plan: 01
subsystem: testing
tags: [godot, gut, tdd, wave-0, red-tests]
requirements: [CARD-05]
dependency_graph:
  requires:
    - "Existing autoloads: Events, RunData, CardRegistry, GameState"
    - "CardData + DamageEffect resource scripts (Phase 1-2)"
    - "GUT v9.x addon (test/unit/ harness)"
  provides:
    - "RED test scaffold for CardRegistry overlay merge (10 tests)"
    - "RED test scaffold for RunStats telemetry autoload (8 tests)"
    - "RED + GREEN test scaffold for RestScene deck mutation (4 tests, 1 RED on Wave 0)"
  affects:
    - "Plan 02 (CardRegistry overlay) must make 10 overlay tests GREEN"
    - "Plan 03 (RunStats autoload) must make 8 RunStats tests GREEN"
    - "Plan 04 (RestScene UI) must keep the 1 RED predicate test GREEN once strike_plus exists"
tech_stack:
  added: []
  patterns:
    - "GUT v9.x assertions (assert_eq, assert_not_null, assert_true, assert_false)"
    - "before_each/after_each reset hygiene for RunData and user:// files"
    - "Dynamic /root/RunStats lookup so test files parse before the autoload exists"
    - "Synthetic CardData/DamageEffect construction for sentinel-merge tests"
key_files:
  created:
    - "test/unit/test_card_registry_overlay.gd"
    - "test/unit/test_run_stats.gd"
    - "test/unit/test_rest_scene_deck_mutation.gd"
  modified: []
decisions:
  - "Use dynamic get_node_or_null('/root/RunStats') instead of bare identifier `RunStats` to avoid GDScript parse-time errors on Wave 0 (deviation from plan's literal `if RunStats != null` guard)"
  - "Test 4 in test_rest_scene_deck_mutation.gd copies the upgradeable predicate locally; Plan 04 owns the canonical version on rest_scene.gd"
metrics:
  duration: "~25 min"
  completed: "2026-05-19T19:03:45Z"
---

# Phase 5 Plan 01: Wave 0 Test Scaffolding Summary

**One-liner:** Three GUT test files (22 methods total, 19 RED on Wave 0) encode the overlay-merge, RunStats telemetry, and RestScene deck-mutation contracts before any Phase 5 implementation code is written.

## What Shipped

- **`test/unit/test_card_registry_overlay.gd`** — 10 tests, all RED on Wave 0
  - `test_strike_plus_is_registered_after_boot`
  - `test_strike_plus_has_damage_9_per_balance_cheatsheet`
  - `test_overlay_cost_sentinel_minus_one_inherits_base_cost`
  - `test_overlay_cost_zero_overrides_base_cost`
  - `test_overlay_empty_card_name_inherits_base`
  - `test_overlay_empty_description_inherits_base`
  - `test_overlay_empty_effects_inherits_base_effects`
  - `test_overlay_nonempty_effects_replaces_wholesale`
  - `test_plus_variant_effects_are_independent_from_base`
  - `test_all_8_base_cards_have_plus_variant_registered`

- **`test/unit/test_run_stats.gd`** — 8 tests, all RED on Wave 0
  - `test_card_played_increments_per_card`
  - `test_reset_clears_counters`
  - `test_run_data_reset_clears_run_stats`
  - `test_flush_writes_valid_json`
  - `test_flush_accumulates_across_simulated_runs`
  - `test_json_roundtrip_preserves_integer_counts` (Pitfall 2 — int coercion)
  - `test_flush_clears_per_run_after_write` (Pitfall 3 — prevents double-count)
  - `test_player_died_triggers_flush_to_disk`

- **`test/unit/test_rest_scene_deck_mutation.gd`** — 4 tests, 3 GREEN + 1 RED on Wave 0
  - `test_pick_swaps_first_occurrence` (GREEN — pure RunData semantics)
  - `test_skip_leaves_deck_unchanged` (GREEN — snapshot equality)
  - `test_pick_and_skip_both_mark_room_cleared` (GREEN — D-R-06 cleared_rooms bookkeeping)
  - `test_plus_card_row_disabled_predicate` (RED — depends on Plan 02's strike_plus)

## RED Confirmation

Full GUT suite after Wave 0:
- **Total tests:** 161 (139 pre-existing + 22 new)
- **Passing:** 142 (139 pre-existing + 3 RestScene mutation tests that exercise pure RunData semantics)
- **Failing:** 19 = 10 overlay + 8 RunStats + 1 RestScene predicate
- **Failure modes are by design:**
  - Overlay tests fail because `CardRegistry._build_upgraded_variant` does not exist and `strike_plus` is not registered.
  - RunStats tests fail because `/root/RunStats` autoload does not exist (returns null from `_get_run_stats()`).
  - The RestScene predicate test fails because `CardRegistry.get_card("strike_plus")` is null until Plan 02 ships `strike.upgrade.tres`.

## Deviations from Plan

### Auto-fixed issues

**1. [Rule 3 - Blocking] RunStats parse error on Wave 0**
- **Found during:** Task 2 (first GUT run of test_run_stats.gd)
- **Issue:** The plan's suggested guard `if RunStats != null:` does not work — GDScript treats `RunStats` as a parse-time identifier lookup, not a runtime null check. With no `RunStats` autoload yet, every reference triggers `Parse Error: Identifier "RunStats" not declared in the current scope`, preventing GUT from discovering the file at all.
- **Fix:** Added a local `_get_run_stats() -> Node` helper that uses `get_tree().root.get_node_or_null("RunStats")`. Tests then dispatch via `rs.call("reset_run_counters")`, `rs.get("_per_run")`, etc. This keeps the file parseable on Wave 0 (RED at assertion time) and works transparently once Plan 03 registers the autoload.
- **Files modified:** `test/unit/test_run_stats.gd` only.
- **Commit:** `b73fc4e`

### Environment setup (not a code deviation)

- The worktree had no `.godot/` cache directory, so the first GUT run failed with cold-start `class_name` resolution errors (CardData / EnemyData / DamageEffect not findable). Resolved by copying `.godot/` from the main repo (gitignored — no commit needed). This is a worktree-execution mechanic, not a plan deviation.

## Authentication / Manual Gates

None — fully automated execution.

## Pointers Forward

- **Plan 02 (CardRegistry overlay)** must implement `_build_upgraded_variant(base, overlay) -> CardData` with the sentinel semantics encoded by tests 3-8 in `test_card_registry_overlay.gd`, and register 8 `<id>_plus` variants via `data/cards/*.upgrade.tres` to satisfy tests 1-2 and 10.
- **Plan 03 (RunStats autoload)** must:
  - Register `/root/RunStats` as an autoload extending Node.
  - Expose `_per_run: Dictionary`, `reset_run_counters()`, `flush_to_disk()`.
  - Subscribe to `Events.card_played`, `Events.player_died`, `Events.run_ended`.
  - Persist to `user://card_stats.json` with accumulated totals and `runs_recorded` int coercion (Pitfalls 2 & 3).
  - Have `RunData.reset_for_new_run()` call `RunStats.reset_run_counters()` as its last action.
- **Plan 04 (RestScene)** must implement the `_is_upgradeable(card_id)` predicate matching the local copy in `test_rest_scene_deck_mutation.gd`, and ensure both pick and skip paths append `GameState.pending_room_id` to `RunData.cleared_rooms` (D-R-06).

## Commits

- `4452fb2` — `test(05-01): scaffold RED tests for CardRegistry overlay assembly`
- `b73fc4e` — `test(05-01): scaffold RED tests for RunStats telemetry autoload`
- `8b59cee` — `test(05-01): scaffold RED tests for RestScene deck mutation`

## Self-Check: PASSED

- File existence: all 3 test files present at expected paths.
- Method counts: 10 / 8 / 4 confirmed via `grep -c "^func test_"`.
- Commits: 4452fb2, b73fc4e, 8b59cee all exist in `git log`.
- Full GUT suite: 142 passing, 19 failing (RED by design); 139 pre-existing tests unchanged.
