---
phase: 04-economy-and-relics
plan: "09"
subsystem: verification
tags: [verification, bugfix, fog-of-war, deck, draw]
dependency_graph:
  requires: ["04-01", "04-02", "04-03", "04-04", "04-05", "04-06", "04-07", "04-08"]
  provides: ["Phase 4 complete"]
  affects:
    - scripts/autoloads/RunData.gd
    - scenes/dungeon/dungeon_scene.gd
    - scenes/combat/combat_scene.gd
key_files:
  created: []
  modified:
    - scripts/autoloads/RunData.gd
    - scenes/dungeon/dungeon_scene.gd
    - scenes/combat/combat_scene.gd
decisions:
  - "Dungeon state cached in RunData.dungeon_result (rooms + tiles) — not regenerated on combat/shop return; room['revealed'] flag persists on cached dict"
  - "Starting deck expanded to 6 cards (strike×3 + defend×3); draw reduced from 5 to 3 per turn"
  - "RunData.dungeon_result cleared on staircase advance so new floor always generates fresh"
metrics:
  duration: "~30m"
  completed: "2026-05-19"
  tasks_completed: 2
  tasks_total: 2
  files_changed: 3
---

# Phase 04 Plan 09: Verification + Hotfixes Summary

**One-liner:** GUT suite confirmed 139/139 passing; three post-execution bugs fixed (empty starting deck, shop Leave button broken, fog-of-war reset after combat).

## Tasks Completed

| Task | Name | Files |
|------|------|-------|
| 1 | GUT test suite — 139/139 pass | — |
| 2 | Post-execution hotfixes | RunData.gd, dungeon_scene.gd, combat_scene.gd |

## Bugs Fixed

### Bug 1 — Empty starting deck
`reset_for_new_run()` set `deck = []`; deck viewer showed no starting cards.
**Fix:** `deck = ["strike", "strike", "strike", "defend", "defend", "defend"]` (6 cards).
**Draw count:** Reduced from 5 → 3 per turn to match 6-card starting deck.

### Bug 2 — Shop Leave button returned player to wrong room
`RunData.return_room_id` was not set before transitioning to ShopScene, so DungeonScene placed the player at `_rooms[0]` (rest room) on return instead of the shop room.
**Fix:** Added `RunData.return_room_id = room.get("id", -1)` before shop transition in `_on_player_room_entered()`.

### Bug 3 — Fog of war reset after combat/shop
`_revealed_rooms` is local scene state — cleared every time `_load_floor()` runs on DungeonScene reload. Fog re-filled the entire map on return from combat.
**Fix:** Cache the full BSPGenerator result in `RunData.dungeon_result` (rooms array + tiles). On reload, use cached result instead of regenerating. `_reveal_room()` sets `room["revealed"] = true` directly on the cached room dict. `_load_floor()` restores revealed rooms by iterating the cache before `_update_fog()`. Cache cleared on floor advance (staircase) and new run.

## Architecture: dungeon_result cache

```
RunData.dungeon_result: Dictionary
  └── "floor": int          — floor number this result belongs to
  └── "rooms": Array        — room dicts with mutable state:
      └── room["cleared"]   — persisted from RunData.cleared_rooms on first gen
      └── room["revealed"]  — set by _reveal_room(), survives scene transitions
  └── "floor_tiles": Array  — Vector2i list for tile rendering
  └── "corridor_tiles": Array
```

`_load_floor()` cache logic:
- Cache hit (`dungeon_result["floor"] == floor_num`): use directly, skip BSPGenerator
- Cache miss: generate → apply boss/enemy/cleared state → store in RunData

## GUT Results

```
Scripts:  15
Tests:   139
Passing: 139
Asserts: 530
Time:    4.9s
---- All tests passed! ----
```

## Requirements Delivered

All Phase 4 success criteria confirmed:

| Criterion | Status |
|-----------|--------|
| ECON-01: Credits award after combat | ✅ |
| ECON-02: RewardScene with 3 card choices | ✅ |
| ECON-03: ShopScene with cards, relics, removal | ✅ |
| RELI-01: 10 relics with passive effects | ✅ |
| RELI-02: Relic effects active during combat | ✅ |
| RELI-03: Relic HUD row in dungeon + combat | ✅ |
| CARD-03: Deck viewer in dungeon + combat | ✅ |
| CARD-04: Floor loot card drop (30% chance) | ✅ |
| UI-04: Deck button shows count | ✅ |
