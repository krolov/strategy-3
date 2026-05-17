---
phase: "02-card-combat-sandbox"
plan: "03"
subsystem: "testing"
tags: [gut, unit-tests, combat-logic, card-resources, tdd]
dependency_graph:
  requires: [02-01, 02-02]
  provides: [test_combat_logic, test_card_resources]
  affects: []
tech_stack:
  added: []
  patterns: [GUT unit tests, preload() for .tres resources, Dictionary stubs for scene-free tests]
key_files:
  created:
    - test/unit/test_card_resources.gd
  modified: []
decisions:
  - "test_combat_logic.gd from 02-02 already covered all 11 required test cases (19 tests total) — no modification needed"
  - "test_card_resources.gd uses preload() not load() for compile-time resource validation"
  - "deep_duplicate isolation test added as critical safety check for combat correctness"
metrics:
  duration: "~5 minutes"
  completed: "2026-05-17"
  tasks_completed: 2
  files_created: 1
  files_modified: 0
---

# Phase 02 Plan 03: GUT Unit Tests — CombatLogic and Card Resources Summary

**One-liner:** GUT test suites for CombatLogic static math functions and strike/defend card .tres resource validation, ensuring combat damage calculations and card data integrity before CombatScene is written.

## What Was Built

### test_card_resources.gd (new — 9 tests)

Created `/test/unit/test_card_resources.gd` with 9 test functions verifying:

- `strike.tres`: id, cost, non-empty card_name, DamageEffect with amount=6
- `defend.tres`: id, cost, non-empty card_name, BlockEffect with amount=5
- `strike.deep_duplicate()`: effect instance isolation — mutating copy does not affect original

All tests use `preload("res://data/cards/strike.tres")` (not `load()` or `ResourceLoader`) and require no scene tree.

### test_combat_logic.gd (pre-existing from 02-02 — 19 tests)

The existing `test/unit/test_combat_logic.gd` from plan 02-02 already covered all 11 test cases specified in this plan:

| Required Case | Covered By |
|---|---|
| Base damage no modifiers | `test_calculate_damage_base_only` |
| Strength adds flat damage | `test_calculate_damage_strength_adds_flat` |
| Weakness floor 75% | `test_calculate_damage_weakness_floors_75_percent` |
| Vulnerability ceil 150% | `test_calculate_damage_vulnerability_ceils_150_percent` |
| Weakness + Vulnerability combined | `test_calculate_damage_weakness_then_vulnerability` |
| Block > damage: HP unchanged | `test_apply_damage_block_absorbs_full_damage` |
| Block < damage: partial absorption | `test_apply_damage_block_absorbs_partial` |
| No block: full damage | `test_apply_damage_no_block_reduces_hp` |
| HP clamps to 0 | `test_apply_damage_hp_floors_at_zero` |
| build_draw_pile length preserved | `test_build_draw_pile_returns_same_size` |
| build_draw_pile does not mutate | `test_build_draw_pile_does_not_mutate_input` |

The existing file also includes 8 additional tests (seeded determinism, all-card content verification, strength+weakness interaction, block decrement precision).

## Deviations from Plan

### Task 1 Deviation: test_combat_logic.gd Already Existed

**Rule applied:** None — expected behavior per plan context note.

The plan's context stated: "test/unit/test_combat_logic.gd ALREADY EXISTS from 02-02 (19 tests)." The file was committed in wave 1 with 19 tests covering all 11 plan-required cases. No changes were made to this file.

## TDD Gate Compliance

This plan has `type: tdd`. The TDD gate sequence for the pre-existing `test_combat_logic.gd` was completed in plan 02-02:
- RED gate: `test(02-02)` commit created failing tests
- GREEN gate: `feat(02-02)` commit implemented CombatLogic to pass tests

For `test_card_resources.gd`, the plan specifies these tests should pass against already-complete .tres files (wave 1 created strike.tres and defend.tres). The tests are written to validate existing data, confirming GREEN state.

## Known Stubs

None. All test assertions verify concrete values from committed .tres files.

## Threat Surface Scan

No new network endpoints, auth paths, file access patterns, or schema changes introduced. Test files only reference existing resources via preload().

## Self-Check

### Files exist:

- FOUND: test/unit/test_card_resources.gd
- FOUND: test/unit/test_combat_logic.gd

### Commits exist:

- FOUND: e91a462 (test_card_resources.gd commit)

## Self-Check: PASSED
