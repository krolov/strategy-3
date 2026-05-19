---
phase: 05-card-upgrades-and-balance
plan: 02
subsystem: card-registry
tags: [godot, card-registry, overlay, resource, balance]
dependency_graph:
  requires:
    - Plan 05-01 (Wave 0 RED tests: test/unit/test_card_registry_overlay.gd)
    - scripts/resources/card_data.gd (CardData.deep_duplicate)
    - scripts/resources/effects/damage_effect.gd
    - scripts/resources/effects/block_effect.gd
  provides:
    - CardRegistry boot-time overlay assembly (`<base_id>_plus` variants)
    - GameState.Phase.REST enum slot (consumed later by Plan 05-04 scene wiring)
    - 8 _plus CardData variants with Balance Cheatsheet values
  affects:
    - Future Plan 05-03 (RewardScene "Upgrade vs. New Card" choice — consumes _plus ids)
    - Future Plan 05-04 (RestScene wiring against Phase.REST)
tech_stack:
  added: []
  patterns:
    - "Overlay merge with field-level sentinels (D-U-01..05)"
    - "Boot-time variant assembly inside CardRegistry._ready()"
    - "Sentinel contract: -1 / '' / is_empty() / null = inherit; otherwise override"
    - "Wholesale effect replacement (no element-wise merge) with deep-duplicate"
key_files:
  created:
    - data/cards/strike.upgrade.tres
    - data/cards/defend.upgrade.tres
    - data/cards/fireball.upgrade.tres
    - data/cards/iron_wave.upgrade.tres
    - data/cards/quick_slash.upgrade.tres
    - data/cards/heavy_blow.upgrade.tres
    - data/cards/body_slam.upgrade.tres
    - data/cards/shrug_it_off.upgrade.tres
  modified:
    - scripts/autoloads/CardRegistry.gd
    - scripts/autoloads/GameState.gd
decisions:
  - "Cost sentinel is -1 (not 0): quick_slash legitimately costs 0, so 0 must be a valid override value"
  - "Overlay effects: non-empty wholesale replaces base effects (D-U-05); no element-wise merge to keep semantics predictable"
  - "Deep-duplicate each overlay CardEffect on copy so two _plus variants cannot share a CardEffect instance even if a future overlay reuses one via ext_resource"
  - "Force result.id = '<base_id>_plus' inside _build_upgraded_variant rather than authoring it in the .tres files — keeps the id derivation single-sourced and prevents typos"
  - "Phase.REST inserted BETWEEN REWARD and DEATH (not appended) per RESEARCH §Pattern 3 — preserves grouping of run-active phases before terminal phases"
metrics:
  duration: "~12 min"
  tasks_completed: 2
  files_changed: 10
  completed_date: "2026-05-19"
---

# Phase 5 Plan 02: CardRegistry Overlay Assembly + 8 .upgrade.tres Files Summary

Implements boot-time `<base_id>_plus` variant assembly in CardRegistry via field-level sentinel overlay merge and ships the 8 upgrade overlays with Balance Cheatsheet values; adds GameState.Phase.REST enum slot for the future RestScene.

## What Shipped

### CardRegistry.gd (scripts/autoloads/CardRegistry.gd)

Refactored `_ready()` from an inline 8-card unrolled loop into two helpers and added the overlay assembly path:

- **New const:** `BASE_CARD_IDS: Array[String]` — the 8 base ids that drive both base load and overlay scan.
- **New helper `_load_base_cards()`** — iterates `BASE_CARD_IDS` and registers each `res://data/cards/<id>.tres`.
- **New helper `_build_upgraded_variants()`** — iterates `BASE_CARD_IDS`, checks `ResourceLoader.exists(<id>.upgrade.tres)`, loads, calls `_build_upgraded_variant()`, and registers the result. Missing overlays are skipped silently; load failures emit `push_warning`.
- **New helper `_build_upgraded_variant(base, overlay) -> CardData`** — the sentinel-overlay merge:
  - `result = base.deep_duplicate()` (D-U-04 firewall — independent effects array)
  - `result.id = "<base_id>_plus"` (overlay.id is sentinel "")
  - `if overlay.card_name != "": result.card_name = overlay.card_name`
  - `if overlay.cost != -1: result.cost = overlay.cost` (sentinel is -1 so 0 is a valid override)
  - `if overlay.description != "": result.description = overlay.description`
  - `if not overlay.effects.is_empty():` wholesale replace, deep-duplicating each `CardEffect`
  - `if overlay.art != null: result.art = overlay.art`
- `register_card`, `get_card`, `get_all_ids` unchanged.

Lines added: +56. Lines removed: -21 (the manual per-card load block).

### GameState.gd (scripts/autoloads/GameState.gd)

Single-line edit at line 5: inserted `REST` between `REWARD` and `DEATH` in the `Phase` enum.

```diff
-enum Phase { MAIN_MENU, DUNGEON, COMBAT, SHOP, REWARD, DEATH, VICTORY }
+enum Phase { MAIN_MENU, DUNGEON, COMBAT, SHOP, REWARD, REST, DEATH, VICTORY }
```

No other changes to GameState — scene wiring against Phase.REST is Plan 05-04 work.

### 8 .upgrade.tres files (data/cards/)

Each overlay uses sentinels (`id=""`, `card_name=""`, `cost=-1`) except body_slam which sets `cost=0` as its actual upgrade payload. All values match RESEARCH §Balance Cheatsheet.

| Card           | Field changed     | Base → Plus    | Cost   | Sub-resources               |
|----------------|-------------------|----------------|--------|-----------------------------|
| strike_plus    | DamageEffect      | 6 → 9          | -1 (inherit, becomes 1) | DamageEffect_1=9    |
| defend_plus    | BlockEffect       | 5 → 8          | -1 (inherit, becomes 1) | BlockEffect_1=8    |
| fireball_plus  | DamageEffect      | 8 → 11         | -1 (inherit, becomes 2) | DamageEffect_1=11   |
| iron_wave_plus | Damage + Block    | 4/4 → 5/5      | -1 (inherit, becomes 1) | DamageEffect_1=5, BlockEffect_1=5 |
| quick_slash_plus | DamageEffect    | 3 → 5          | -1 (inherit, becomes 0) | DamageEffect_1=5    |
| heavy_blow_plus | DamageEffect     | 14 → 18        | -1 (inherit, becomes 2) | DamageEffect_1=18   |
| body_slam_plus | **cost only**     | dmg unchanged (7) | **0 (cost-reduction upgrade)** | DamageEffect_1=7    |
| shrug_it_off_plus | BlockEffect    | 10 → 14        | -1 (inherit, becomes 1) | BlockEffect_1=14    |

(`Cost inherited` values listed in parentheses correspond to current base .tres values; CardRegistry derives them via the sentinel-merge.)

## Test Results

### test/unit/test_card_registry_overlay.gd (Wave 0 → GREEN)

| Before this plan      | After this plan        |
|-----------------------|------------------------|
| 0 / 10 GREEN (RED)    | **10 / 10 GREEN**      |

All 10 contract tests pass:
- test_strike_plus_is_registered_after_boot
- test_strike_plus_has_damage_9_per_balance_cheatsheet
- test_overlay_cost_sentinel_minus_one_inherits_base_cost
- test_overlay_cost_zero_overrides_base_cost
- test_overlay_empty_card_name_inherits_base
- test_overlay_empty_description_inherits_base
- test_overlay_empty_effects_inherits_base_effects
- test_overlay_nonempty_effects_replaces_wholesale
- test_plus_variant_effects_are_independent_from_base (deep-copy independence)
- test_all_8_base_cards_have_plus_variant_registered (>=16 registry entries)

### Full Unit Suite

```
Scripts              19
Tests               176
Passing Tests       168
Failing Tests         8
Asserts           607/623
```

**No regression from plan 05-02.** All 8 failing tests reference `RunStats` autoload — these are pre-existing RED tests authored by Plan 05-01 awaiting the Plan 05-03 implementation. Plan 05-02 does not touch RunStats and was never expected to make them green.

## Commits

| Hash    | Task | Message |
|---------|------|---------|
| ce0e9f1 | 1    | feat(05-02): extend CardRegistry with overlay merge + add Phase.REST |
| 1e2e588 | 2    | feat(05-02): ship 8 .upgrade.tres overlay files with Balance Cheatsheet values |

## Deviations from Plan

None. The plan was followed exactly:
- CardRegistry helpers, names, and grep-able tokens match the plan-provided `_build_upgraded_variant` implementation.
- `art` block was retained because `scripts/resources/card_data.gd` does declare `@export var art: Texture2D` (line 12).
- All 8 overlay `.tres` files use the load_steps / ext_resource ids exactly as the plan specified.
- Cost sentinel handling matches the contract: only body_slam carries a non-sentinel cost value, which is `0` (cost-reduction upgrade, not the sentinel).

## Known Stubs

None. The overlay merge is fully wired and consumed by Wave 0's regression tests. The remaining Phase 5 work (Plan 05-03 reward UI, Plan 05-04 RestScene wiring against Phase.REST, Plan 05-05 balance pass) consumes the artifacts shipped here.

## Self-Check: PASSED

Files verified to exist on disk:
- scripts/autoloads/CardRegistry.gd (FOUND, modified)
- scripts/autoloads/GameState.gd (FOUND, modified)
- data/cards/strike.upgrade.tres (FOUND)
- data/cards/defend.upgrade.tres (FOUND)
- data/cards/fireball.upgrade.tres (FOUND)
- data/cards/iron_wave.upgrade.tres (FOUND)
- data/cards/quick_slash.upgrade.tres (FOUND)
- data/cards/heavy_blow.upgrade.tres (FOUND)
- data/cards/body_slam.upgrade.tres (FOUND)
- data/cards/shrug_it_off.upgrade.tres (FOUND)

Commits verified in git log:
- ce0e9f1 (Task 1) FOUND
- 1e2e588 (Task 2) FOUND

GUT result: test_card_registry_overlay.gd 10/10 GREEN, full suite 168/176 passing (the 8 remaining are unrelated RunStats RED tests pending Plan 05-03).
