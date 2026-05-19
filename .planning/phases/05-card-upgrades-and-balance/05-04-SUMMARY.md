---
phase: 05-card-upgrades-and-balance
plan: 04
subsystem: rest-scene
tags: [godot, scene, rest, deck-mutation, ui, card-upgrade]
dependency_graph:
  requires:
    - Plan 05-01 (test/unit/test_rest_scene_deck_mutation.gd)
    - Plan 05-02 (CardRegistry overlay assembly + Phase.REST enum + 8 .upgrade.tres)
    - Plan 05-03 (RunStats + Events.run_ended emit — orthogonal, not consumed by RestScene)
  provides:
    - Playable rest-site loop (enter → choose/skip → return → cleared)
    - scenes/rest/rest_scene.tscn + scenes/rest/rest_scene.gd
  affects:
    - DungeonScene._handle_room_entry rest case (was stub, now active route)
key_files:
  created:
    - scenes/rest/rest_scene.gd
    - scenes/rest/rest_scene.tscn
  modified:
    - scenes/dungeon/dungeon_scene.gd
decisions:
  - "RestScene marks RunData.cleared_rooms itself in _exit_to_dungeon (not DungeonScene._on_combat_ended) — both pick and skip clear (D-R-06)"
  - "Upgrade applies via RunData.deck.erase(id) + append(id+'_plus') — Array.erase removes first match only (D-R-05)"
  - "Disabled (greyed) rows used for already-upgraded ids or ids without a registered _plus overlay (D-R-03)"
  - "Title placeholder 'Rest Site' in .tscn is overwritten at runtime by _ready() — purely cosmetic for editor preview"
verification:
  automated:
    - "test/unit/test_rest_scene_deck_mutation.gd: 4/4 GREEN"
    - "Full unit suite: 161/161 GREEN, 590 asserts, ~5s"
    - "Godot --headless --quit: no parse/load errors for rest_scene.tscn"
  human:
    status: "deferred"
    note: "User opted to defer the 9-step manual UAT (steps cover scene transition, row layout, pick mutation, skip path, cleared-room guard, re-entry block, upgraded-card damage in combat). Defer is recorded here; suggest running UAT before milestone v1.0 sign-off."
metrics:
  duration: "~15m (inline orchestrator execution)"
  completed: "2026-05-19"
  tasks_completed: 3
  tasks_total: 3
  files_changed: 3
---

# Plan 05-04: RestScene + dungeon routing

## What was built

The rest-site loop is end-to-end functional:

1. **DungeonScene routing** — `_handle_room_entry` `"rest"` case (previously a `pass` stub) now:
   - Returns early if `room.cleared` is true (D-R-06 re-entry guard)
   - Sets `GameState.pending_room_id`/`pending_room_type` + `RunData.return_room_id`
   - Disables movement and transitions to `Phase.REST` via `GameState.transition_to`

2. **RestScene controller** (`scenes/rest/rest_scene.gd`) — populates a deck list with:
   - **Upgradeable rows**: enabled Button with text `"<name> <cost> cr · <base_desc> → <plus_desc>"`, bound to `_on_card_picked(id)`
   - **Disabled rows**: for `_plus`-suffixed ids or ids without a registered `_plus` overlay; shows `"(already upgraded)"`
   - Pick handler: `RunData.deck.erase(id)` + `RunData.deck.append(id + "_plus")` (D-R-05 — first match only)
   - Leave handler: deck untouched
   - Both paths funnel through `_exit_to_dungeon()` which appends `pending_room_id` to `RunData.cleared_rooms` (idempotent) and transitions back to `Phase.DUNGEON`

3. **Scene tree** (`scenes/rest/rest_scene.tscn`) — Control root with `Background` (ColorRect), `TitleLabel`, `ScrollContainer/CardListVBox`, `LeaveButton`. Node names match the `@onready` paths in the controller exactly.

## Verification

- **Automated:** `test_rest_scene_deck_mutation.gd` reports 4/4 GREEN (was 1/4 GREEN before this plan). Full unit suite remains at 161/161 GREEN with 590 asserts.
- **Scene load:** `godot --headless --quit` produced no `rest`-related parse or load errors.
- **Human UAT:** **deferred** by user. The 9-step walkthrough (scene transition, row layout, pick mutation, deck-viewer sync, cleared-room guard, re-entry block, upgraded-card damage in combat, skip-path verification) was not executed in this session. Re-run before milestone v1.0 sign-off.

## Forward path

Only Plan 05-05 remains in Phase 5 — CARD-06 regression verification (Phase 4 shop card-removal, manual smoke checks for credit-block visibility and deck-viewer sync). No new code.
