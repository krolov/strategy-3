---
phase: 05-card-upgrades-and-balance
plan: 03
subsystem: telemetry
tags: [godot, autoload, telemetry, json, signal-bus, run-stats]
requires:
  - Events.card_played signal (Events.gd:8, emitted at combat_scene.gd:304)
  - Events.player_died signal (Events.gd:7)
  - Events.run_ended signal (Events.gd:9, previously unemitted)
  - RunData autoload + reset_for_new_run() lifecycle (scripts/autoloads/RunData.gd)
provides:
  - RunStats autoload (8th) at /root/RunStats
  - user://card_stats.json persistent telemetry file (schema_version=1)
  - Public API: RunStats.reset_run_counters(), RunStats.flush_to_disk()
  - Events.run_ended emission on successful victory (was previously declared-but-unemitted)
affects:
  - scripts/autoloads/RunData.gd (1-line additive insertion in reset_for_new_run)
  - scenes/dungeon/dungeon_scene.gd (1-line additive insertion in _show_victory_overlay)
  - project.godot (1-line autoload registration after RelicRegistry)
tech_stack:
  added: []
  patterns:
    - "Autoload-with-signals: connect once in _ready(), no disconnect required (autoload lives for game session)"
    - "Pure JSON telemetry (NOT FileAccess.store_var) — human-readable for grep/jq inspection"
    - "Pitfall 2 mitigation: explicit int() coercion after JSON.parse_string() to avoid float drift"
    - "Pitfall 3 mitigation: flush_to_disk() clears _per_run after write + early-return on empty dict to prevent double-counting when player_died + run_ended fire in sequence"
key_files:
  created:
    - scripts/autoloads/RunStats.gd
  modified:
    - project.godot
    - scripts/autoloads/RunData.gd
    - scenes/dungeon/dungeon_scene.gd
decisions:
  - "Pure JSON storage — human-readable telemetry inspection beats binary FileAccess.store_var"
  - "Autoload position 8 (after RelicRegistry) — depends only on Events, conservative 'new autoload goes last'"
  - "Both Events.player_died AND Events.run_ended trigger flush, with empty-dict guard preventing double count"
  - "Float→int coercion on JSON read — JSON spec has no integer type"
metrics:
  duration_minutes: ~5
  completed_date: 2026-05-19
  tasks_completed: 2
  files_created: 1
  files_modified: 3
requirements: [CARD-05]
commits:
  - af1c9e3 feat(05-03): add RunStats autoload for pick-rate telemetry
  - ce45c07 feat(05-03): wire RunStats into RunData reset + emit run_ended on victory
---

# Phase 5 Plan 03: RunStats Telemetry Autoload Summary

**One-liner:** Added the 8th autoload `RunStats` that listens to `Events.card_played` / `player_died` / `run_ended`, accumulates per-run card pick counts, and flushes merged totals to `user://card_stats.json`; wired `RunData.reset_for_new_run()` to clear per-run counters and emitted the previously-dormant `Events.run_ended` from `DungeonScene._show_victory_overlay()`.

## What Changed

### `scripts/autoloads/RunStats.gd` (NEW — 85 LOC)

- Constants: `STATS_PATH = "user://card_stats.json"`, `SCHEMA_VERSION = 1`
- State: `_per_run: Dictionary` (id → int)
- Signal subscriptions (all connected in `_ready()`):
  - `Events.card_played → _on_card_played(card_data)` — increments `_per_run[card.id]` by 1; null-guarded
  - `Events.player_died → _on_run_ended()` — invokes `flush_to_disk()`
  - `Events.run_ended(result) → _on_run_ended_with_result(_result)` — invokes `flush_to_disk()`
- Public API:
  - `reset_run_counters()` — clears `_per_run`; called by `RunData.reset_for_new_run()`
  - `flush_to_disk()` — early-returns if `_per_run.is_empty()` (Pitfall 3 guard); merges existing JSON totals + per-run counts; writes JSON with schema_version, totals, runs_recorded, last_updated; clears `_per_run` afterward
- Private helpers:
  - `_read_stats_file() -> Dictionary` — opens STATS_PATH, parses JSON, returns `{}` on missing/malformed
  - `_write_stats_file(payload)` — writes pretty-printed JSON via `JSON.stringify(payload, "\t")`
- Pitfall 2 mitigation: explicit `int()` coercion on every value read from JSON before arithmetic

### `project.godot` (1-line addition)

Single additive line appended to `[autoload]` block immediately after `RelicRegistry`:
```
RunStats="*res://scripts/autoloads/RunStats.gd"
```
No existing autoloads reordered. Plan 05-02 (concurrent) does not touch this line.

### `scripts/autoloads/RunData.gd` (1-line addition)

Last line of `reset_for_new_run()`:
```gdscript
RunStats.reset_run_counters()  ## Phase 5: clear per-run pick-rate counters (D-B-02).
```

### `scenes/dungeon/dungeon_scene.gd` (1-line addition)

In `_show_victory_overlay()`, immediately after `_can_move = false`:
```gdscript
Events.run_ended.emit({"victory": true, "floor": RunData.floor})  ## Phase 5 D-B-02: flush pick-rate stats on successful run.
```

## Verification

### Wave 0 RED → GREEN

`test/unit/test_run_stats.gd` — **8/8 GREEN** (was 0/8 RED on base commit 73ecc57):

```
* test_card_played_increments_per_card
* test_reset_clears_counters
* test_run_data_reset_clears_run_stats
* test_flush_writes_valid_json
* test_flush_accumulates_across_simulated_runs
* test_json_roundtrip_preserves_integer_counts
* test_flush_clears_per_run_after_write
* test_player_died_triggers_flush_to_disk
8/8 passed. 27 asserts. 0.461s
```

Stepwise progression:
- After Task 1 (RunStats.gd + project.godot): **7/8 GREEN** (`test_run_data_reset_clears_run_stats` still RED — Task 2 dependency)
- After Task 2 (RunData wiring + DungeonScene emit): **8/8 GREEN**

### Boot sanity

`godot --headless --path . --quit` exits with only the standard engine banner — no parse errors after class cache refresh. The eight autoloads (Events, GameState, RunData, MetaData, SaveManager, CardRegistry, RelicRegistry, RunStats) all load.

### Full unit suite (out-of-scope reference)

`godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://test/unit`: 176 tests, 165 passing, 11 failing. **All 11 failures belong to other plans:**
- `test_card_registry_overlay.gd` (8 failures) — Plan 05-02 RED tests for `_plus` card variants (concurrent worktree)
- `test_rest_scene_deck_mutation.gd` (1 failure) — Plan 05-04 RED test (`test_plus_card_row_disabled_predicate`)
- `test_card_registry_overlay::test_all_8_base_cards_have_plus_variant_registered` (counts under 05-02)
- Plus 1 more `_plus`-shape failure carried by 05-02's data

None of these failures are caused by Plan 03 changes. Per `<parallel_execution>` instructions, these are owned by their respective plans.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 3 — Blocking] Class cache refresh needed for `class_name CardData` / `class_name DamageEffect`**
- **Found during:** Task 1 verification (boot check)
- **Issue:** Initial `godot --headless --path . --quit` printed cached parse errors from CardRegistry/RelicRegistry referencing `CardData` and `DamageEffect` types that were defined by `class_name` declarations elsewhere. The errors persisted at the base commit (73ecc57) before any plan changes — purely a stale Godot class cache.
- **Fix:** Single `godot --headless --path . --editor --quit` invocation rebuilt `.godot/global_script_class_cache.cfg`; subsequent `--quit` boots cleanly. No file edits required.
- **Files modified:** None
- **Commit:** none (no source change)

### Auth gates
None.

### Worktree base correction
At agent start the worktree was at `e52df8b` (initial commit) instead of expected base `73ecc57`. Per `<worktree_branch_check>`, executed `git reset --hard 73ecc57` to align before any work. This was the documented startup procedure, not a deviation.

### Architectural decisions
None — plan executed as written.

## Forward Path

- **Plan 05-04 (RestScene)** is now unblocked: it can rely on `Events.card_played` accounting and `user://card_stats.json` existing after the first run-end.
- **Plan 05-05 (CARD-06 verification)** is independent and unaffected by this plan.
- `RunStats._per_run` is publicly readable from tests via `rs.get("_per_run")` — no extra accessor needed.
- `Events.run_ended` payload schema is now established as `{"victory": bool, "floor": int}` — Phase 7 victory screen may extend this dictionary additively.

## Self-Check: PASSED

Verified:
- `scripts/autoloads/RunStats.gd` exists (FOUND)
- `scripts/autoloads/RunData.gd` modified (FOUND `RunStats.reset_run_counters` in `reset_for_new_run`)
- `scenes/dungeon/dungeon_scene.gd` modified (FOUND `Events.run_ended.emit` in `_show_victory_overlay`)
- `project.godot` modified (FOUND `RunStats="*res://scripts/autoloads/RunStats.gd"`)
- Commit `af1c9e3` exists in `git log` (FOUND)
- Commit `ce45c07` exists in `git log` (FOUND)
- `test_run_stats.gd` 8/8 GREEN (VERIFIED)
