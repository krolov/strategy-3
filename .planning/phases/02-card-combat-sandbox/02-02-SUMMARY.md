---
phase: 02-card-combat-sandbox
plan: "02"
subsystem: combat-data-layer
tags: [combat, enemy-data, card-resources, combat-logic, tdd, gdscript]
dependency_graph:
  requires: []
  provides:
    - scripts/resources/enemy_data.gd (EnemyData Resource with intent_cycle)
    - scripts/combat_logic.gd (CombatLogic RefCounted with static math helpers)
    - data/cards/strike.tres (Strike CardData resource)
    - data/cards/defend.tres (Defend CardData resource)
    - scripts/autoloads/CardRegistry.gd (updated _ready() preloads both cards)
  affects:
    - scripts/autoloads/CardRegistry.gd
tech_stack:
  added: []
  patterns:
    - EnemyData extends Resource with Array intent_cycle (not Array[Dictionary] — not supported for @export)
    - CombatLogic extends RefCounted with static functions for GUT headless testability
    - Fisher-Yates shuffle with seeded RandomNumberGenerator (CLAUDE.md: Do Not Use Unseeded RNG)
    - Block absorbs before HP, decrements by absorbed amount (not reset)
    - TDD RED/GREEN: test commit before implementation commit
key_files:
  created:
    - scripts/resources/enemy_data.gd
    - scripts/combat_logic.gd
    - data/cards/strike.tres
    - data/cards/defend.tres
    - test/unit/test_combat_logic.gd
  modified:
    - scripts/autoloads/CardRegistry.gd
decisions:
  - "EnemyData.intent_cycle uses plain Array not Array[Dictionary] — GDScript @export does not support typed Dictionary arrays"
  - "CombatLogic extends RefCounted (not Node) to enable headless GUT instantiation without scene tree"
  - "calculate_damage order: base + strength → weakness floor(×0.75) → vulnerability ceil(×1.5)"
  - "apply_damage_to decrements Block by absorbed amount, not reset — reset is caller responsibility at turn start"
metrics:
  duration: "138s (~2m)"
  completed: "2026-05-17"
  tasks_completed: 2
  files_created: 5
  files_modified: 1
---

# Phase 02 Plan 02: Data Layer and Combat Logic Summary

**One-liner:** EnemyData Resource with stub intent cycle, CombatLogic RefCounted static helpers (damage modifiers, Block absorption, seeded Fisher-Yates draw pile), Strike and Defend card .tres files, and CardRegistry._ready() preloading both cards.

## Tasks Completed

| Task | Name | Commit | Files |
|------|------|--------|-------|
| 1 (RED) | TDD failing tests for EnemyData + CombatLogic | 3ae740f | test/unit/test_combat_logic.gd |
| 1 (GREEN) | Implement EnemyData Resource + CombatLogic helper | 632cca3 | scripts/resources/enemy_data.gd, scripts/combat_logic.gd |
| 2 | Strike/Defend card .tres + CardRegistry._ready() | 04de87d | data/cards/strike.tres, data/cards/defend.tres, scripts/autoloads/CardRegistry.gd |

## Success Criteria Verification

- [x] enemy_data.gd: class_name EnemyData, extends Resource, @export enemy_name/max_hp(40)/intent_cycle(Array)
- [x] combat_logic.gd: class_name CombatLogic, extends RefCounted, three static functions
- [x] calculate_damage: Strength flat add, Weakness floor*0.75, Vulnerability ceil*1.5 in correct order
- [x] apply_damage_to: Block absorbed first, HP floored at 0, Block counter decremented by absorbed amount
- [x] build_draw_pile: seeded Fisher-Yates, returns new Array, does not mutate input
- [x] strike.tres: id="strike", card_name="Strike", cost=1, description="Deal 6 damage.", DamageEffect(amount=6)
- [x] defend.tres: id="defend", card_name="Defend", cost=1, description="Gain 5 Block.", BlockEffect(amount=5)
- [x] CardRegistry._ready() preloads and registers both .tres files
- [x] register_card() and get_card() signatures unchanged

## Deviations from Plan

None — plan executed exactly as written.

## TDD Gate Compliance

- RED commit: 3ae740f (test(02-02): add failing tests for EnemyData Resource and CombatLogic helpers)
- GREEN commit: 632cca3 (feat(02-02): implement EnemyData Resource and CombatLogic helper)
- REFACTOR: Not needed — implementation was clean on first pass.

## Threat Model Coverage

| Threat ID | Status | Notes |
|-----------|--------|-------|
| T-02-02-01 | Mitigated | deep_duplicate() comment in CardRegistry.get_card(); full test coverage in Plan 03 (test_card_resources.gd) |
| T-02-02-02 | Accepted | No save file in Phase 2; null return from get_card() documented |
| T-02-02-03 | Mitigated | Both .tres files created in this plan before CardRegistry references them |
| T-02-02-04 | Accepted | Godot 4 int is 64-bit; card values <100; no overflow path |

## Known Stubs

| Stub | File | Line | Reason |
|------|------|------|--------|
| EnemyData.intent_cycle default = [] | scripts/resources/enemy_data.gd | 13 | Stub enemy .tres (with actual cycle) created in Plan 05 CombatScene setup; this is the Resource class definition only |
| defend.tres references BlockEffect class | data/cards/defend.tres | 3 | BlockEffect created in Plan 01 (parallel wave); .tres loads at runtime when Godot editor resolves the class; both plans are in same wave |

Note: The .tres stub for defend.tres referencing BlockEffect is intentional — BlockEffect is authored by the parallel Plan 01 agent. When the two worktrees merge, both files will exist. At runtime in the Godot editor, preload() will resolve correctly.

## Threat Flags

No new threat surface introduced beyond the plan's threat model.

## Self-Check: PASSED

All files created and verified:
- scripts/resources/enemy_data.gd: FOUND
- scripts/combat_logic.gd: FOUND
- data/cards/strike.tres: FOUND
- data/cards/defend.tres: FOUND
- scripts/autoloads/CardRegistry.gd: MODIFIED (func _ready added)
- test/unit/test_combat_logic.gd: FOUND

All commits verified in git log:
- 3ae740f: test(02-02) RED phase
- 632cca3: feat(02-02) GREEN phase implementation
- 04de87d: feat(02-02) Task 2 card resources + registry
