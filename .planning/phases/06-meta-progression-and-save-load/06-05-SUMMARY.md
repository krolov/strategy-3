---
phase: 06-meta-progression-and-save-load
plan: 05
subsystem: meta-progression
tags: [unlock-filter, permanent-buffs, picker-rewire, godot, gut, dungeon-scene, reward-scene, shop-scene]

# Dependency graph
requires:
  - phase: 06-meta-progression-and-save-load (plan 01)
    provides: "MetaData.permanent_buffs dict with buff_starting_relic key (BUFF_CATALOG entry, purchase_buff API)"
  - phase: 06-meta-progression-and-save-load (plan 02)
    provides: "CardRegistry.get_unlocked_pool() and RelicRegistry.get_unlocked_pool() — 8 base cards / 10 base relics always + unlockables when MetaData.unlocked_* contains the id"
provides:
  - "scenes/reward/reward_scene.gd._ready() reads CardRegistry.get_unlocked_pool() — get_all_ids removed from this file"
  - "scenes/shop/shop_scene.gd._generate_inventory() reads both Card/RelicRegistry.get_unlocked_pool() — get_all_ids removed from this file"
  - "scenes/dungeon/dungeon_scene.gd._assign_enemy_ids() floor-loot block reads CardRegistry.get_unlocked_pool() — get_all_ids removed from this file"
  - "scenes/dungeon/dungeon_scene.gd._ready() invokes _grant_starting_relic() under three-clause guard (buff true AND floor == 1 AND relics empty)"
  - "scenes/dungeon/dungeon_scene.gd._grant_starting_relic() helper — appends one relic id picked via RandomNumberGenerator seeded from dungeon_seed + 7777"
  - "test/unit/test_unlock_filter_in_pickers.gd — 7 GUT tests covering pool sizes, no-unlockable-leak assertions, and FileAccess grep guards on all three picker .gd files"
  - "test/unit/test_starting_relic_buff.gd — 4 GUT tests covering buff-off / buff+empty / buff+non-empty / buff+wrong-floor matrix"
affects:
  - phase-07 (progression UI: when buff_starting_relic is purchased, runs immediately receive a relic on floor 1; unlock screen affects card/relic pools without further code changes)
  - phase-08 (when unlockable_* cards/relics receive real authored content, no picker-side changes will be needed — the filter is centralized in get_unlocked_pool)

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "Pool-of-CardData/RelicData (not ids) returned from get_unlocked_pool — call sites adapt by reading .id when downstream consumers need the string"
    - "Per-feature RNG seed offset: dungeon_seed + 7777 keeps starting-relic pick deterministic per run yet decoupled from other seeded RNGs (combat/shop/reward use +floor*1000+N offsets)"
    - "FileAccess-based source grep guards in unit tests — defensive regression net that fails if a future commit reintroduces get_all_ids() at a picker site"

key-files:
  created:
    - "test/unit/test_unlock_filter_in_pickers.gd"
    - "test/unit/test_starting_relic_buff.gd"
  modified:
    - "scenes/reward/reward_scene.gd"
    - "scenes/shop/shop_scene.gd"
    - "scenes/dungeon/dungeon_scene.gd"

decisions:
  - id: D-U-04
    summary: "All pickers (reward / shop / treasure loot) call get_unlocked_pool() instead of get_all_ids()"
    rationale: "Without this rewire, the 8 placeholder unlockable cards + 5 placeholder unlockable relics registered in 06-02 leak into picks immediately. Additive-unlock contract requires unlockable_* to be invisible until MetaData.unlocked_* lists them."
  - id: D-B-03
    summary: "buff_starting_relic consumer added to DungeonScene._ready with three-clause guard"
    rationale: "Buff is purchasable in Phase 7 shop but produced no effect prior to this plan. Guards: buff flag AND floor == 1 AND relics.is_empty() — relics.is_empty() is the authoritative consume-once gate (no staircase travels down, so floor==1 alone would also suffice, but the empty guard is the contract)."
  - id: D-B-03-seed
    summary: "Starting-relic RNG seeded from RunData.dungeon_seed + 7777"
    rationale: "Plan-author discretion per D-B-03 comment. 7777 offset is distinct from existing combat/shop/reward offsets (floor * 1000 + N), keeping the starting-relic pick deterministic per run while uncorrelated with other RNG streams."

metrics:
  duration_seconds: 155
  duration_human: "~2.5 minutes"
  tasks_completed: 3
  files_modified: 3
  files_created: 2
  tests_added: 11
  tests_total_passing: 236
  completed_date: "2026-05-20"
---

# Phase 06 Plan 05: Picker Unlock Rewire + Starting Relic Buff Consumer — Summary

One-liner: Rewired reward / shop / dungeon-treasure pickers from `get_all_ids()` to `get_unlocked_pool()` (D-U-04) and wired the `buff_starting_relic` consumer into `DungeonScene._ready()` with a deterministic seeded RNG (D-B-03), closing both LOCKED Phase 6 decisions that had been silently deferred.

## What Shipped

### Task 1 — D-U-04 picker rewire (commit `5c836de`)

Replaced `CardRegistry.get_all_ids()` / `RelicRegistry.get_all_ids()` reads with `get_unlocked_pool()` at three sites:

1. **`scenes/reward/reward_scene.gd` `_ready()`** — pool is now an `Array[CardData]`, so the indexer reads `pool[idx]` directly (eliminates the redundant `CardRegistry.get_card(id)` lookup that was needed when the call returned id strings).
2. **`scenes/shop/shop_scene.gd` `_generate_inventory()`** — both card and relic loops rebuilt: extract `.id` from the picked `CardData` / `RelicData` object and stuff into the `_shop_cards` / `_shop_relics` entry dicts. Downstream `_build_card_slots` / `_build_relic_slots` continue to call `Registry.get_card(entry["id"])` / `get_relic(entry["id"])` — those id lookups still work because the registry holds every id (filtering is a query-time concern).
3. **`scenes/dungeon/dungeon_scene.gd` `_assign_enemy_ids()`** — the 30 % floor-loot branch reads `CardData.id` from the picked pool entry; empty-pool guard preserved.

Existing seeded RNG offsets (`_rng.seed = max(1, RunData.dungeon_seed + RunData.floor * 1000 + N)`) and indexing logic kept intact — tests target id-prefix filtering, not specific picks.

### Task 2 — D-B-03 `buff_starting_relic` consumer (commit `db76c92`)

Added two pieces to `scenes/dungeon/dungeon_scene.gd`:

```gdscript
## in _ready, after deck/relic-HUD wiring, before _load_floor
if (MetaData.permanent_buffs.get("buff_starting_relic", false)
        and RunData.floor == 1
        and RunData.relics.is_empty()):
    _grant_starting_relic()

func _grant_starting_relic() -> void:
    var pool: Array = RelicRegistry.get_unlocked_pool()
    if pool.is_empty():
        return
    var rng := RandomNumberGenerator.new()
    rng.seed = max(1, RunData.dungeon_seed + 7777)
    var picked: RelicData = pool[rng.randi_range(0, pool.size() - 1)]
    if picked == null:
        return
    RunData.relics.append(picked.id)
```

The block fires before `_load_floor(RunData.floor)`, so any HUD update inside `_load_floor` (e.g. `_update_relic_row()` via `_update_hud`) sees the granted relic immediately. No `Events.relic_granted` emission — that signal does not exist on `Events.gd` and the plan explicitly directs to omit it.

### Task 3 — GUT tests (commit `fb98913`)

Two new test files, totalling 11 new tests:

- **`test/unit/test_unlock_filter_in_pickers.gd` (7 tests)**
  - 4 pool-content tests: assert `pool.size() == 8` cards / `10` relics with no-unlocks, and no `unlockable_*` id leaks
  - 3 `FileAccess.get_as_text() + contains("get_all_ids()")` grep guards on `reward_scene.gd`, `shop_scene.gd`, `dungeon_scene.gd` — fail loudly if a future regression reintroduces the bad call
- **`test/unit/test_starting_relic_buff.gd` (4 tests)**
  - Tests use a private `_simulate_starting_relic_check()` helper that mirrors the full `_ready()` guard chain + `_grant_starting_relic()` body. This avoids instantiating `DungeonScene`, which depends on `@onready TileMapLayer` nodes that are nil in unit-test context.
  - Covers all four cells of the gate matrix: no buff, buff + empty, buff + non-empty (re-entry), buff + wrong floor

## Verification

| Gate | Result |
| --- | --- |
| Task 1 grep gate (`get_unlocked_pool()` present, `get_all_ids()` absent on three files) | PASS |
| Task 2 grep gate (`buff_starting_relic`, `_grant_starting_relic`, `RelicRegistry.get_unlocked_pool()`, `RunData.relics.is_empty()`, `RunData.floor == 1`) | PASS |
| Task 3 file presence + `test_` count gates (>=7 / >=4) | PASS |
| Full GUT suite `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://test/unit -gexit` | **236 / 236 passing** (was 225, +11 new) |

## Deviations from Plan

None — plan executed exactly as written.

## Commits

| Hash | Subject |
| --- | --- |
| `5c836de` | fix(06-05): rewire reward/shop/treasure pickers to get_unlocked_pool() (D-U-04) |
| `db76c92` | feat(06-05): wire buff_starting_relic consumer in DungeonScene._ready (D-B-03) |
| `fb98913` | test(06-05): add GUT tests for D-U-04 picker rewire + D-B-03 starting relic |

## Self-Check: PASSED

- `scenes/reward/reward_scene.gd` FOUND, contains `CardRegistry.get_unlocked_pool()`, no `CardRegistry.get_all_ids()`
- `scenes/shop/shop_scene.gd` FOUND, contains both `CardRegistry.get_unlocked_pool()` and `RelicRegistry.get_unlocked_pool()`, no `*get_all_ids()`
- `scenes/dungeon/dungeon_scene.gd` FOUND, contains `CardRegistry.get_unlocked_pool()`, `buff_starting_relic`, `_grant_starting_relic`, no `CardRegistry.get_all_ids()`
- `test/unit/test_unlock_filter_in_pickers.gd` FOUND, 7 `test_` functions
- `test/unit/test_starting_relic_buff.gd` FOUND, 4 `test_` functions
- All three commit hashes present in `git log --oneline`
- All 236 GUT tests pass
