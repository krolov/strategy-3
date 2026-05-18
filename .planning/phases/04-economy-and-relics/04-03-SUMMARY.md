---
phase: 04-economy-and-relics
plan: "03"
subsystem: relics
tags: [relics, relic-registry, resource, data-layer, green-tests]
dependency_graph:
  requires:
    - "04-02"  # RelicRegistry stub + RunData.credits rename
    - "04-01"  # RED test scaffolds in test_relic_registry.gd
  provides:
    - RelicData resource class (class_name, 8 @export fields)
    - 10 relic .tres data files in data/relics/
    - Full RelicRegistry autoload replacing Plan 02 stub
  affects:
    - test/unit/test_relic_registry.gd (tests now GREEN)
    - scripts/autoloads/RelicRegistry.gd (full replace)
tech_stack:
  added:
    - RelicData Resource class (scripts/resources/relic_data.gd)
    - 10 .tres relic data files (data/relics/)
  patterns:
    - Resource-for-data pattern mirrored from CardData/CardRegistry
    - Event-driven relic effects via Events signal lambdas
    - CombatScene-direct-call pattern for combat_started effects
key_files:
  created:
    - scripts/resources/relic_data.gd
    - data/relics/iron_plating.tres
    - data/relics/energy_crystal.tres
    - data/relics/serpent_fang.tres
    - data/relics/berserker_ring.tres
    - data/relics/thornmail.tres
    - data/relics/lucky_coin.tres
    - data/relics/blood_chalice.tres
    - data/relics/ancient_tome.tres
    - data/relics/shadow_cloak.tres
    - data/relics/whetstone.tres
  modified:
    - scripts/autoloads/RelicRegistry.gd
decisions:
  - "Pending extra_draws and extra_energy are reset at apply_combat_start_effects() and consumed once by apply_turn_start_effects() — per-combat bonus, not per-turn"
  - "serpent_fang_check() designed for CombatScene to call post card_played rather than connecting here (no scene reference available in autoload lambda)"
  - "DamageEffect has class_name declared — is DamageEffect type check is valid in serpent_fang_check()"
metrics:
  duration: "~8 minutes"
  completed: "2026-05-19"
  tasks: 3
  files_created: 12
  files_modified: 1
---

# Phase 4 Plan 03: RelicData + 10 Relics + RelicRegistry Summary

**One-liner:** RelicData resource class, 10 relic .tres files, and full RelicRegistry autoload with event-driven passive effects — turns Plan 01 RED tests GREEN.

## What Was Built

### Task 1: RelicData resource class (commit f0fd736)

Created `scripts/resources/relic_data.gd` mirroring `CardData` exactly. 8 `@export` fields: `id`, `relic_name`, `description`, `art` (null in Phase 4), `trigger_signal`, `effect_type`, `effect_value`, `placeholder_color`. No `deep_duplicate()` needed — relics are not duplicated before storage; only IDs are stored in `RunData.relics`.

### Task 2: 10 relic .tres data files (commit f3a8798)

Created `data/relics/` directory with all 10 relics. Each has unique UID, `script_class="RelicData"`, and values per the RESEARCH.md spec:

| Relic | trigger_signal | effect_type | effect_value |
|---|---|---|---|
| iron_plating | combat_started | add_block | 4 |
| energy_crystal | combat_started | add_energy | 1 |
| serpent_fang | card_played | on_attack_add_weakness | 1 |
| berserker_ring | combat_started | add_strength | 1 |
| thornmail | combat_started | add_block | 6 |
| lucky_coin | room_entered | add_credits | 5 |
| blood_chalice | combat_started | heal_hp | 3 |
| ancient_tome | combat_started | draw_extra | 1 |
| shadow_cloak | combat_started | add_block | 2 |
| whetstone | combat_started | add_strength | 2 |

### Task 3: Full RelicRegistry.gd implementation (commit 78a53ea)

Replaced the Plan 02 stub. Key implementation choices:

- `_ready()` uses explicit `load()` calls for all 10 .tres files (no DirAccess — mirrors CardRegistry convention per RESEARCH.md decision A2)
- `apply_combat_start_effects(player_entity)`: iterates `RunData.relics`, looks up each ID, applies combat_started trigger effects; resets `_serpent_fang_used`, `_pending_extra_draws`, `_pending_extra_energy`
- `apply_turn_start_effects()`: returns `{"extra_draws": N, "extra_energy": N}` and resets pending counts (per-combat bonus, consumed on first turn)
- `lucky_coin` lambda connected to `Events.room_entered` in `_connect_signal_driven_relics()` — fires `RunData.credits += 5` when relic is active
- `serpent_fang_check(card_data, enemy_entity)` for CombatScene to call after card_played
- Threat mitigations: null `_register()` guard (push_error), unknown relic ID guard in `apply_combat_start_effects()` (push_warning + continue)

## Deviations from Plan

None — plan executed exactly as written.

The plan noted a potential fallback for `serpent_fang_check` if `DamageEffect` lacked a `class_name`. Confirmed `DamageEffect` has `class_name DamageEffect` at `scripts/resources/effects/damage_effect.gd` — full implementation used without fallback.

## Known Stubs

None. All relic effects are implemented. `serpent_fang_check()` requires CombatScene integration (Phase 5+) but is fully functional code — not a placeholder.

## Threat Flags

None. All threats in the plan's threat register (T-04-03-01 through T-04-03-04) were mitigated or accepted per plan:
- T-04-03-01: null guard in `_register()` and `apply_combat_start_effects()` implemented
- T-04-03-02: no credits cap — accepted by design
- T-04-03-03: autoload lifecycle prevents double-connection
- T-04-03-04: push_warning + continue for unknown IDs

## Self-Check: PASSED

Files exist:
- scripts/resources/relic_data.gd: FOUND
- scripts/autoloads/RelicRegistry.gd: FOUND
- data/relics/iron_plating.tres: FOUND (10/10 .tres files)

Commits exist:
- f0fd736: FOUND (feat(04-03): create RelicData resource class)
- f3a8798: FOUND (feat(04-03): create 10 relic .tres data files)
- 78a53ea: FOUND (feat(04-03): implement full RelicRegistry autoload)
