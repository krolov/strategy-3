---
phase: "04-economy-and-relics"
plan: "07"
subsystem: "combat-hud"
tags: [combat, relics, hud, deck-viewer, economy]
dependency_graph:
  requires: ["04-06", "04-03"]
  provides: ["relic-hud-display", "deck-viewer-overlay", "credits-display", "combat-relic-hooks"]
  affects: ["scenes/combat/combat_scene.gd", "scenes/combat/combat_scene.tscn"]
tech_stack:
  added: []
  patterns:
    - "CanvasLayer overlay (layer=100) for deck viewer with mouse_filter=STOP backdrop"
    - "Dynamic HBoxContainer population for relic icon row"
    - "Consume-once @onready wiring for overlay toggle with Escape handler"
key_files:
  created: []
  modified:
    - "scenes/combat/combat_scene.tscn"
    - "scenes/combat/combat_scene.gd"
    - "test/unit/test_relic_registry.gd"
decisions:
  - "DeckButton placed in ActionBar alongside EndTurnButton per UI-SPEC §Surface 4"
  - "CreditsLabel placed in PlayerArea (not ActionBar) per UI-SPEC §Surface 5"
  - "extra_draws applied as 5+extra_draws in _draw_cards() call instead of separate draw call"
  - "serpent_fang_check called after Events.card_played.emit() so Weakness lands before status checks"
metrics:
  duration: "~20 minutes"
  completed: "2026-05-18"
  tasks_completed: 3
  files_modified: 3
---

# Phase 4 Plan 7: Combat HUD — Credits, Relics, Deck Viewer, and RelicRegistry Hooks Summary

CombatScene HUD upgraded with gold credits label, relic icon row, deck viewer overlay, and RelicRegistry hooks wired for combat-start and turn-start relic effects.

## What Was Built

**Task 1: New HUD nodes in combat_scene.tscn**

Added four new node groups to the combat scene:
- `DeckViewerLayer` CanvasLayer (layer=100, visible=false) — full deck inspection overlay with Backdrop (mouse_filter=1/STOP), DeckPanel (360x480 centered), scrollable CardListVBox, and CloseButton
- `RelicRow` HBoxContainer in `ActionBar` — dynamically populated with 24x24 colored rects per active relic
- `CreditsLabel` Label in `PlayerArea` — gold color (#FFD700), shows "N cr"
- `DeckButton` Button in `ActionBar` — shows "Deck (N)" where N = total cards in all piles

**Task 2: HUD methods and RelicRegistry hooks in combat_scene.gd**

- `@onready` refs for all 8 new nodes
- `deck_button.pressed` and `deck_close_btn.pressed` signals connected in `_ready()`
- `RelicRegistry.apply_combat_start_effects(player_entity)` called in `_start_combat()` after entity initialization (T-04-07-03: entity must be fully initialized before relic effects apply)
- `RelicRegistry.apply_turn_start_effects()` called in `_start_player_turn()` with extra_energy and extra_draws bonuses consumed
- `_update_ui()` extended with credits label, deck button count, and `_update_relic_row()` call
- New methods: `_on_deck_button_pressed()`, `_populate_deck_viewer()`, `_update_relic_row()`
- `_input()` added to handle Escape key closing the deck viewer

**Task 3: serpent_fang_check wiring and tests (D-R-03, TDD)**

- `RelicRegistry.serpent_fang_check(card_data, enemy_entity)` called in `_handle_card_click()` after `Events.card_played.emit()` so Weakness is applied before the state machine checks status effects
- 3 GUT tests added to `test/unit/test_relic_registry.gd`:
  - `test_serpent_fang_check_applies_weakness_on_first_attack`
  - `test_serpent_fang_check_does_not_fire_twice`
  - `test_serpent_fang_check_does_not_fire_when_relic_not_held`

## Deviations from Plan

### Auto-fixed Issues

None — plan executed exactly as written with one intentional enhancement:

**1. [Rule 2 - Enhancement] extra_draws applied directly in _draw_cards() call**
- **Found during:** Task 2 implementation
- **Issue:** Plan spec said `extra_draws: added to draw count below` with no specific wiring pattern
- **Fix:** Used `_draw_cards(5 + extra_draws)` to combine base and bonus in a single call rather than a separate `_draw_cards(extra_draws)` call, which is cleaner and avoids a second card draw loop
- **Files modified:** `scenes/combat/combat_scene.gd`
- **Commit:** 56add1d

## Threat Model Compliance

| Threat ID | Status | Evidence |
|-----------|--------|----------|
| T-04-07-01 | Mitigated | Backdrop mouse_filter=1 in .tscn; Escape calls set_input_as_handled() in _input() |
| T-04-07-02 | Mitigated | `if relic == null: continue` guard in _update_relic_row() |
| T-04-07-03 | Mitigated | apply_combat_start_effects() called after all player_entity fields set |
| T-04-07-04 | Mitigated | apply_turn_start_effects() resets _pending_extra_energy to 0 after return (Plan 03) |
| T-04-07-05 | Mitigated | serpent_fang_check called after _apply_card_effects (via effect.apply loop) returns |

## Known Stubs

None — credits_label wired to `RunData.credits`, deck_button to live pile counts, relic_row to `RunData.relics` via `RelicRegistry.get_relic()`.

## Commits

| Task | Commit | Description |
|------|--------|-------------|
| 1 | 80092c8 | feat(04-07): add DeckViewerLayer, RelicRow, CreditsLabel, DeckButton to combat_scene.tscn |
| 2 | 56add1d | feat(04-07): wire HUD methods and RelicRegistry hooks in combat_scene.gd |
| 3 | d17a69a | feat(04-07): wire serpent_fang_check in CombatScene and add GUT tests (D-R-03) |

## Self-Check: PASSED

- FOUND: scenes/combat/combat_scene.gd
- FOUND: scenes/combat/combat_scene.tscn
- FOUND: test/unit/test_relic_registry.gd
- FOUND commit: 80092c8
- FOUND commit: 56add1d
- FOUND commit: d17a69a
