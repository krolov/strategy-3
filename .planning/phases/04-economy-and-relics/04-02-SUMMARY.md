---
phase: 04-economy-and-relics
plan: "02"
subsystem: autoloads
tags: [credits, relic-registry, card-registry, game-state, infrastructure]
dependency_graph:
  requires: []
  provides:
    - RunData.credits field (replaces RunData.gold)
    - CardRegistry.get_all_ids() helper
    - GameState.pending_loot_card_id transit field
    - RelicRegistry autoload stub
  affects:
    - scripts/autoloads/SaveManager.gd
    - project.godot
tech_stack:
  added: []
  patterns:
    - consume-once transit field (pending_loot_card_id cleared by RewardScene._ready())
    - untyped stub return to avoid forward-reference parse errors
key_files:
  created:
    - scripts/autoloads/RelicRegistry.gd
  modified:
    - scripts/autoloads/RunData.gd
    - scripts/autoloads/CardRegistry.gd
    - scripts/autoloads/GameState.gd
    - scripts/autoloads/SaveManager.gd
    - project.godot
decisions:
  - "RelicRegistry stub uses untyped get_relic() return to avoid forward-reference to RelicData (which Plan 03 creates)"
  - "SaveManager.gd updated atomically with RunData.gd rename to prevent save-key mismatch at runtime"
metrics:
  duration: "~3 minutes"
  completed: "2026-05-18T21:54:25Z"
  tasks_completed: 2
  files_modified: 5
  files_created: 1
---

# Phase 4 Plan 02: Infrastructure Rename and Additions Summary

Atomic credits-rename and three autoload additions: RunData.gold → credits, CardRegistry.get_all_ids(), GameState.pending_loot_card_id, and RelicRegistry stub as 7th autoload.

## What Was Built

Four changes enabling all Phase 4 economy scenes to build on a consistent foundation:

1. **RunData.credits** — renamed from `gold` across all three occurrence sites (field declaration, `reset_for_new_run()`, `populate_from_save()`) with save-key updated to `"credits"` (old saves default to 0 silently).

2. **CardRegistry.get_all_ids()** — one-line helper returning `_cards.keys()`, enabling RewardScene (Plan 05) and ShopScene (Plan 06) to enumerate the full card pool for random selection.

3. **GameState.pending_loot_card_id** — consume-once String transit field for the DungeonScene → RewardScene handoff of floor loot card IDs, following the same pattern as the existing `pending_enemy` field.

4. **RelicRegistry stub** — syntactically valid GDScript registered as the 7th autoload in project.godot. Provides `get_relic()` (untyped return), `get_all_ids()`, `apply_combat_start_effects()`, and `apply_turn_start_effects()` as no-ops. Full implementation in Plan 03.

## Tasks Completed

| Task | Name | Commit | Key Files |
|------|------|--------|-----------|
| 1 | Rename RunData.gold → RunData.credits | 080ac76 | RunData.gd, SaveManager.gd |
| 2 | Add get_all_ids, pending_loot_card_id, RelicRegistry stub | 8c1e69f | CardRegistry.gd, GameState.gd, project.godot, RelicRegistry.gd |

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Fixed SaveManager.gd gold key mismatch**
- **Found during:** Task 1
- **Issue:** SaveManager.gd line 19 referenced `run_data.gold` and serialized to key `"gold"`. Renaming RunData.gold to credits without updating SaveManager would cause a runtime error (property not found) and silently persist the wrong save key.
- **Fix:** Updated `"gold": run_data.gold` to `"credits": run_data.credits` in `save_run()` and added rename comment.
- **Files modified:** scripts/autoloads/SaveManager.gd
- **Commit:** 080ac76

## Known Stubs

| File | Stub | Reason |
|------|------|--------|
| scripts/autoloads/RelicRegistry.gd | All methods are no-ops | Intentional stub; full implementation in Phase 4 Plan 03 |
| scripts/autoloads/RelicRegistry.gd | `get_relic()` has untyped return | RelicData resource class does not yet exist; Plan 03 creates it and will add typed return |

## Threat Flags

No new threat surface introduced beyond what is in the plan's threat model.

## Self-Check: PASSED

- [x] `scripts/autoloads/RunData.gd` exists with `var credits: int = 0`
- [x] `scripts/autoloads/CardRegistry.gd` has `func get_all_ids() -> Array:`
- [x] `scripts/autoloads/GameState.gd` has `var pending_loot_card_id: String = ""`
- [x] `project.godot` has `RelicRegistry="*res://scripts/autoloads/RelicRegistry.gd"`
- [x] `scripts/autoloads/RelicRegistry.gd` exists with `extends Node`
- [x] Zero `gold` references remain in `scripts/` and `scenes/`
- [x] Commits 080ac76 and 8c1e69f exist in git log
