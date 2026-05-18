---
phase: 02-card-combat-sandbox
fixed_at: 2026-05-18T00:00:00Z
review_path: .planning/phases/02-card-combat-sandbox/02-REVIEW.md
iteration: 1
findings_in_scope: 6
fixed: 6
skipped: 0
status: all_fixed
---

# Phase 02: Code Review Fix Report

**Fixed at:** 2026-05-18
**Source review:** `.planning/phases/02-card-combat-sandbox/02-REVIEW.md`
**Iteration:** 1

**Summary:**
- Findings in scope: 6 (3 Critical, 3 Warning)
- Fixed: 6
- Skipped: 0

## Fixed Issues

### CR-01: Player card damage bypasses Strength, Weakness, and Vulnerability modifiers entirely

**Files modified:** `scripts/resources/effects/damage_effect.gd`
**Commit:** acbafd9
**Applied fix:** Added `context.caster` null check and routed damage through `CombatLogic.calculate_damage(amount, context.caster.as_dict(), context.target.as_dict())`. The resulting `final_damage` is passed to `context.target.take_damage()` instead of the raw `amount`. Docstring updated to remove the outdated "Phase 1 / Phase 2" placeholder notes.

### CR-02: Strength is documented as permanent but decremented each STATUS_PHASE

**Files modified:** `scenes/combat/combat_scene.gd`, `test/unit/test_combat_fsm.gd`
**Commit:** 9ee90ec
**Applied fix:** Removed `"strength"` from the decrement loop in `_run_status_phase()` — only `["weakness", "vulnerability"]` now decay. Updated `_run_status_phase_on()` helper in the test file to match. Renamed `test_status_phase_decrements_strength_by_1` to `test_status_phase_does_not_decrement_strength` and flipped the assertion to confirm the value stays at 2 after STATUS_PHASE. Note: `strength_effect.gd` docstring already correctly stated permanence (D-10) — no change needed there.

### CR-03: `_resume_player_turn()` directly assigns `state`, violating the single-dispatcher FSM invariant

**Files modified:** `scenes/combat/combat_scene.gd`
**Commit:** 092d02d
**Applied fix:** Added `skip_draw: bool = false` parameter to both `_set_state()` and `_start_player_turn()`. When `skip_draw=true`, `_start_player_turn()` skips block reset, energy reset, and `_draw_cards(5)` — only re-enables the end-turn button and refreshes UI. `_handle_card_click()` now calls `_set_state(State.PLAYER_TURN, true)` instead of `_resume_player_turn()`. `_resume_player_turn()` removed entirely. Note: requires human verification that mid-turn resume does not unexpectedly reset block or energy state.
**Status note:** fixed: requires human verification (logic change — mid-turn skip_draw path)

### WR-01: `SceneTreeTimer` not bound to node — callback fires on freed object

**Files modified:** `scenes/combat/combat_scene.gd`
**Commit:** 72c77c9
**Applied fix:** Added `if not is_instance_valid(self): return` guard at the top of both `_on_intent_timer_timeout()` and `_on_restart_timer_timeout()`. This prevents a runtime crash if the scene is freed while a timer is still pending.

### WR-02: `CombatLogic.apply_damage_to()` is dead production code inflating test confidence

**Files modified:** `scripts/combat_logic.gd`, `test/unit/test_combat_logic.gd`, `test/unit/test_combat_fsm.gd`
**Commit:** eeb445d
**Applied fix:** Removed `apply_damage_to()` from `combat_logic.gd`. Removed the five `test_apply_damage_*` functions from `test_combat_logic.gd`. Removed the two `test_combat_logic_damage_with_entity_*` functions from `test_combat_fsm.gd` that called `apply_damage_to`. The production damage path through `CombatEntity.take_damage()` remains unchanged and already has correct block absorption logic.

### WR-03: `is_connected` guard in `_start_player_turn` is dead code masking a design coupling

**Files modified:** `scenes/combat/combat_scene.gd`
**Commit:** 092d02d (folded into CR-03)
**Applied fix:** The `is_connected` guard and conditional `connect()` call were removed as part of the CR-03 rewrite of `_start_player_turn()`. The `.tscn` signal connection (established at `_ready` time) remains the sole wiring point for `EndTurnButton.pressed`. The button is now simply enabled/disabled at the appropriate FSM states.

---

_Fixed: 2026-05-18_
_Fixer: Claude (gsd-code-fixer)_
_Iteration: 1_
