---
phase: 03-enemy-system-and-dungeon
fixed_at: 2026-05-18T00:00:00Z
review_path: .planning/phases/03-enemy-system-and-dungeon/03-REVIEW.md
iteration: 1
findings_in_scope: 11
fixed: 11
skipped: 0
status: all_fixed
---

# Phase 03: Code Review Fix Report

**Fixed at:** 2026-05-18
**Source review:** .planning/phases/03-enemy-system-and-dungeon/03-REVIEW.md
**Iteration:** 1

**Summary:**
- Findings in scope: 11 (5 critical, 6 warning)
- Fixed: 11
- Skipped: 0

## Fixed Issues

### CR-01: DungeonScene freed before combat_ended fires — _on_combat_ended is dead path

**Files modified:** `scripts/autoloads/RunData.gd`, `scripts/autoloads/GameState.gd`, `scenes/dungeon/dungeon_scene.gd`, `scenes/combat/combat_scene.gd`
**Commit:** bf2d6c6
**Applied fix:** Implemented Option B — persist cleared-room state across scene reloads.
- Added `RunData.cleared_rooms: Array[int]` and reset in `reset_for_new_run()`; also wired into `populate_from_save()`.
- Added `GameState.pending_room_id: int` (default -1) set by `DungeonScene._handle_room_entry()` before calling `transition_to(COMBAT, ...)` for both combat and boss rooms.
- `CombatScene._on_restart_timer_timeout()` reads `pending_room_id`, appends it to `RunData.cleared_rooms` on victory, then resets `pending_room_id = -1` before calling `transition_to(DUNGEON, ...)`.
- `DungeonScene._load_floor()` iterates `_rooms` after assignment and marks `cleared = true` for any room ID found in `RunData.cleared_rooms`.
- Updated the misleading comment in `_on_combat_ended()` to accurately state that DungeonScene IS freed and explain the CR-01 fix path.

### CR-02: _check_phase_transition fires after _check_combat_end sets COMBAT_END

**Files modified:** `scenes/combat/combat_scene.gd`
**Commit:** bd73808
**Applied fix:** Wrapped `_check_phase_transition()` in `if state != State.COMBAT_END:` guard in `_handle_card_click()`. A killing blow that drives state to `COMBAT_END` no longer also fires the phase transition, preventing `_phase_transitioning = true` dangling state.

### CR-03: Infinite-loop tween with no cleanup on telegraph intent

**Files modified:** `scenes/combat/combat_scene.gd`
**Commit:** bc5decd
**Applied fix:** Added `_telegraph_tween: Tween = null` instance variable. In the `"telegraph"` branch of `_show_enemy_intent()`, the existing tween is killed (`_telegraph_tween.kill()`) if valid before a new one is created. Changed `set_loops(999)` to `set_loops(3)` — three pulses provide adequate visual feedback without running for ~400 seconds.

### CR-04: Fog reveal uses center-distance; player in large room may trigger combat without visual reveal

**Files modified:** `scenes/dungeon/dungeon_scene.gd`
**Commit:** faa0622
**Applied fix:** Replaced the center-distance-only loop in `_update_fog()` with a `rect.has_point(player_cell)` containment check as the primary condition. If the player is inside the room rect, `_reveal_room()` fires immediately regardless of distance to center. The proximity-to-center fallback (`dist <= REVEAL_RADIUS`) is kept for revealing nearby rooms the player has not yet entered.

### CR-05: _on_combat_ended sets _can_move=true unconditionally before checking for death

**Files modified:** `scenes/dungeon/dungeon_scene.gd`
**Commit:** bf2d6c6 (fixed alongside CR-01)
**Applied fix:** Moved `_can_move = true` to the end of `_on_combat_ended()`, after the `if not victory: return` early exit. The dead player can no longer move around the dungeon after a defeat.

### WR-01: TelegraphBanner node may accumulate

**Files modified:** `scenes/combat/combat_scene.gd`
**Commit:** 1eddfea
**Applied fix:** Replaced `get_node_or_null("TelegraphBanner")` + single `queue_free()` in `_execute_enemy_turn()` with a `for child in $EnemyArea.get_children(): if child.name == "TelegraphBanner": child.queue_free()` loop that frees all matching nodes.

### WR-02: Events.combat_ended connected with no disconnect

**Files modified:** `scenes/dungeon/dungeon_scene.gd`
**Commit:** 81392ed
**Applied fix:** Added `_exit_tree()` to `DungeonScene` that checks `Events.combat_ended.is_connected(_on_combat_ended)` and disconnects it. Prevents stale handlers if multiple DungeonScene instances ever exist simultaneously.

### WR-03: _show_victory_overlay adds ColorRect to $HUD without type assertion

**Files modified:** `scenes/dungeon/dungeon_scene.gd`
**Commit:** 18dc81b
**Applied fix:** Added `assert($HUD is CanvasLayer or $HUD is Control, "DungeonScene: $HUD must be a CanvasLayer or Control for overlay to work")` at the top of `_show_victory_overlay()`. Catches misconfigured scene trees at the earliest possible moment in debug builds.

### WR-04: No validation of enemy phase threshold data contract

**Files modified:** `scenes/combat/combat_scene.gd`
**Commit:** 1877fe5
**Applied fix:** Added `_validate_enemy_phases()` function that iterates `enemy_data.phases`, emitting `push_warning()` for: (a) any intermediate phase with `hp_threshold <= 0.0` (boss would never transition), and (b) the last phase with `hp_threshold != 0.0` (sentinel not set). Called from `_start_combat()` before the first state transition.

### WR-05: Combat RNG seeded with dungeon_seed without floor offset

**Files modified:** `scenes/combat/combat_scene.gd`
**Commit:** 1877fe5 (fixed alongside WR-04)
**Applied fix:** Changed seed assignment from `rng.seed = RunData.dungeon_seed if RunData.dungeon_seed != 0 else 1` to `rng.seed = max(1, RunData.dungeon_seed + RunData.floor * 1000)`. Combats on different floors now produce distinct draw pile shuffles.

### WR-06: _generate_rooms id_counter fragility — needs comment about per-generation sequential IDs

**Files modified:** `scripts/dungeon/bsp_generator.gd`
**Commit:** e7fb111
**Applied fix:** Added a five-line comment block above `var id_counter := 0` in `_generate_rooms()` documenting that IDs are per-generation sequential (0…N-1), not stable cross-session identifiers, and warning against storing them in save files without also preserving seed and traversal order.

---

_Fixed: 2026-05-18_
_Fixer: Claude (gsd-code-fixer)_
_Iteration: 1_
