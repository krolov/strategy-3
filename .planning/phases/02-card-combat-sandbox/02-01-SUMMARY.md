---
phase: 02-card-combat-sandbox
plan: "01"
subsystem: combat-effects
tags: [gdscript, card-effect, status-effects, tdd, resource]
dependency_graph:
  requires:
    - scripts/resources/card_effect.gd
    - scripts/resources/effects/damage_effect.gd
  provides:
    - scripts/resources/effects/block_effect.gd
    - scripts/resources/effects/strength_effect.gd
    - scripts/resources/effects/weakness_effect.gd
    - scripts/resources/effects/vulnerability_effect.gd
  affects:
    - data/cards/defend.tres (Plan 02 — uses BlockEffect)
    - scripts/combat_logic.gd (Plan 02 — reads status_effects counters)
tech_stack:
  added: []
  patterns:
    - "CardEffect subclass: extends CardEffect + @export var amount + null-guard apply()"
    - "Caster-targeted vs target-targeted effect asymmetry"
    - "Additive status_effects stacking via dict.get(key, 0) + amount"
key_files:
  created:
    - scripts/resources/effects/block_effect.gd
    - scripts/resources/effects/strength_effect.gd
    - scripts/resources/effects/weakness_effect.gd
    - scripts/resources/effects/vulnerability_effect.gd
    - test/unit/test_block_strength_effects.gd
    - test/unit/test_weakness_vulnerability_effects.gd
  modified: []
decisions:
  - "Block and Strength apply to context.caster (self-buffs); Weakness and Vulnerability apply to context.target (debuffs)"
  - "No damage math (×0.75 / ×1.5) in effect files — math lives in CombatLogic.calculate_damage() (Plan 02)"
  - "status_effects stacking uses .get(key, 0) + amount pattern — never bare dict[key] += on potentially-missing keys"
metrics:
  duration: "~100 seconds"
  completed_date: "2026-05-17"
  tasks_completed: 2
  tasks_total: 2
---

# Phase 02 Plan 01: Status Effect Resources Summary

**One-liner:** Four CardEffect subclasses (BlockEffect, StrengthEffect, WeaknessEffect, VulnerabilityEffect) built via TDD as pure GDScript Resources using additive counter stacking with null-guards.

## What Was Built

Four `CardEffect` subclasses that implement the status-effect counter layer for Phase 2 card combat:

| Class | Target | Status Key | Stacks |
|-------|--------|-----------|--------|
| `BlockEffect` | `context.caster` | `"block"` | Additive |
| `StrengthEffect` | `context.caster` | `"strength"` | Additive |
| `WeaknessEffect` | `context.target` | `"weakness"` | Additive |
| `VulnerabilityEffect` | `context.target` | `"vulnerability"` | Additive |

All four follow the DamageEffect canonical pattern:
- `class_name XxxEffect` / `extends CardEffect`
- `@export var amount: int = 0`
- `apply(context: Dictionary) -> void` with null-guard using `push_error()`
- No Node dependency — pure Resource

Two GUT test files were added covering null-guard behavior, additive stacking, and correct targeting (caster vs target).

## Tasks Completed

| Task | Name | RED Commit | GREEN Commit |
|------|------|-----------|-------------|
| 1 | BlockEffect and StrengthEffect | 92efaaf | 8e3f4f7 |
| 2 | WeaknessEffect and VulnerabilityEffect | 7041123 | 1d0c22a |

## Deviations from Plan

None — plan executed exactly as written.

## TDD Gate Compliance

- RED gate (test commits): 92efaaf, 7041123
- GREEN gate (feat commits): 8e3f4f7, 1d0c22a
- REFACTOR: not needed (implementation is already minimal and clean)

Both RED/GREEN gate pairs are present in git log.

## Known Stubs

None — these files are pure counter-setters with no UI or data-source wiring needed at this stage.

## Threat Flags

No new security surface introduced. All threat mitigations from the plan's STRIDE register were applied:
- T-02-01-01: Null-guard with push_error before any status_effects write — DONE in all four files
- T-02-01-02 and T-02-01-03: Accepted as per plan threat model

## Self-Check: PASSED

Files verified to exist:
- scripts/resources/effects/block_effect.gd: FOUND
- scripts/resources/effects/strength_effect.gd: FOUND
- scripts/resources/effects/weakness_effect.gd: FOUND
- scripts/resources/effects/vulnerability_effect.gd: FOUND
- test/unit/test_block_strength_effects.gd: FOUND
- test/unit/test_weakness_vulnerability_effects.gd: FOUND

Commits verified:
- 92efaaf (RED: block/strength tests): FOUND
- 8e3f4f7 (GREEN: block/strength impl): FOUND
- 7041123 (RED: weakness/vulnerability tests): FOUND
- 1d0c22a (GREEN: weakness/vulnerability impl): FOUND
