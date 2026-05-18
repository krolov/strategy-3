---
phase: 04-economy-and-relics
plan: "04"
subsystem: cards
tags: [godot, gdscript, card-data, resource, tres, card-registry]

# Dependency graph
requires:
  - phase: 04-02
    provides: CardRegistry with get_all_ids() and 2 starter cards (strike, defend)
provides:
  - 6 new card .tres files (fireball, iron_wave, quick_slash, heavy_blow, body_slam, shrug_it_off)
  - CardRegistry._ready() preloads all 8 cards at boot
  - Meaningful card pool for RewardScene and ShopScene random 3-card selections
affects:
  - 04-05
  - 04-06
  - 04-07

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "Resource-per-card: each card definition is a standalone .tres file with ext_resource script refs and sub_resource effects"
    - "UID naming convention: uid://card04<shortname> for Phase 4 cards"

key-files:
  created:
    - data/cards/fireball.tres
    - data/cards/iron_wave.tres
    - data/cards/quick_slash.tres
    - data/cards/heavy_blow.tres
    - data/cards/body_slam.tres
    - data/cards/shrug_it_off.tres
  modified:
    - scripts/autoloads/CardRegistry.gd

key-decisions:
  - "body_slam simplified to DamageEffect(amount=7) — block-as-damage-bonus requires RunState.block access in effect, deferred to future card design pass"
  - "Null guard added to register_card() per threat model T-04-04-01 mitigate disposition"

patterns-established:
  - "CardEffect composition: multi-effect cards use load_steps=N+2 and multiple sub_resource blocks, effects Array includes all SubResource refs"

requirements-completed:
  - CARD-03
  - CARD-04

# Metrics
duration: 10min
completed: 2026-05-19
---

# Phase 04 Plan 04: Card Pool Expansion Summary

**6 new CardData .tres files (fireball, iron_wave, quick_slash, heavy_blow, body_slam, shrug_it_off) registered in CardRegistry — pool grows from 2 to 8 cards for reward/shop variety**

## Performance

- **Duration:** ~10 min
- **Started:** 2026-05-19T00:00:00Z
- **Completed:** 2026-05-19T00:10:00Z
- **Tasks:** 2
- **Files modified:** 7

## Accomplishments

- Created 6 new card .tres files following exact strike/defend format with unique UIDs
- iron_wave demonstrates multi-effect card composition (DamageEffect + BlockEffect)
- CardRegistry._ready() extended to preload all 8 cards; get_all_ids() now returns 8 IDs
- Null guard added to register_card() to push_error on null CardData (threat T-04-04-01)

## Task Commits

Each task was committed atomically:

1. **Task 1: Create 6 new card .tres files** - `27a1b29` (feat)
2. **Task 2: Register all 8 cards in CardRegistry._ready()** - `9909fe9` (feat)

## Files Created/Modified

- `data/cards/fireball.tres` - Attack card, cost 2, DamageEffect(amount=8)
- `data/cards/iron_wave.tres` - Combo card, cost 1, DamageEffect(4) + BlockEffect(4)
- `data/cards/quick_slash.tres` - Zero-cost attack, DamageEffect(amount=3)
- `data/cards/heavy_blow.tres` - Heavy attack, cost 2, DamageEffect(amount=14)
- `data/cards/body_slam.tres` - Attack card, cost 1, DamageEffect(amount=7)
- `data/cards/shrug_it_off.tres` - Block card, cost 1, BlockEffect(amount=10)
- `scripts/autoloads/CardRegistry.gd` - Extended _ready() with 6 new load+register calls; null guard in register_card()

## Decisions Made

- `body_slam` simplified to flat DamageEffect(7) — the classic Body Slam deals damage equal to current block, which requires RunState.block at effect resolution time; deferred to future card mechanics pass to avoid over-engineering now
- Null guard in `register_card()` promoted from threat model note to implemented mitigation (Rule 2 — missing critical functionality per T-04-04-01 disposition "mitigate")

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 2 - Missing Critical] Added null guard in register_card()**
- **Found during:** Task 2 (CardRegistry extension)
- **Issue:** Threat model T-04-04-01 disposition was "mitigate" — plan described the risk but didn't explicitly add the guard code
- **Fix:** Added `if card == null: push_error(...); return` at top of register_card()
- **Files modified:** scripts/autoloads/CardRegistry.gd
- **Verification:** Code review — null path exits early, _cards dict never receives null value
- **Committed in:** 9909fe9 (Task 2 commit)

---

**Total deviations:** 1 auto-fixed (1 missing critical)
**Impact on plan:** Null guard is defensive programming required by threat model. No scope creep.

## Issues Encountered

None - plan executed cleanly. All 8 cards follow identical .tres format; UIDs are unique.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- Card pool (8 cards) is ready for RewardScene random 3-card selection (D-CR-02)
- CardRegistry.get_all_ids() returns 8 IDs for ShopScene pool sampling
- Multi-effect card pattern (iron_wave) is established for future cards needing combined effects

---
*Phase: 04-economy-and-relics*
*Completed: 2026-05-19*
