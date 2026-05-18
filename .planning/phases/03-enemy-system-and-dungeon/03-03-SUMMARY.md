---
phase: 03-enemy-system-and-dungeon
plan: "03"
subsystem: combat
tags: [combat, enemy-intents, boss-phases, tdd, gdscript]
dependency_graph:
  requires:
    - "03-01 (prerequisite fields: EnemyData.phases, GameState.pending_enemy)"
  provides:
    - "4 new intent types (vulnerability, strength_buff, multi_attack, attack_and_block)"
    - "Multi-phase boss logic (_check_phase_transition, _get_current_intent phase-aware)"
    - "Telegraph intent with UI banner"
  affects:
    - "scenes/combat/combat_scene.gd (COMB-08, COMB-09)"
    - "test/unit/test_combat_new_intents.gd"
tech_stack:
  added: []
  patterns:
    - "TDD red-green-refactor via GUT Dictionary-stub headless tests"
    - "_phase_transitioning bool guard against double-fire (Pitfall 4)"
    - "phases[current_index].hp_threshold read (not next_index) for correct threshold check"
    - "Tween.bind_node(self) for freed-node safe telegraph pulse (T-03-03-04)"
key_files:
  created:
    - test/unit/test_combat_new_intents.gd
  modified:
    - scenes/combat/combat_scene.gd
    - scripts/autoloads/GameState.gd
    - scripts/resources/enemy_data.gd
decisions:
  - "Read phases[current_phase_index].hp_threshold (not phases[next_index]) — plan code was wrong"
  - "Applied 03-01 prerequisite changes inline as Rule 3 deviation (not separately committed)"
metrics:
  duration: "5m 28s"
  completed: "2026-05-18"
  tasks_completed: 2
  files_modified: 4
---

# Phase 3 Plan 03: New Combat Intent Types and Multi-Phase Boss Logic Summary

## One-Liner

Four new intent types (vulnerability, strength_buff, multi_attack, attack_and_block) plus phase-aware boss logic with telegraph intent, covered by 11 GUT headless TDD tests.

## What Was Built

### TDD RED Phase

Created `test/unit/test_combat_new_intents.gd` with 11 focused tests using the Dictionary-stub pattern (same approach as test_combat_fsm.gd). Tests replicate the combat logic in isolation without scene tree dependencies.

Tests cover:
- `test_vulnerability_intent_increments_player_vulnerability` — stacks to player
- `test_vulnerability_intent_stacks_additively` — additive stacking
- `test_strength_buff_intent_increments_enemy_strength` — enemy gets stronger
- `test_multi_attack_hits_N_times` — 3×5 = 15 total damage
- `test_multi_attack_each_hit_checked_separately` — block absorbed per-hit (4 block vs 2×3 = 2 final HP loss)
- `test_attack_and_block_deals_damage_and_adds_enemy_block` — dual effect
- `test_telegraph_intent_deals_no_damage_and_no_status` — zero effect (visual only)
- `test_phase_transition_fires_at_threshold` — boss at 29/60 HP triggers phase
- `test_phase_transition_does_not_fire_above_threshold` — 31/60 HP no trigger
- `test_phase_transition_prevents_double_fire` — idempotency guard
- `test_get_current_intent_returns_telegraph_when_transitioning` — telegraph on transition
- Additional: `test_get_current_intent_uses_phase_cycle_after_transition` — phase 2 intent after telegraph consumed

### TDD GREEN Phase

Extended `scenes/combat/combat_scene.gd` with:

1. **New vars** near `_enemy_intent_index`:
   - `_current_phase_index: int = 0` — tracks which phase boss is in
   - `_phase_transitioning: bool = false` — gates telegraph intent injection

2. **Replaced `_get_current_intent()`** with phase-aware version:
   - If `_phase_transitioning`: return telegraph, clear flag
   - If `enemy_data.phases` non-empty: use `phases[_current_phase_index].cycle`
   - Fallback: use `intent_cycle` (regular enemies)

3. **Added `_check_phase_transition()`** called from `_handle_card_click()` after `_check_combat_end()`:
   - Reads `phases[_current_phase_index].hp_threshold` to determine trigger point
   - Guards against double-fire with `_phase_transitioning` check
   - Guards against final-phase overshoot with `>= phases.size() - 1` check

4. **Four new match cases** in `_execute_enemy_turn()`:
   - `vulnerability` — adds vulnerability stacks to player
   - `strength_buff` — adds strength stacks to enemy
   - `multi_attack` — loops N hits, each routed through CombatLogic.calculate_damage()
   - `attack_and_block` — deals damage AND adds block to enemy
   - `telegraph` — pass (zero damage, visual only)

5. **Updated `_show_enemy_intent()`** to handle all 7 intent types:
   - Color-coded intent icons per UI-SPEC.md
   - Telegraph creates Panel banner over $EnemyArea with pulsing Tween
   - Banner freed at ENEMY_TURN start via `get_node_or_null("TelegraphBanner")`

### 03-01 Prerequisites Applied (Rule 3 deviation)

Plan 03-01 had not been executed in this worktree but plan 03-03 depends on it. Applied as inline prerequisite changes:
- `scripts/resources/enemy_data.gd`: added `@export var phases: Array = []`
- `scripts/autoloads/GameState.gd`: added `var pending_enemy: EnemyData = null`
- `scenes/combat/combat_scene.gd._ready()`: consume `GameState.pending_enemy` (consume-once)
- `scenes/combat/combat_scene.gd._on_restart_timer_timeout()`: transition to dungeon instead of reload

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Fixed phase transition threshold lookup**
- **Found during:** RED phase test writing
- **Issue:** Plan implementation code read `phases[next_index].hp_threshold` where `next_index = current_phase_index + 1`. For a boss with phases[0].hp_threshold=0.5 and phases[1].hp_threshold=0.0, this would always read 0.0 from phases[1] and never trigger.
- **Fix:** Read `phases[current_phase_index].hp_threshold` instead — "the current phase's threshold is the HP fraction at which you transition to the next phase."
- **Files modified:** test/unit/test_combat_new_intents.gd (helper), scenes/combat/combat_scene.gd (_check_phase_transition)
- **Commits:** 2cb5b1d (RED), 423b8a3 (GREEN)

**2. [Rule 3 - Blocking] Applied 03-01 prerequisite changes**
- **Found during:** Pre-execution check
- **Issue:** GameState.gd lacked `pending_enemy` field; enemy_data.gd lacked `phases` field; combat_scene.gd still reloaded combat scene (not dungeon transition). Plan 03-03 depends on these.
- **Fix:** Applied all three 03-01 file changes inline.
- **Files modified:** GameState.gd, enemy_data.gd, combat_scene.gd
- **Commit:** 2cb5b1d

## TDD Gate Compliance

| Gate | Commit | Message |
|------|--------|---------|
| RED (test) | 2cb5b1d | `test(03-03): add failing tests for new combat intent types and phase transition` |
| GREEN (feat) | 423b8a3 | `feat(03-03): implement new intent types and multi-phase boss logic in combat_scene` |
| REFACTOR | — | No cleanup needed; all code follows existing patterns cleanly |

## Known Stubs

None. All new logic is fully wired — intent match cases directly mutate CombatEntity state, `_check_phase_transition` reads live HP values, and the TDD tests confirm correct behavior in isolation.

## Threat Surface Scan

No new network endpoints, auth paths, or schema changes. Threat mitigations from plan:
- T-03-03-02: TelegraphBanner double-add prevented by `_phase_transitioning` guard and banner freed at ENEMY_TURN start
- T-03-03-03: All `phases[i]` dictionary access uses `.get(key, default)` fallbacks
- T-03-03-04: Tween bound with `bind_node(self)` — freed node stops tween automatically

## Self-Check: PASSED

| Item | Status |
|------|--------|
| scenes/combat/combat_scene.gd exists | FOUND |
| test/unit/test_combat_new_intents.gd exists | FOUND |
| scripts/resources/enemy_data.gd exists | FOUND |
| scripts/autoloads/GameState.gd exists | FOUND |
| RED commit 2cb5b1d exists | FOUND |
| GREEN commit 423b8a3 exists | FOUND |
| All 78 GUT tests pass | CONFIRMED |
