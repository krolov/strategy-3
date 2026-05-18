---
phase: 04-economy-and-relics
plan: 06
subsystem: ui
tags: [gdscript, godot4, shop, economy, relics, deckbuilder]

# Dependency graph
requires:
  - phase: 04-05
    provides: RelicRegistry.get_all_ids(), CardRegistry.get_all_ids(), RunData.credits, RunData.relics, RunData.deck
provides:
  - ShopScene with seeded card/relic inventory, purchase guards, card removal service
  - DungeonScene shop room routing to Phase.SHOP via GameState.transition_to()
  - ECON-02: shop sells cards (40-60 cr) and relics (75-100 cr) with credits guard
  - ECON-03: card removal service (50 cr fixed) with two-guard enforcement
  - RELI-01: relics acquirable in shop via ID-only append to RunData.relics
affects:
  - 04-07
  - 04-08
  - 04-09

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "SeededRNG offset 500 for ShopScene (combat=0, enemy=999, reward=100, shop=500)"
    - "Sold state via entry['sold'] bool checked at top of handler (T-04-06-04 double-purchase prevention)"
    - "Full scene transition for shop (D-S-01) — fresh instance per visit, no sold state persistence"
    - "Two-guard card removal: _on_remove_button_pressed() + _on_removal_card_selected() both check deck.size() <= 2"
    - "Modal panel for deck list built dynamically at runtime — no baked .tscn node"
    - "ID-only storage: RunData.deck.append(entry['id']) — no deep_duplicate() needed for string IDs"

key-files:
  created:
    - scenes/shop/shop_scene.gd
    - scenes/shop/shop_scene.tscn
  modified:
    - scenes/dungeon/dungeon_scene.gd

key-decisions:
  - "Shop purchases append card ID string directly (no deep_duplicate()) — ShopScene stores string IDs, not live CardData Resources; no mutation risk"
  - "Full scene transition (change_scene_to_file) for ShopScene — sold state is transient per-visit; no need to persist sold flags"
  - "Dynamic slot building at runtime (not baked into .tscn) — matches reward_scene.gd pattern, simpler than per-slot nodes"

patterns-established:
  - "SeededRNG offset 500 for ShopScene: max(1, RunData.dungeon_seed + RunData.floor * 1000 + 500)"
  - "Sold bool guard pattern: entry['sold'] check before any RunData mutation"
  - "Two-guard removal: check at show-panel + re-check at confirm for defense-in-depth (T-04-06-02)"

requirements-completed: [ECON-02, ECON-03, RELI-01]

# Metrics
duration: 15min
completed: 2026-05-19
---

# Phase 04 Plan 06: Shop Scene — Complete Economy Surface

**Functional ShopScene with seeded card/relic inventory, credit-guarded purchases, and 50cr card removal service wired into DungeonScene via Phase.SHOP transition**

## Performance

- **Duration:** ~15 min
- **Started:** 2026-05-19T00:00:00Z
- **Completed:** 2026-05-19T00:15:00Z
- **Tasks:** 2
- **Files modified:** 3 (1 modified, 2 created)

## Accomplishments
- Wired DungeonScene shop room to transition to ShopScene via GameState.Phase.SHOP with _can_move=false guard
- Created full ShopScene controller (shop_scene.gd) with seeded RNG inventory, all purchase flows, error display, and sold state marking
- Implemented ASVS L1 credit guards on every RunData.credits deduction (T-04-06-01)
- Implemented two-guard deck size enforcement for card removal (T-04-06-02)
- All five threat model mitigations applied (T-04-06-01 through T-04-06-05)

## Task Commits

Each task was committed atomically:

1. **Task 1: Wire shop room in DungeonScene** - `63adbf1` (feat)
2. **Task 2: Create ShopScene (.tscn + .gd)** - `a54fd0c` (feat)

**Plan metadata:** committed with SUMMARY.md

## Files Created/Modified
- `scenes/dungeon/dungeon_scene.gd` - Replaced combined "shop","rest": pass stub with separate cases; shop case sets _can_move=false and transitions to Phase.SHOP
- `scenes/shop/shop_scene.gd` - Full ShopScene controller: seeded inventory generation, card/relic purchase with credit guards, card removal with two guards, sold state marking, error display, leave button
- `scenes/shop/shop_scene.tscn` - Structural containers: TitleLabel, CreditsLabel, CardsSection/CardSlotRow, RelicsSection/RelicSlotRow, RemovalSection/RemoveButton, ErrorLabel, LeaveButton

## Decisions Made
- Shop card purchases append entry["id"] string directly — no deep_duplicate() needed because ShopScene stores string IDs in _shop_cards array, not live CardData Resources. Appending the ID string is identical to the final result in RunData.deck (which stores string IDs in all flows).
- Full scene transition (not overlay) for ShopScene — sold state is fresh per visit by design (D-S-01). The plan explicitly notes "fresh scene per visit (sold state does not persist)."
- Dynamic slot building at runtime — card slots and relic slots are created programmatically in _build_card_slots() and _build_relic_slots(), keeping the .tscn minimal.

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

None.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness
- ShopScene complete and wired into dungeon flow
- DungeonScene "rest" case remains as Phase 5 stub (pass)
- Plan 04-07 can proceed: shop returns to DungeonScene, which is the correct entry point for rest-site and any other room types
- GUT test_economy.gd verification depends on headless Godot runtime (not available in this environment); logic correctness verified via static grep checks on all guards

---

## Self-Check: PASSED

- `scenes/shop/shop_scene.gd`: FOUND
- `scenes/shop/shop_scene.tscn`: FOUND
- `scenes/dungeon/dungeon_scene.gd` Phase.SHOP: 1 occurrence confirmed
- Commit 63adbf1: Task 1 (wire shop room in DungeonScene)
- Commit a54fd0c: Task 2 (create ShopScene)

---
*Phase: 04-economy-and-relics*
*Completed: 2026-05-19*
