---
phase: 02-card-combat-sandbox
plan: "06"
subsystem: combat-ui
status: checkpoint-pending
tags:
  - godot
  - combat
  - ui
  - scene-assembly
dependency_graph:
  requires:
    - 02-04 (CardUI scene + card_ui.gd)
    - 02-05 (combat_scene.gd FSM)
  provides:
    - scenes/combat/combat_scene.tscn (fully assembled combat scene)
    - Full UI update loop (HP bars, energy, deck piles, intent display, result overlay)
  affects:
    - scenes/combat/combat_scene.gd (added @onready refs, UI methods, _ready stub init)
tech_stack:
  added:
    - combat_scene.tscn: Godot 4 text scene format with anchor-based layout
  patterns:
    - "@onready wiring: @onready refs + null-guard update methods (T-02-06-01)"
    - "Anchor percent layout: direct-child nodes of Control root, anchor_top/bottom for proportional areas"
    - "Signal guard: _on_card_clicked() guards state != PLAYER_TURN (T-02-06-02)"
    - "Tween bind_node: _flash_damage_on_hp_bar() uses bind_node() for safe cleanup"
key_files:
  created:
    - path: scenes/combat/combat_scene.tscn
      purpose: "Full combat scene with UI node hierarchy matching all @onready paths"
  modified:
    - path: scenes/combat/combat_scene.gd
      purpose: "Added 13 @onready refs, _update_ui(), _show_result(), _clear_intent_display(), _flash_damage_on_hp_bar(), _on_card_clicked(), _update_hand_playability(); updated _ready() with stub EnemyData init"
decisions:
  - "Used direct-child anchor layout (not VBoxContainer) so @onready paths like $HandArea, $ActionBar/EndTurnButton match without MainLayout prefix"
  - "Stub EnemyData initialized in _ready() with if enemy_data == null guard — allows inspector override"
  - "preload() used in _spawn_card_ui() (compile-time path check) instead of @export PackedScene"
metrics:
  plan_start: "2026-05-18T00:00:00Z"
  completed_date: "2026-05-18"
  duration_minutes: 25
  tasks_total: 2
  tasks_completed: 1
  files_created: 1
  files_modified: 1
---

# Phase 02 Plan 06: Combat Scene Assembly + D-12 Fun Gate — Summary

**One-liner:** Full combat UI wired — combat_scene.tscn assembled with HP bars, energy display, intent display, result overlay, and deck pile counts all connected to the FSM via @onready refs.

## Status: STOPPED AT CHECKPOINT (human-verify)

Task 1 (automated) is complete and committed. Task 2 (D-12 fun gate) requires the developer to play ~5 fights in the Godot editor and report whether the combat loop feels fun.

## What Was Built (Task 1)

### combat_scene.tscn

Full UI node hierarchy per UI-SPEC, with all areas as direct children of the root `CombatScene` (Control, full-viewport anchored). Layout uses Godot anchor percentages:

| Area | Anchor | Contents |
|------|--------|----------|
| EnemyArea | 0%–35% vertical | EnemyPanel → EnemyNameLabel, EnemyIntentDisplay (IntentIcon + IntentLabel), EnemyHPBar/HPLabel, EnemyStatusRow |
| PlayerArea | 35%–50% vertical | PlayerHPBar/HPLabel, EnergyDisplay/EnergyLabel, PlayerStatusRow |
| HandArea | 50%–85% vertical | Empty at scene start; CardUI nodes spawned at runtime |
| ActionBar | 85%–100% vertical | DeckPileInfo (DrawCountLabel + DiscardCountLabel), EndTurnButton |
| ResultLabel | Center overlay | Hidden at start; shown at COMBAT_END |

`EndTurnButton.pressed` signal connected to `_on_end_turn_pressed` in the scene's `[connection]` block.

### combat_scene.gd Updates

- **13 @onready refs** added (replacing the 2 Plan 05 stubs with full set)
- **`_ready()`**: initializes stub `EnemyData` (attack 6 / block 5 / weakness 1 cycle, 40 HP) if not set in inspector
- **`_update_ui()`**: refreshes all HP bars, energy label, deck pile counts, enemy name — all null-guarded
- **`_show_enemy_intent()`**: shows `EnemyIntentDisplay` with intent icon color (#E53935 attack / #1E88E5 block) and text
- **`_clear_intent_display()`**: hides `EnemyIntentDisplay` after ENEMY_TURN and at COMBAT_END
- **`_flash_damage_on_hp_bar(bar)`**: tweens `modulate` → #FF4444 → WHITE using `bind_node()` for safe cleanup
- **`_show_result(victory)`**: shows `ResultLabel` with "You Win!" (#4CAF50) or "You Lose!" (#E53935)
- **`_on_card_clicked()`**: new signal receiver with `state != PLAYER_TURN` guard (T-02-06-02)
- **`_update_hand_playability()`**: called at PLAYER_TURN start and after each card play
- **`_spawn_card_ui()`**: updated to use `preload()` and connect `_on_card_clicked`
- **`_execute_enemy_turn()`**: calls `_flash_damage_on_hp_bar(player_hp_bar)` on attack, `_clear_intent_display()` after acting
- **`_end_combat()`**: calls `_show_result()`, `_clear_intent_display()`, `_update_ui()`
- **`_start_player_turn()`**: calls `_update_ui()` and `_update_hand_playability()`

## Commits

| Task | Commit | Files |
|------|--------|-------|
| Task 1: Build combat_scene.tscn + wire UI | `384714e` | scenes/combat/combat_scene.tscn (created), scenes/combat/combat_scene.gd (modified) |

## Deviations from Plan

### Auto-fixed Issues

None — plan executed as written for Task 1.

### Design Adjustments

**1. [Alignment - Layout] Used anchor-based layout instead of VBoxContainer**
- **Reason:** The @onready paths in combat_scene.gd use `$HandArea`, `$ActionBar/EndTurnButton`, etc. (direct children of root). A VBoxContainer intermediary (`MainLayout`) would require `$MainLayout/HandArea` paths, contradicting the plan spec.
- **Fix:** All major areas (EnemyArea, PlayerArea, HandArea, ActionBar) are direct children of the root Control node, positioned with `anchor_top`/`anchor_bottom` percentages.

## Checkpoint: D-12 Fun Gate (Task 2)

**Status:** AWAITING HUMAN VERIFICATION

**Instructions:**
1. Open Godot 4.4 editor, load project at `/Users/krolov/study/strategy-3`
2. Open `scenes/combat/combat_scene.tscn` and run (F6)
3. Play ~5 complete combat fights
4. Verify: HP bars, energy display, intent display, deck pile counts, victory/defeat overlays
5. Answer: "Do I want to play another fight?" → YES = `approved`, NO = `balance issue: [description]`

## Known Stubs

| Stub | File | Reason |
|------|------|--------|
| Stub Enemy (attack 6 / block 5 / weakness 1, 40 HP) | `combat_scene.gd _ready()` | Phase 2 intentional — Phase 3 loads EnemyData from .tres files |
| PlayerHPBar default max_value = 80 | `combat_scene.tscn` | Set from RunData.max_hp at runtime; .tscn default is placeholder |

## Threat Surface Scan

No new network endpoints, auth paths, or file access patterns introduced. The `.tscn` ResultLabel and intent labels are display-only per threat register (T-02-06-01). EndTurnButton is gated by FSM state (T-02-06-02). No new threats beyond those already in the plan's threat model.

## Self-Check: PASSED

- [x] `scenes/combat/combat_scene.tscn` exists and contains HandArea, EndTurnButton, EnemyIntentDisplay, ResultLabel, combat_scene.gd reference
- [x] `scenes/combat/combat_scene.gd` contains `_update_ui()`, `_show_result()`, `_clear_intent_display()`, `_flash_damage_on_hp_bar()`
- [x] No actual `await` calls in combat_scene.gd
- [x] Commit `384714e` exists in git log
- [x] SUMMARY.md committed before returning checkpoint
