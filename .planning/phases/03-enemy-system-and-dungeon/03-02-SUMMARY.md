---
phase: 03-enemy-system-and-dungeon
plan: "02"
subsystem: dungeon-generation
tags: [bsp, dungeon, procedural-generation, tdd, gut-tests, gdscript]
dependency_graph:
  requires: []
  provides: [BSPGenerator]
  affects: [scenes/dungeon/dungeon_scene.gd]
tech_stack:
  added: []
  patterns: [BSP-tree-split, L-shaped-corridor-carving, seeded-rng-determinism]
key_files:
  created:
    - scripts/dungeon/bsp_generator.gd
    - test/unit/test_bsp_generator.gd
  modified: []
decisions:
  - "MIN_PARTITION_SIZE=8 with SPLIT_DEPTH=4 on 60x60 map reliably yields 15-20 rooms (verified empirically via GUT)"
  - "Explicit int type annotations required in GDScript when accessing Array[Variant] elements via arithmetic — inference fails at parse time"
  - "Boss room assignment deferred to DungeonScene (depends on floor number) — BSPGenerator assigns 'staircase' as last room; DungeonScene replaces with 'boss' on floor 3"
  - "rng.seed = max(1, seed_value) mitigates T-03-02-01: seed=0 produces non-random sequence in RandomNumberGenerator"
metrics:
  duration: "~2 minutes"
  completed: "2026-05-18T10:28:00Z"
  tasks_completed: 2
  files_created: 2
  files_modified: 0
---

# Phase 3 Plan 02: BSPGenerator Dungeon Layout Producer Summary

**One-liner:** Headless BSP dungeon generator producing 15-20 rooms per run via recursive binary space partitioning with seeded RNG, L-shaped corridors, and room type distribution.

## What Was Built

`BSPGenerator` is a `RefCounted` GDScript class with no scene-tree dependencies. Calling `generate(seed_value, map_size)` returns a Dictionary with four keys:

- `rooms` — Array of Dictionaries with `id`, `rect: Rect2i`, `type`, `enemy_id`, `cleared`
- `floor_tiles` — Array[Vector2i] of all tiles inside rooms
- `corridor_tiles` — Array[Vector2i] of L-shaped corridor cells between sibling BSP nodes
- `map_size` — Vector2i passed through from input

Room types assigned deterministically: last room = `"staircase"`, one `"shop"` and one `"rest"` at shuffled interior positions, remaining rooms = `"combat"`.

## TDD Gate Compliance

RED gate commit: `e6e6e02` — `test(03-02): add failing tests for BSPGenerator dungeon layout`
GREEN gate commit: `971c47a` — `feat(03-02): implement BSPGenerator headless dungeon layout producer`

Both gates present and in correct order.

## Tasks Completed

| Task | Description | Commit |
|------|-------------|--------|
| RED  | 10 failing GUT tests covering all DUNG-01/DUNG-02 assertions | e6e6e02 |
| GREEN | BSPGenerator implementation — all 10 tests pass, full suite 76/76 | 971c47a |

## Verification

```
godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_bsp_generator.gd -gexit
```
Result: 10/10 passed.

```
godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://test/unit/ -gprefix=test_ -gexit
```
Result: 76/76 passed (all scripts). No regressions.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Explicit int type annotations required in _generate_rooms and _assign_room_types**
- **Found during:** GREEN phase (first test run)
- **Issue:** GDScript parse-time inference fails for variables assigned from `leaf.size.x - ROOM_PADDING * 2` and array element access when the surrounding type is `Variant`. Error: "Cannot infer the type of variable because the value doesn't have a set type."
- **Fix:** Added explicit `: int` annotations to `max_w`, `max_h`, `w`, `h`, `pad_x`, `pad_y`, `x`, `y`, `j`, `tmp` in `_generate_rooms` and `_assign_room_types`.
- **Files modified:** `scripts/dungeon/bsp_generator.gd`
- **Commit:** 971c47a (fix folded into GREEN commit)

## Known Stubs

None. All rooms are assigned real types from the generate() call. `enemy_id` starts as `""` intentionally — it will be populated by EnemySystem (Plan 01/03) when a combat room is entered.

## Threat Flags

No new security surface introduced. All threat mitigations from the plan's `<threat_model>` are implemented:
- T-03-02-01: `rng.seed = max(1, seed_value)` applied
- T-03-02-02: `SPLIT_DEPTH = 4` hard cap applied
- T-03-02-03: accepted (map always 60x60)
- T-03-02-04: mitigated by GUT test_room_count_is_in_range assertion

## Self-Check: PASSED

Files exist:
- scripts/dungeon/bsp_generator.gd — FOUND
- test/unit/test_bsp_generator.gd — FOUND

Commits exist:
- e6e6e02 (RED test) — FOUND
- 971c47a (GREEN impl) — FOUND
