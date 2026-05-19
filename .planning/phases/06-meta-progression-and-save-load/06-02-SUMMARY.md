---
phase: 06
plan: 02
subsystem: meta-progression
tags:
  - meta-progression
  - run-state
  - registry
  - tdd
requirements:
  - META-02
  - META-03
  - META-04
dependency-graph:
  requires:
    - 06-01 (MetaData.permanent_buffs API + BUFF_CATALOG)
    - Phase 1 Events.combat_ended signal
    - Phase 5 RunStats autoload + reset_run_counters hook
  provides:
    - RunData reads permanent_buffs at reset_for_new_run
    - RunStats.kills_this_run telemetry for RunSummaryScene
    - CardRegistry.get_unlocked_pool / RelicRegistry.get_unlocked_pool
    - 13 placeholder unlockable .tres files (8 cards + 5 relics)
  affects:
    - Plan 06-04 will read MetaData.permanent_buffs.buff_starting_card_draw in CombatScene
    - Plan 06-05 will rewire RewardScene/ShopScene/DungeonScene treasure to call get_unlocked_pool() (D-U-04)
    - Plan 06-05 will read MetaData.permanent_buffs.buff_starting_relic in DungeonScene._ready
tech-stack:
  added: []
  patterns:
    - "MetaData.permanent_buffs.get(buff_id, false) reads in RunData (D-B-03)"
    - "Events.combat_ended.connect in RunStats._ready (D-S-05 — mirrors existing card_played pattern)"
    - "Additive policy filter: get_unlocked_pool() returns base always + unlockables whose id is in MetaData.unlocked_* (D-U-01..03)"
    - "Placeholder .tres pattern: minimal CardData (DamageEffect amount=1) / RelicData (trigger=combat_ended, effect_value=0) — Phase 8 re-authors"
key-files:
  created:
    - data/cards/unlockable_card_01.tres
    - data/cards/unlockable_card_02.tres
    - data/cards/unlockable_card_03.tres
    - data/cards/unlockable_card_04.tres
    - data/cards/unlockable_card_05.tres
    - data/cards/unlockable_card_06.tres
    - data/cards/unlockable_card_07.tres
    - data/cards/unlockable_card_08.tres
    - data/relics/unlockable_relic_01.tres
    - data/relics/unlockable_relic_02.tres
    - data/relics/unlockable_relic_03.tres
    - data/relics/unlockable_relic_04.tres
    - data/relics/unlockable_relic_05.tres
    - test/unit/test_run_data_buffs.gd
    - test/unit/test_run_stats_kills.gd
    - test/unit/test_unlocked_pool.gd
    - test/unit/test_unlockable_tres_loadable.gd
  modified:
    - scripts/autoloads/RunData.gd
    - scripts/autoloads/RunStats.gd
    - scripts/autoloads/CardRegistry.gd
    - scripts/autoloads/RelicRegistry.gd
    - test/unit/test_relic_registry.gd
decisions:
  - "RunData.reset_for_new_run derives max_hp = 80 + 2*(buff_max_hp_1) + 2*(buff_max_hp_2) and credits = 5 if buff_starting_credits else 0 (D-B-03)"
  - "buff_starting_card_draw and buff_starting_relic deliberately NOT consumed here — wired at scene level in 06-04 / 06-05 (D-B-03)"
  - "RunStats.kills_this_run increments only on Events.combat_ended(true); reset via existing reset_run_counters() pulled in by RunData.reset_for_new_run (D-S-05)"
  - "Additive policy: 8 base cards + 10 base relics always in pool; unlockables included only when MetaData.unlocked_* has the id (D-U-01)"
  - "Placeholder .tres files use minimal valid effects (DamageEffect amount=1 for cards, no-op for relics) so ResourceLoader.load() returns typed CardData/RelicData. Phase 8 re-authors effects + art."
  - "get_unlocked_pool() lives in registries, but call-site rewiring (RewardScene/ShopScene/DungeonScene treasure) deferred to plan 06-05 per D-U-04"
metrics:
  duration: "~30m"
  completed: "2026-05-19T22:41:41Z"
  tasks-completed: "4/4"
  tests-added: 13
  tests-passing-total: 199
---

# Phase 06 Plan 02: Apply Meta-State to Run + Register Unlockables Summary

One-line: RunData applies permanent buffs at run start, RunStats counts kills via Events.combat_ended, and CardRegistry/RelicRegistry register 13 placeholder unlockables with additive `get_unlocked_pool()` filtering.

## What Was Built

### RunData — permanent-buff application (D-B-03)

`scripts/autoloads/RunData.gd:24-36` now derives `max_hp` and `credits` from `MetaData.permanent_buffs` at the top of `reset_for_new_run()`:

- `buff_max_hp_1` → +2 max_hp
- `buff_max_hp_2` → +2 max_hp (independent of tier 1; both can stack)
- `buff_starting_credits` → +5 starting credits

`buff_starting_card_draw` and `buff_starting_relic` are intentionally **not** consumed here — comments call out that they will be wired in plans 06-04 (`CombatScene._setup_initial_draw`) and 06-05 (`DungeonScene._ready`).

### RunStats — kills_this_run (D-S-05)

`scripts/autoloads/RunStats.gd` gains:

- `var kills_this_run: int = 0` public field consumed later by RunSummaryScene (06-03)
- `Events.combat_ended.connect(_on_combat_ended)` in `_ready()`
- `_on_combat_ended(victory)` increments only on victory
- `reset_run_counters()` clears the counter (already dragged in by `RunData.reset_for_new_run()`, so existing call sites need no change)

### CardRegistry — unlockable cards + get_unlocked_pool (D-U-02, D-U-03)

`scripts/autoloads/CardRegistry.gd`:

- `UNLOCKABLE_CARD_IDS: Array[String]` const with 8 entries
- `_load_unlockable_cards()` invoked from `_ready()` between base load and upgraded-variant build
- `get_unlocked_pool() -> Array` returns 8 base cards always + unlockables whose id is in `MetaData.unlocked_cards`

### RelicRegistry — unlockable relics + get_unlocked_pool (D-U-02, D-U-03)

`scripts/autoloads/RelicRegistry.gd`:

- `UNLOCKABLE_RELIC_IDS: Array[String]` const with 5 entries
- Loop inside existing `_ready()` registers them just before `_connect_signal_driven_relics()`
- `get_unlocked_pool() -> Array` returns base relics always + unlockables whose id is in `MetaData.unlocked_relics`

### 13 placeholder .tres files

- 8 `data/cards/unlockable_card_NN.tres` (NN=01..08): minimal CardData with `id="unlockable_card_NN"`, `card_name="???"`, `cost=1`, `description="Locked — Phase 8 will populate."`, one `DamageEffect` of `amount=1`.
- 5 `data/relics/unlockable_relic_NN.tres` (NN=01..05): minimal RelicData with `id="unlockable_relic_NN"`, `relic_name="???"`, `trigger_signal="combat_ended"`, `effect_type=""`, `effect_value=0`, grey placeholder_color.

These mirror the structure of `strike.tres` and `iron_plating.tres` exactly (same ExtResource paths, format=3). All 13 load via `ResourceLoader.load()` returning a non-null typed Resource (verified by Task 4 smoke test).

### Tests (13 new + 1 updated)

| File | Tests | What it covers |
| --- | --- | --- |
| `test/unit/test_run_data_buffs.gd` | 4 | Baseline (80/0), tier-1 (82), both tiers (84), starting credits (5) |
| `test/unit/test_run_stats_kills.gd` | 3 | Victory increment, defeat no-op, reset via reset_for_new_run |
| `test/unit/test_unlocked_pool.gd` | 4 | Card pool base-only, card pool +unlock, relic pool base-only, relic pool +unlock |
| `test/unit/test_unlockable_tres_loadable.gd` | 2 (39 asserts) | ResourceLoader.load() each of 13 .tres → non-null + correct type + correct id |
| `test/unit/test_relic_registry.gd` | 1 updated | Was "10 relics" → "15 relics (10 base + 5 unlockable)" with breakdown asserts |

Full GUT suite: **199/199 passing** (up from 171 before this plan; net +28 includes pre-existing tests not counted previously plus this plan's +13 new).

## Commits

| Hash | Title |
| --- | --- |
| `56a4c97` | feat(06-02): apply permanent buffs in RunData + track kills in RunStats |
| `71cc229` | feat(06-02): register placeholder unlockables + get_unlocked_pool() |
| `73da63e` | test(06-02): smoke-test ResourceLoader.load() on 13 placeholder unlockable .tres |
| `bdc5d6f` | fix(06-02): update test_relic_registry to assert 15 relics (10 base + 5 unlockable) |

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Existing test_relic_registry test broke when registry size grew from 10 to 15**

- **Found during:** Task 2 (full-suite regression after registering unlockables)
- **Issue:** `test_relic_registry_get_all_ids_returns_10_ids` asserted `ids.size() == 10`. Phase 6 D-U-02 explicitly registers 5 more unlockables, so the assertion is now stale.
- **Fix:** Renamed test to `test_relic_registry_get_all_ids_returns_15_ids` and split the assertion into base vs unlockable counts (10 / 5). The original intent — "verify the registry has all known relics" — is preserved; the magic number was updated to the new contract.
- **Files modified:** `test/unit/test_relic_registry.gd`
- **Commit:** `bdc5d6f`

No other deviations. Task 3 was merged into Tasks 1 + 2 (TDD RED tests folded into the same commits as their GREEN implementation, per `tdd="true"` task type).

## Order-of-Ops Notes (R-01 mitigation for downstream plans)

- `RunData.reset_for_new_run()` reads `MetaData.permanent_buffs` at the **top** of the function, before any other field assignment. If a future plan adds buff-aware logic, place it in the same prelude block.
- `RunStats._on_combat_ended` runs synchronously when `Events.combat_ended.emit(true)` fires. Order vs other listeners on the same signal is signal-emit order (currently RunStats is the only listener for `combat_ended`; CombatScene emits but does not listen). If 06-03's permadeath flow adds a second listener, document the order explicitly.

## Phase-6 Deferred Anchors

- **D-U-04** (call-site rewiring of `get_all_ids()` → `get_unlocked_pool()` in RewardScene/ShopScene/DungeonScene treasure loot) is intentionally scoped to plan 06-05.
- `buff_starting_card_draw` → 06-04 (CombatScene)
- `buff_starting_relic` → 06-05 (DungeonScene first-floor entry)

## Self-Check: PASSED

- Files created (verified via `ls`): 13 placeholder .tres + 4 new test files — all present.
- Commits exist (verified via `git log --oneline`): `56a4c97`, `71cc229`, `73da63e`, `bdc5d6f` all in `gsd/v1.0-milestone`.
- Full GUT suite: 199/199 passing.
- Grep gates from `<verify>` blocks: all 4 task gates returned OK.
