---
phase: 06-meta-progression-and-save-load
plan: 04
subsystem: meta-progression
tags: [permadeath, run-summary, data-fragments, godot, gut, autoloads, combat-scene]

# Dependency graph
requires:
  - phase: 06-meta-progression-and-save-load (plan 01)
    provides: "MetaData.award_data_fragments(n), data_fragments field, permanent_buffs dict, BUFF_CATALOG; SaveManager.save_run/save_meta schema with data_fragments and last_phase/last_scene_path"
  - phase: 06-meta-progression-and-save-load (plan 02)
    provides: "RunData.reset_for_new_run applies HP/credits buffs from MetaData.permanent_buffs; RunStats.kills_this_run counter with combat_ended listener"
  - phase: 06-meta-progression-and-save-load (plan 03)
    provides: "GameState.pending_run_outcome field; GameState.transition_to mid-run save trigger gated to _IN_RUN_PHASES; main_scene Continue handler"
provides:
  - "scenes/combat/combat_scene.gd._finalize_run(victory) — 7-step end-of-run sequence (df formula → award meta → snapshot → delete_run → reset → clear pending_room_* → transition)"
  - "Loss path in CombatScene now routes to RunSummaryScene (DEATH phase) instead of dropping back to dungeon"
  - "Floor-3 boss-victory path routes through _finalize_run(true) instead of the buggy transition_to(VICTORY, dungeon_scene.tscn)"
  - "scenes/run_summary/run_summary_scene.tscn + scripts/scenes/run_summary_scene.gd — single death/victory screen with consume-once pending_run_outcome read, header color/text by outcome, 5 stat rows, deck list, Return-to-Main-Menu button"
  - "CombatScene buff_starting_card_draw consumer: +1 card on the first PLAYER_TURN of each combat when MetaData.permanent_buffs.buff_starting_card_draw is true"
  - "test/unit/test_permadeath_flow.gd — 6 integration tests for the finalize sequence"
  - "test/unit/test_combat_starting_draw_buff.gd — 6 tests for the buff gate matrix"
affects:
  - phase-06-plan-05 (will wire buff_starting_relic + rewire reward/shop pickers to get_unlocked_pool)
  - phase-07 (UI-01 main menu wires New Run / Continue / Progression buttons; RunSummaryScene Return target stays stable)

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "consume-once GameState handoff: producer writes pending_run_outcome immediately before reset; consumer reads then assigns {} on _ready"
    - "_finalize_run order-of-ops (R-01): snapshot BEFORE reset_for_new_run, otherwise floor/deck/kills are wiped before RunSummaryScene can display them"
    - "first-turn-pending flag pattern: armed in _start_combat, consumed unconditionally inside _start_player_turn so subsequent turns never re-fire the bonus"

key-files:
  created:
    - "scenes/run_summary/run_summary_scene.tscn"
    - "scripts/scenes/run_summary_scene.gd"
    - "test/unit/test_permadeath_flow.gd"
    - "test/unit/test_combat_starting_draw_buff.gd"
  modified:
    - "scenes/combat/combat_scene.gd"

key-decisions:
  - "Snapshot pending_run_outcome BEFORE RunData.reset_for_new_run (R-01) — order documented inline as the critical step."
  - "buff_starting_card_draw is consumed on the FIRST PLAYER_TURN only via _first_player_turn_pending flag, not on every PLAYER_TURN."
  - "RunSummaryScene reads pending_run_outcome with defensive .get() defaults so the scene still renders if the dict is empty (e.g., launched directly in editor)."
  - "Loss fall-through in _on_restart_timer_timeout is `_finalize_run(false); return` with no else-wrapper — victory branches already early-return, per CONTEXT WARNING 4."
  - "Integration tests use a _simulate_finalize() helper that mirrors _finalize_run() body, avoiding CombatScene instantiation under GUT (which would require the full @onready tree)."

patterns-established:
  - "_finalize_run lives in CombatScene (not autoload) — single producer of pending_run_outcome, single deleter of run.sav at run end"
  - "Buff consumers in CombatScene use first_turn_pending flag pattern for once-per-combat effects (template for future plan-05 buff_starting_relic on DungeonScene._ready)"

requirements-completed:
  - META-01
  - META-04
  - META-05
  - META-06

# Metrics
duration: 12min
completed: 2026-05-20
---

# Phase 06 Plan 04: Permadeath finalize + RunSummaryScene + buff_starting_card_draw Summary

**CombatScene loss/boss-victory routing unified through `_finalize_run` (awards data fragments, snapshots state, deletes run.sav, resets, transitions to new RunSummaryScene), plus the buff_starting_card_draw consumer that grants +1 first-turn draw when the buff is owned.**

## Performance

- **Duration:** 12 min
- **Started:** 2026-05-20 (per env clock)
- **Completed:** 2026-05-20
- **Tasks:** 4
- **Files modified:** 1
- **Files created:** 4
- **Tests added:** 12 (6 permadeath integration + 6 buff gate)
- **Tests total after plan:** 225/225 passing (213 baseline + 12)

## Accomplishments
- Replaced the two long-standing routing bugs in `scenes/combat/combat_scene.gd`: loss no longer silently drops the run back into dungeon, and floor-3 boss kill no longer transitions to `dungeon_scene.tscn` with VICTORY phase.
- Added `_finalize_run(victory)` implementing the 7-step D-P-01/D-P-02 sequence with R-01 order-of-ops preserved.
- Created `scenes/run_summary/run_summary_scene.tscn` + controller script — the first run-terminus UI screen with floor/kills/deck/df_earned/balance and a single Return to Main Menu button.
- Wired the first half of D-B-03: `buff_starting_card_draw` now adds +1 to the initial draw on the first player turn (additive with relic bonuses, never re-fires).
- 6 permadeath integration tests + 6 buff-gate tests; full suite stays green at 225/225.

## Task Commits

Each task was committed atomically:

1. **Task 1: Add _finalize_run and route loss/boss-victory through it** — `2158697` (feat)
2. **Task 2: Create RunSummaryScene (.tscn + .gd)** — `b1def08` (feat)
3. **Task 3: Permadeath finalize integration tests** — `c509c82` (test)
4. **Task 4: Wire buff_starting_card_draw + GUT tests** — `e21233e` (feat)

## Files Created/Modified
- `scenes/combat/combat_scene.gd` — added `_finalize_run`, replaced loss/boss-victory routing, added `_first_player_turn_pending` flag + buff gate
- `scenes/run_summary/run_summary_scene.tscn` — new Control scene (Background ColorRect, TitleLabel, StatsGrid, DeckPanel/DeckListVBox, ReturnButton)
- `scripts/scenes/run_summary_scene.gd` — controller implementing D-S-01..D-S-04 (consume-once read, header text/color, 5 stat rows, deck list, Return → MAIN_MENU)
- `test/unit/test_permadeath_flow.gd` — 6 integration tests using `_simulate_finalize` helper
- `test/unit/test_combat_starting_draw_buff.gd` — 6 unit tests for the buff gate matrix + smoke test on source identifiers

## Decisions Made
- **Loss fall-through structure:** kept `_finalize_run(false); return` as a flat fall-through (no `else:` wrapper) per CONTEXT WARNING 4 — victory branches already early-return.
- **Test strategy for CombatScene-bound code:** instead of instantiating CombatScene under GUT (which would require @onready node refs to exist), Task 3 uses `_simulate_finalize()` that mirrors the body verbatim. Task 4 does the same for the buff gate plus a smoke-test that grep-verifies the live combat_scene.gd contains the required identifiers, so the contract stays in sync.
- **`_first_player_turn_pending` is cleared unconditionally** after the first draw, regardless of buff ownership — this keeps the flag's semantics simple ("has the first turn happened yet?") and means turning on the buff mid-combat via dev/test helpers cannot retroactively grant the bonus.
- **Defensive defaults in RunSummaryScene._ready:** when `pending_run_outcome` is empty (scene launched directly for art tuning), it still renders with floor=1, kills=0, deck=[], avoiding nil dereferences during iteration on the scene in the editor.

## Deviations from Plan

None — plan executed exactly as written. All four tasks landed without auto-fix triggers (no bugs found in upstream APIs, no missing critical functionality, no blocking issues, no architectural decisions surfaced).

## Issues Encountered
None.

## User Setup Required
None — no external service configuration required.

## Next Phase Readiness
- `06-05` (last plan of Phase 6) can now wire `buff_starting_relic` on `DungeonScene._ready` (mirrors the first-turn-pending pattern), rewire reward/shop/dungeon-picker call sites to `CardRegistry.get_unlocked_pool()` / `RelicRegistry.get_unlocked_pool()`, and add `_on_continue_pressed` real wiring on the main scene once Phase 7 UI lands.
- RunSummaryScene's `[Return to Main Menu]` already targets `MAIN_MENU` so Phase 7 (UI-01) can attach New Run / Continue / Progression buttons on the main_scene side without touching the summary scene.
- 225/225 GUT tests green; no flake, no skipped tests.

## Self-Check: PASSED

Verified the following before recording session state:

- `scenes/combat/combat_scene.gd` — FOUND (modified, contains `_finalize_run`, both call sites, buff flag)
- `scenes/run_summary/run_summary_scene.tscn` — FOUND
- `scripts/scenes/run_summary_scene.gd` — FOUND
- `test/unit/test_permadeath_flow.gd` — FOUND (6 test_ functions)
- `test/unit/test_combat_starting_draw_buff.gd` — FOUND (6 test_ functions)
- Commit `2158697` — FOUND (Task 1)
- Commit `b1def08` — FOUND (Task 2)
- Commit `c509c82` — FOUND (Task 3)
- Commit `e21233e` — FOUND (Task 4)
- Full GUT run — 225/225 passing, 0 failing, 0 errored

---
*Phase: 06-meta-progression-and-save-load*
*Completed: 2026-05-20*
