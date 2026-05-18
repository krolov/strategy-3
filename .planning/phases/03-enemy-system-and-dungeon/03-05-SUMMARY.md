---
phase: "03-enemy-system-and-dungeon"
plan: "05"
subsystem: "dungeon"
tags: ["dungeon", "tilemap", "fog-of-war", "player-movement", "room-routing", "combat-handoff"]

dependency_graph:
  requires:
    - "03-01"  # BSPGenerator, GameState.pending_enemy, EnemyData.phases, tileset
    - "03-02"  # BSPGenerator generate() contract verified
    - "03-04"  # Enemy .tres files (goblin, orc_warrior, witch, shield_guard, cursed_archer, dungeon_boss)
  provides:
    - "scenes/dungeon/dungeon_scene.gd — DungeonScene class with full dungeon exploration loop"
    - "scenes/dungeon/dungeon_scene.tscn — wired scene tree with FloorLayer, FogLayer, PlayerToken, Camera2D, HUD"
  affects:
    - "scenes/combat/combat_scene.tscn — transition target after room entry"
    - "scripts/autoloads/GameState.gd — sets pending_enemy before COMBAT transition"
    - "scripts/autoloads/RunData.gd — reads dungeon_seed, floor; increments floor on staircase"
    - "scripts/autoloads/Events.gd — emits room_entered; connects combat_ended"

tech_stack:
  added: []
  patterns:
    - "TileMapLayer tile-by-tile rendering with set_cell() for floor/wall/fog layers"
    - "RayCast2D wall collision for blocking movement"
    - "Manhattan distance fog-of-war with silhouette outlines and room reveal at radius 5"
    - "Seeded RNG for deterministic enemy ID assignment (_assign_enemy_ids)"
    - "is_instance_valid() guard on signal callbacks (combat_ended)"
    - "_last_entered_room_id deduplication for room entry (Pitfall 3)"
    - "FogLayer collision_enabled=false (Pitfall 2 mitigation)"
    - "Camera2D child of PlayerToken for idiomatic Godot 4 camera tracking"

key_files:
  created:
    - "scenes/dungeon/dungeon_scene.gd"
    - "scenes/dungeon/dungeon_scene.tscn"
  modified: []

decisions:
  - "Camera2D is child of PlayerToken (not DungeonScene root) — idiomatic Godot 4 pattern per PATTERNS.md"
  - "FogLayer has collision_enabled=false — wall collision from FloorLayer only; fog must not block player"
  - "Floor 3 staircase-to-boss conversion done in _load_floor() at runtime — BSPGenerator always generates staircase"
  - "DungeonScene does NOT call change_scene_to_file() directly — all transitions via GameState.transition_to()"
  - "shop/rest rooms are Phase 4 stubs — _handle_room_entry() has explicit pass for now"

metrics:
  duration: "4m"
  completed_date: "2026-05-18"
  tasks_completed: 1
  tasks_total: 1
  files_created: 2
  files_modified: 0
---

# Phase 03 Plan 05: DungeonScene — Exploration Controller Summary

## One-Liner

Full DungeonScene controller: BSP dungeon rendering on TileMapLayer with Manhattan fog-of-war (radius 5), WASD tile movement with RayCast2D collision, room-entry routing to CombatScene, staircase floor progression, and HUD floor/HP indicators.

## What Was Built

**Task 1: Build dungeon_scene.tscn scene tree and dungeon_scene.gd script**

Created the central Phase 3 deliverable — the playable dungeon exploration scene that ties together all prior plans' building blocks.

### dungeon_scene.gd (498 lines)

- `class_name DungeonScene extends Node2D`
- Constants: `TILE_SIZE=32`, `REVEAL_RADIUS=5`, `ROOM_COUNT_RANGE=Vector2i(15,20)`, `MAP_SIZE=Vector2i(60,60)`
- `_load_floor(floor_num)`: clears state, calls `BSPGenerator.new().generate(seed+floor, MAP_SIZE)`, floor-3 staircase→boss swap, enemy ID assignment, tile rendering, fog init, player spawn, camera limits, HUD update
- `_render_dungeon()`: fills 60x60 map with wall tiles, carves floor/corridor tiles, fills fog layer
- `_update_fog(cell)`: Manhattan distance reveal at `REVEAL_RADIUS=5`; silhouette (border outline) for all other rooms; full reveal within radius
- `_unhandled_input()` + `_try_move()`: WASD/arrow movement with RayCast2D wall blocking
- `_on_player_moved()` + `_handle_room_entry()`: room entry detection with `_last_entered_room_id` deduplication; routes combat/boss to `GameState.transition_to(COMBAT)`; staircase increments `RunData.floor`
- `_on_combat_ended()`: restores `_can_move`, marks room cleared, victory overlay on floor-3 boss defeat
- `_assign_enemy_ids()`: seeded RNG assigns enemy file names to combat rooms (different seed offset from BSP)
- `_update_hud()`: null-safe updates to FloorLabel and PlayerHPBar/HPLabel

### dungeon_scene.tscn

Node tree:
```
Node2D (DungeonScene)
  TileMapLayer FloorLayer — collision_enabled=true (wall tile has physics polygon)
  TileMapLayer FogLayer   — collision_enabled=false (Pitfall 2 mitigation)
  Node2D PlayerToken
    Camera2D — position_smoothing_enabled=true, speed=8.0
    RayCast2D Ray — for wall collision detection
  Node2D RoomIconLayer
  CanvasLayer HUD (layer=10)
    ColorRect Background
    Panel FloorIndicatorPanel
      Label FloorLabel "Floor 1 / 3"
    ProgressBar PlayerHPBar
      Label HPLabel "80 / 80 HP"
```

### Threat Mitigations Applied

| Threat | Mitigation |
|--------|-----------|
| T-03-05-01: seed=0 | BSPGenerator.generate() uses `max(1, seed)` |
| T-03-05-02: room entry every frame | `_last_entered_room_id` guard; reset on corridor step |
| T-03-05-03: missing enemy .tres → null | `if enemy_res != null` before setting `pending_enemy` |
| T-03-05-04: combat_ended in freed scene | `is_instance_valid(self)` guard in `_on_combat_ended()` |
| T-03-05-05: fog layer blocks player | `collision_enabled = false` in dungeon_scene.tscn |

## Deviations from Plan

None — plan executed exactly as written.

## Known Stubs

| Stub | File | Line | Reason |
|------|------|------|--------|
| `shop`, `rest` room entry is `pass` | `dungeon_scene.gd` | ~334 | Phase 4 deliverable — shop/rest not in Phase 3 scope |
| `_show_victory_overlay()` is a simple ColorRect overlay | `dungeon_scene.gd` | ~360 | Phase 7 will replace with proper victory screen per comment |

These stubs do NOT prevent the plan's goal: the dungeon exploration loop (movement, fog, combat routing, staircase progression, boss room) is fully functional.

## Test Results

All 99 GUT unit tests pass (13 test scripts, 352 asserts, 1.367s).
No new test files were required for this plan — DungeonScene is a scene controller not suitable for headless unit testing; integration verification is via manual Godot editor run.

## Self-Check: PASSED

| Check | Result |
|-------|--------|
| `scenes/dungeon/dungeon_scene.gd` | FOUND |
| `scenes/dungeon/dungeon_scene.tscn` | FOUND |
| `.planning/phases/03-enemy-system-and-dungeon/03-05-SUMMARY.md` | FOUND |
| Commit `4cacdfd` feat(03-05) | FOUND |
