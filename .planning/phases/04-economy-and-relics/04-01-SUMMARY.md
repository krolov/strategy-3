---
phase: 04-economy-and-relics
plan: 01
subsystem: test-infrastructure
tags: [tdd, gut, relics, economy, wave-0]
dependency_graph:
  requires: []
  provides: [test_relic_registry.gd, test_economy.gd]
  affects: [04-02-PLAN.md, 04-03-PLAN.md]
tech_stack:
  added: []
  patterns: [GUT-extends-GutTest, before_each-reset, dict-mock-entity]
key_files:
  created:
    - test/unit/test_relic_registry.gd
    - test/unit/test_economy.gd
  modified: []
decisions:
  - "Wave 0 RED tests establish contracts before any implementation exists"
  - "Dict mock entity used for apply_combat_start_effects tests (no scene needed)"
  - "RunData.credits (not gold) used throughout — tests will FAIL until Plan 02 renames the field"
metrics:
  duration: 79s
  completed: 2026-05-18
---

# Phase 4 Plan 01: Wave 0 GUT Test Scaffolds — Relic Registry and Economy

One-liner: Wave 0 RED test scaffolds for RelicRegistry (12 tests) and credits economy (8 tests) establishing contracts before any implementation.

## What Was Built

Two GUT test files that define the required API contracts for Phase 4 economy and relic subsystems. Both files are intentionally RED — they reference `RelicRegistry`, `RelicData`, and `RunData.credits` which do not exist yet. Subsequent wave plans will make these tests pass.

### test/unit/test_relic_registry.gd (12 tests)

Covers RELI-01, RELI-02, and D-R-01 (lucky_coin signal integration):

- `test_iron_plating_loads_correctly` — RelicData .tres field contract (id, trigger_signal, effect_type, effect_value)
- `test_all_10_relics_have_unique_ids` — all 10 .tres files load with unique IDs (RELI-02)
- `test_relic_registry_get_relic_returns_iron_plating` — lookup by ID returns correct relic_name
- `test_relic_registry_get_relic_returns_null_for_unknown` — unknown ID returns null (null-safety)
- `test_relic_registry_get_all_ids_returns_10_ids` — pool size enforcement
- `test_apply_combat_start_effects_adds_block_from_iron_plating` — dict-mock entity receives 4 block
- `test_apply_combat_start_effects_adds_strength_from_berserker_ring` — dict-mock entity receives 1 strength
- `test_apply_combat_start_effects_heals_hp_from_blood_chalice` — heal adds 3 HP
- `test_apply_combat_start_effects_does_not_exceed_max_hp` — heal clamps at max_hp
- `test_no_active_relics_does_not_crash` — empty relics array is safe
- `test_lucky_coin_room_entered_adds_5_credits` — D-R-01 signal wiring (RED until Plan 03)
- `test_lucky_coin_room_entered_does_not_fire_when_not_held` — relic not in RunData.relics has no effect

### test/unit/test_economy.gd (8 tests)

Covers ECON-01, ECON-02, ECON-03, CARD-04, CARD-03:

- `test_credit_award_increments_credits` — direct RunData.credits mutation works (ECON-01)
- `test_credit_award_accumulates_correctly` — multiple awards stack correctly
- `test_shop_purchase_deducts_credits` — exact deduction math (ECON-02)
- `test_shop_cannot_go_negative` — guard condition for insufficient credits
- `test_card_removal_deducts_50_credits_and_shrinks_deck` — 50 cr fixed cost + deck.erase() (ECON-03)
- `test_card_removal_blocked_when_deck_too_small` — min-deck guard (deck.size() <= 2 blocks removal)
- `test_floor_loot_flag_set_means_loot_card_id_non_empty` — room dict structure contract (CARD-04)
- `test_deep_duplicate_adds_card_to_deck` — deep_duplicate() returns independent instance, deck grows (CARD-03)

## Deviations from Plan

None - plan executed exactly as written.

The provided code templates in the plan were used verbatim. Tab indentation was applied throughout both files to match the existing GDScript test file conventions observed in `test_card_resources.gd` and `test_save_manager.gd`.

## TDD Gate Compliance

This is a Wave 0 plan — only the RED phase is expected. No GREEN or REFACTOR commits are required for this plan. The RED commits are:

- `8f0019d` — `test(04-01): add RED GUT test scaffold for relic registry`
- `56cbb6e` — `test(04-01): add RED GUT test scaffold for credits economy`

GREEN gate will be satisfied by Plans 02 and 03 (RelicData/RelicRegistry implementation and RunData.credits rename).

## Known Stubs

None. Both files are pure test scaffolds with no stubbed data flows — they reference future contracts but contain no placeholder return values.

## Threat Flags

No new security-relevant surfaces introduced. Test files only mutate in-memory autoload state (`RunData.relics`, `RunData.credits`) and are isolated by `before_each()` reset. Both threat model entries (T-04-01-01, T-04-01-02) accepted per the plan's threat register.

## Self-Check: PASSED

- FOUND: test/unit/test_relic_registry.gd
- FOUND: test/unit/test_economy.gd
- FOUND commit: 8f0019d (test_relic_registry.gd)
- FOUND commit: 56cbb6e (test_economy.gd)
- test_relic_registry.gd: 12 test methods (required >= 11) PASS
- test_economy.gd: 8 test methods (required >= 8) PASS
- RunData.credits references in test_economy.gd: 17 (required >= 3) PASS
