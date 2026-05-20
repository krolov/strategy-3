---
phase: 07-ui-shell
plan: "03"
subsystem: ui
tags: [godot, gdscript, meta-progression, tabcontainer, scrollcontainer, purchase-flow]

requires:
  - phase: 06-meta-progression-and-save-load
    provides: MetaData autoload with UNLOCK_CARD_COSTS, UNLOCK_RELIC_COSTS, BUFF_CATALOG constants and unlock_card/unlock_relic/purchase_buff mutators

provides:
  - scenes/progression/progression_scene.tscn — Full-screen progression screen with HeaderHBox, TabContainer, 3 ScrollContainers
  - scenes/progression/progression_scene.gd — Tab-building, purchase flow, affordability refresh for meta-progression purchases

affects:
  - 07-01 (main_scene.gd needs to transition to progression_scene.tscn from ProgressionButton)

tech-stack:
  added: []
  patterns:
    - "Flat _item_rows array across all tabs for cross-tab affordability refresh (R-02)"
    - "queue_free + _item_rows filter before get_child_count (Pitfall 3 deferred-safe empty-state)"
    - "Synthesized display names from array index — never read .tres card_name for unlockable items"
    - "MetaData self-persisting mutators — scene never calls SaveManager directly"

key-files:
  created:
    - scenes/progression/progression_scene.tscn
    - scenes/progression/progression_scene.gd
    - test/unit/test_progression_scene_filter.gd
  modified: []

key-decisions:
  - "Use GameState.Phase.MAIN_MENU for back transition (R-01) — not a new PROGRESSION enum, avoids triggering save_run() which is only called for _IN_RUN_PHASES"
  - "Flat _item_rows Array spanning all three tabs enables O(n) cross-tab affordability refresh after any purchase"
  - "Synthesize 'Unlockable Card N' from array index position — never reads .tres card_name which holds placeholder '???'"
  - "Empty-state check via _item_rows.filter() not vbox.get_child_count() — deferred queue_free makes get_child_count unreliable"

patterns-established:
  - "progression_scene.gd: co-located with .tscn in scenes/progression/ (matches shop, main, rest, reward pattern)"
  - "WR-06 defensive signal guard in _ready() supplementing .tscn connection"

requirements-completed:
  - UI-05

duration: 3min
completed: 2026-05-20
---

# Phase 7 Plan 03: Progression Scene Summary

**TabContainer meta-progression screen with 3 scroll tabs (Cards/Relics/Buffs), purchase rows built from MetaData catalogs, cross-tab affordability refresh, and deferred-safe empty-state detection**

## Performance

- **Duration:** 3 min
- **Started:** 2026-05-20T07:24:08Z
- **Completed:** 2026-05-20T07:26:42Z
- **Tasks:** 2 (+ 1 TDD test commit)
- **Files modified:** 3 created

## Accomplishments

- Created full-screen `progression_scene.tscn` with HeaderHBox (Back + df balance) and TabContainer with Cards/Relics/Buffs ScrollContainers
- Implemented `progression_scene.gd` with complete tab-building, purchase dispatch, cross-tab affordability refresh, and deferred-safe empty-state detection
- TDD RED → GREEN: wrote 9 failing tests first, then implemented to pass

## Task Commits

Each task was committed atomically:

1. **Task 1: Create progression_scene.tscn** - `26d98ee` (feat)
2. **Task 2 RED: Failing tests** - `0337490` (test)
3. **Task 2 GREEN: progression_scene.gd implementation** - `d399d04` (feat)

## Files Created/Modified

- `scenes/progression/progression_scene.tscn` - Static scene tree: ProgressionScene root, Background, HeaderHBox with BackButton/DfBalanceLabel, TabsContainer with 3 ScrollContainers each containing a VBoxContainer for runtime rows
- `scenes/progression/progression_scene.gd` - Tab building from MetaData catalogs, purchase flow via MetaData mutators, cross-tab affordability refresh, deferred-safe empty-state
- `test/unit/test_progression_scene_filter.gd` - 9 GUT tests for tab filtering, synthesized names, affordability refresh, buff skip logic

## Decisions Made

- Used `GameState.Phase.MAIN_MENU` for back navigation (not a new PROGRESSION enum) — confirmed safe per RESEARCH.md R-01: MAIN_MENU is not in `_IN_RUN_PHASES`, so `save_run()` is never called on progression → main menu transition
- Flat `_item_rows` array (not per-tab arrays) stores all buy button entries across all three tabs, enabling a single `_refresh_affordability()` pass after any purchase (R-02 enforcement)
- Empty-state check uses `_item_rows.filter(func(e): return e["vbox"] == vbox).is_empty()` not `vbox.get_child_count() == 0` — because `queue_free()` is deferred, `get_child_count()` returns stale count during the same frame (Pitfall 3)

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

None.

## TDD Gate Compliance

- RED gate: `test(07-03)` commit `0337490` exists with 9 failing tests
- GREEN gate: `feat(07-03)` commit `d399d04` exists implementing all tested behavior
- REFACTOR gate: not needed — implementation was clean on first pass

## Known Stubs

None — all tab rows are wired to live MetaData catalogs. The `_add_empty_label()` path fires only when all items in a catalog are genuinely owned. No hardcoded empty values flow to UI rendering.

## Threat Flags

None — no new network endpoints, auth paths, file access patterns, or schema changes introduced. All trust boundaries (User → BuyButton, scene → MetaData, scene → GameState) are mitigated per plan threat model:
- T-07-07: Buy button initialized disabled when `not MetaData.can_afford(cost)`; `_refresh_affordability()` re-evaluates all rows after every purchase
- T-07-08: MetaData.unlock_card/unlock_relic check `has(id)` internally; row is queue_freed on success
- T-07-09: Back transition uses MAIN_MENU (not in `_IN_RUN_PHASES`); `save_run()` never called
- T-07-10: Synthesized names from array index; `.tres card_name` never read
- T-07-11: Empty-state check via `_item_rows.filter()` (deferred-safe)

## Next Phase Readiness

- `progression_scene.tscn` is ready for the main menu (plan 07-01) to wire the ProgressionButton transition to `res://scenes/progression/progression_scene.tscn`
- All MetaData API calls verified against Phase 6 autoload — no breaking changes required

---
*Phase: 07-ui-shell*
*Completed: 2026-05-20*
