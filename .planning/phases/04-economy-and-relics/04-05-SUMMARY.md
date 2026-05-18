---
phase: 04-economy-and-relics
plan: "05"
subsystem: reward-flow
tags: [reward, card-selection, floor-loot, credits, combat-routing]
dependency_graph:
  requires: ["04-03", "04-04"]
  provides: ["RewardScene", "credit-award-popup", "floor-loot-flag"]
  affects: ["scenes/combat/combat_scene.gd", "scenes/dungeon/dungeon_scene.gd"]
tech_stack:
  added: []
  patterns:
    - "consume-once GameState.pending_loot_card_id handoff between DungeonScene → CombatScene → RewardScene"
    - "bind_node() Tween for floating credit popup (no await, Pitfall 2 safe)"
    - "deep_duplicate() before deck.append(id) — never store Resource in RunData.deck"
    - "seeded RNG with floor-offset for deterministic floor_loot assignment"
key_files:
  created:
    - scenes/reward/reward_scene.gd
    - scenes/reward/reward_scene.tscn
  modified:
    - scenes/combat/combat_scene.gd
    - scenes/dungeon/dungeon_scene.gd
decisions:
  - "CombatScene reads pending_loot_card_id in _ready() and stores as _combat_loot_card_id; passes back via pending_loot_card_id in _on_restart_timer_timeout() before REWARD transition — avoids DungeonScene needing direct access to CombatScene's state"
  - "Credit award uses existing class-level rng (seeded in _start_combat()) — no new RNG instance needed"
  - "Boss floor 3 victory early-return executes BEFORE REWARD routing, preserving T-04-05-04 mitigation"
metrics:
  duration: "~15 minutes"
  completed: "2026-05-19"
  tasks_completed: 2
  files_changed: 4
---

# Phase 04 Plan 05: Post-Combat Card Reward Flow Summary

Post-combat card reward flow implemented: RewardScene (pick 1 of 3 cards + optional floor loot), credit award popup (+15–40 cr), and 30% floor loot flag generation.

## Tasks Completed

| Task | Description | Commit |
|------|-------------|--------|
| 1 | Add credit award + REWARD routing to CombatScene; floor_loot flag in DungeonScene | bc86e76 |
| 2 | Create RewardScene (.tscn + .gd) | 850a836 |

## What Was Built

### Task 1: CombatScene + DungeonScene modifications

**combat_scene.gd:**
- Added `_combat_loot_card_id: String = ""` class field
- `_ready()` now consumes `GameState.pending_loot_card_id` into `_combat_loot_card_id` (consume-once)
- `_on_restart_timer_timeout()` victory path: awards 15–40 cr via `rng.randi_range()`, calls `_show_credit_award_popup()`, then routes non-boss victories to `Phase.REWARD` via `reward_scene.tscn`
- Boss floor 3 early-return executes before REWARD routing (T-04-05-04 preserved)
- `_show_credit_award_popup(amount)` helper: floating gold label with bind_node() Tween

**dungeon_scene.gd:**
- `_assign_enemy_ids()` now sets `floor_loot = (rng.randf() < 0.30)` and `loot_card_id` from CardRegistry pool for qualifying rooms
- `_handle_room_entry()` combat case: sets `GameState.pending_loot_card_id = room.get("loot_card_id", "")` before combat transition
- `_handle_room_entry()` boss case: clears `GameState.pending_loot_card_id = ""` (no loot for bosses)

### Task 2: RewardScene

**reward_scene.gd:**
- `_ready()`: consumes `pending_loot_card_id`, seeds RNG, spawns 3 random cards from CardRegistry, shows floor loot 4th card if loot_id non-empty (null-checked)
- `_on_card_selected()`: calls `card_data.deep_duplicate()`, appends copy's `.id` to `RunData.deck`, transitions to DUNGEON
- `_on_skip_pressed()`: transitions to DUNGEON without modifying deck

**reward_scene.tscn:**
- Root Control with full-rect anchors, dark background (#1A1A2E)
- CardRow HBoxContainer (CENTER alignment)
- FloorLootContainer VBoxContainer (visible=false by default) + FloorLootBadge label
- SkipButton at bottom center

## Deviations from Plan

None — plan executed exactly as written.

## Threat Mitigations Applied

| Threat ID | Mitigation |
|-----------|------------|
| T-04-05-01 | `card_data.deep_duplicate()` called in `_on_card_selected()` before `RunData.deck.append()` |
| T-04-05-02 | `CardRegistry.get_card(loot_id)` null-checked; `floor_loot_container.visible = false` if null |
| T-04-05-04 | Boss early-return block executes before REWARD routing in `_on_restart_timer_timeout()` |

## Known Stubs

None — all data flows are wired. RewardScene reads live CardRegistry data; credits are written to RunData.credits; floor_loot flag is set deterministically.

## Self-Check: PASSED

- `scenes/reward/reward_scene.gd` exists: FOUND
- `scenes/reward/reward_scene.tscn` exists: FOUND
- Commit bc86e76 (combat_scene.gd + dungeon_scene.gd): FOUND
- Commit 850a836 (reward_scene files): FOUND
- `Phase.REWARD` in combat_scene.gd: 1 occurrence (line 607)
- `RunData.credits +=` in combat_scene.gd: 1 occurrence (line 593)
- `floor_loot` in dungeon_scene.gd: 3 occurrences
- `deep_duplicate` in reward_scene.gd: 1 functional occurrence
- `FloorLootContainer` in reward_scene.tscn: present
- `SkipButton` in reward_scene.tscn: present
