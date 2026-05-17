---
phase: 02-card-combat-sandbox
plan: "05"
subsystem: combat-fsm
tags: [combat, fsm, turn-based, card-game, gdscript, gut-tests]
dependency_graph:
  requires:
    - 02-01  # CombatLogic, EnemyData, block/strength/weakness/vulnerability effects
    - 02-02  # CombatLogic static helpers verified
  provides:
    - scenes/combat/combat_scene.gd
    - test/unit/test_combat_fsm.gd
  affects:
    - 02-06  # combat_scene.tscn wires @onready nodes declared here
tech_stack:
  added: []
  patterns:
    - "CombatEntity inner class with direct take_damage() — no sync issue vs. delegating to CombatLogic on a copy"
    - "Timer-based state transitions via connect(CONNECT_ONE_SHOT) — no await on freed node"
    - "_set_state() single dispatcher — state variable only assigned inside it"
    - "Status phase counter decrement for weakness/vulnerability/strength; block resets at turn start"
key_files:
  created:
    - scenes/combat/combat_scene.gd
    - test/unit/test_combat_fsm.gd
  modified: []
decisions:
  - "CombatEntity inner class chosen over Dictionary — provides type-safe take_damage() method that directly mutates its own fields, avoiding the CombatLogic.apply_damage_to() dict-copy sync problem"
  - "intent_index stored as _enemy_intent_index var on CombatScene (not inside CombatEntity status_effects) — cleaner separation of intent tracking from combat status"
  - "Two calls to discard_pile.clear() in _reshuffle_discard() via assign+clear pattern preserving Pitfall 4 mitigation"
metrics:
  duration_seconds: 436
  completed_date: "2026-05-18"
  tasks_completed: 2
  tasks_total: 2
  files_created: 2
  files_modified: 0
---

# Phase 02 Plan 05: CombatScene FSM Controller Summary

**One-liner:** Full turn-based combat FSM in GDScript — CombatEntity inner class with direct take_damage(), 6-state enum dispatcher, timer-based ENEMY_INTENT delay, and 7 headless GUT tests covering STATUS_PHASE counter logic and Block absorption.

## Tasks Completed

| Task | Name | Commit | Files |
|------|------|--------|-------|
| 1 | CombatScene FSM core — entity state, energy, FSM dispatcher, turn sequence | `1e00947` | scenes/combat/combat_scene.gd |
| 2 | test_combat_fsm.gd — FSM state transition tests | `cd19bf8` | test/unit/test_combat_fsm.gd |

## Decisions Made

1. **CombatEntity inner class with direct take_damage()** — The plan's initial proposal for delegating to `CombatLogic.apply_damage_to()` via a temporary dict would have had a sync issue (mutation on copy, not original). The plan itself flagged this and recommended the direct implementation. `CombatEntity.take_damage()` mutates `self.hp` and `self.status_effects["block"]` directly.

2. **intent_index as separate var** — `_enemy_intent_index: int = 0` stored on CombatScene rather than inside `CombatEntity.status_effects`. The status_effects dict is for combat modifiers (block, strength, weakness, vulnerability); mixing turn-tracking state into it would be semantically incorrect.

3. **_reshuffle_discard() uses CombatLogic.build_draw_pile for seeded shuffle** — Rather than calling `draw_pile.shuffle()` (which uses global unseeded RNG, violating CLAUDE.md), the reshuffle path goes through `CombatLogic.build_draw_pile(draw_pile, rng)` for reproducibility. `discard_pile.clear()` immediately follows `draw_pile.assign(discard_pile)` per Pitfall 4 mitigation.

## Deviations from Plan

### Auto-fixed Issues

None. Plan executed as written with one structural clarification applied per plan's own text:

**Note (not a deviation):** The plan described `enemy_entity.intent_index` as a Dictionary field on an entity Dictionary. Since this plan uses a `CombatEntity` inner class (not a Dictionary), `intent_index` is stored as `_enemy_intent_index: int` on CombatScene. This matches the plan's intent and avoids polluting the status_effects dict with turn-tracking data.

## Threat Mitigations Applied

| Threat ID | Mitigation | Verified |
|-----------|-----------|---------|
| T-02-05-01 | State guard in `_on_intent_timer_timeout()`: `if state == State.ENEMY_INTENT` | grep confirmed |
| T-02-05-02 | `end_turn_button.disabled = true` at top of every state except PLAYER_TURN | confirmed in _on_end_turn_pressed, _end_combat |
| T-02-05-03 | `deep_duplicate()` on every card drawn from registry | grep confirmed (2 occurrences) |
| T-02-05-04 | `discard_pile.clear()` immediately after `draw_pile.assign(discard_pile)` | grep confirmed (3 occurrences across reshuffle paths) |
| T-02-05-05 | `RunData.hp` written only once at COMBAT_END | confirmed in `_end_combat()` only |

## Test Results

```
res://test/unit/test_combat_fsm.gd
* test_status_phase_decrements_weakness_by_1             PASS
* test_status_phase_decrements_vulnerability_by_1        PASS
* test_status_phase_decrements_strength_by_1             PASS
* test_status_phase_does_not_go_below_zero               PASS
* test_status_phase_does_not_touch_block                 PASS
* test_combat_logic_damage_with_entity_block_absorption  PASS
* test_combat_logic_damage_with_entity_hp_reduction      PASS
7/7 passed.
```

Full suite: 72/72 tests pass across all 9 test files.

## Known Stubs

- `_spawn_card_ui()` returns early if `card_ui_scene == null` — this is intentional for Plan 05 (Plan 06 wires the .tscn and sets card_ui_scene).
- `hand_area` and `end_turn_button` use null-safe guards (`has_node()` check in @onready) — Plan 06 wires the scene tree nodes.
- `current_intent` is set but no UI label is updated in Plan 05 — Plan 06 adds intent display node wiring.

These stubs do not prevent the plan's goal (FSM logic implementation) — Plan 06 resolves all UI wiring.

## Threat Flags

None. `combat_scene.gd` does not introduce new network endpoints, auth paths, or file access patterns. All trust boundaries documented in the plan's threat model are mitigated.

## Self-Check: PASSED

- [x] `scenes/combat/combat_scene.gd` exists
- [x] `test/unit/test_combat_fsm.gd` exists
- [x] Commit `1e00947` exists (Task 1)
- [x] Commit `cd19bf8` exists (Task 2)
- [x] 72/72 GUT tests pass
- [x] No await keyword in combat_scene.gd
- [x] discard_pile.clear() present
- [x] deep_duplicate() present
- [x] Events.combat_ended.emit() present
