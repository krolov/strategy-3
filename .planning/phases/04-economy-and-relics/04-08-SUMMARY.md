---
phase: 04-economy-and-relics
plan: "08"
subsystem: dungeon-hud
tags: [hud, relic-display, deck-viewer, credits, dungeon]
dependency_graph:
  requires: ["04-06", "04-03"]
  provides: ["DungeonScene credits display", "DungeonScene relic HUD row", "DungeonScene deck viewer overlay"]
  affects: ["scenes/dungeon/dungeon_scene.gd", "scenes/dungeon/dungeon_scene.tscn"]
tech_stack:
  added: []
  patterns: ["CanvasLayer overlay for deck viewer", "HBoxContainer relic row with ColorRect icons", "null-guard HUD update pattern"]
key_files:
  created: []
  modified:
    - scenes/dungeon/dungeon_scene.tscn
    - scenes/dungeon/dungeon_scene.gd
decisions:
  - "DeckViewerLayer uses layer=100 (above HUD layer=10) so deck panel renders over all dungeon elements"
  - "_input() used (not _unhandled_input) for deck viewer close to intercept Escape before dungeon movement handler"
  - "_update_relic_row() called every _update_hud() call (no caching) — consistent with _populate_deck_viewer() rebuild-on-open pattern"
metrics:
  duration: "~10m"
  completed: "2026-05-19"
  tasks_completed: 2
  tasks_total: 2
  files_changed: 2
---

# Phase 04 Plan 08: DungeonScene HUD — Credits, Relics, Deck Viewer Summary

**One-liner:** Added CreditsLabel ("[N] cr" in gold), RelicRow (up to 6 colored 24x24 relic icons with tooltips), and DeckViewerLayer overlay (Backdrop + DeckPanel with ScrollContainer card list, toggled by DeckButton "Deck (N)", closed by Escape/CloseButton) to DungeonScene HUD.

## Tasks Completed

| Task | Name | Commit | Files |
|------|------|--------|-------|
| 1 | Add DeckViewerLayer, RelicRow, CreditsLabel, DeckButton to dungeon_scene.tscn | d3c59ad | scenes/dungeon/dungeon_scene.tscn |
| 2 | Wire HUD methods in dungeon_scene.gd | 0d8e8c9 | scenes/dungeon/dungeon_scene.gd |

## What Was Built

### Task 1 — dungeon_scene.tscn nodes added

Four new node groups appended to the scene:

- **RelicRow** (`HBoxContainer`, `parent="HUD"`, offset 72/8): container for per-relic ColorRect icons
- **CreditsLabel** (`Label`, `parent="HUD"`, offset 72/168): shows "[N] cr" in gold (#FFD700)
- **DeckButton** (`Button`, `parent="HUD"`, offset 108/8): "Deck (N)" button, minimum size 80x32
- **DeckViewerLayer** (`CanvasLayer`, `parent="."`, layer=100, visible=false): full overlay with:
  - `Backdrop` ColorRect (anchor full screen, mouse_filter=STOP to block dungeon input)
  - `DeckPanel` Panel (360x480, centered via anchors)
  - `PanelVBox` → `TitleRow` (TitleLabel + CloseButton) → `Divider` → `CardList` (ScrollContainer) → `CardListVBox` → `EmptyLabel`

### Task 2 — dungeon_scene.gd methods added

- **@onready** declarations for all 8 new nodes
- **_ready()**: connects `deck_button.pressed` → `_on_deck_button_pressed`, `deck_close_btn.pressed` → lambda sets `deck_viewer_layer.visible = false`
- **_update_hud()**: three new lines — credits_label_node text, deck_button text, `_update_relic_row()` call
- **_on_deck_button_pressed()**: toggles deck viewer; calls `_populate_deck_viewer()` on open
- **_populate_deck_viewer()**: clears CardListVBox children, rebuilds from `RunData.deck` via `CardRegistry.get_card()`, sets title count, shows/hides EmptyLabel
- **_update_relic_row()**: clears RelicRow children, iterates `RunData.relics` (max 6), creates ColorRect per relic with `relic.placeholder_color` and tooltip
- **_input()**: closes DeckViewerLayer on `ui_cancel` and calls `get_viewport().set_input_as_handled()`

## Requirements Delivered

- **RELI-03**: Relic display during dungeon navigation — RelicRow shows up to 6 active relics with tooltips
- **UI-04**: Deck viewer accessible from dungeon — DeckButton opens overlay listing all deck cards
- **ECON-01**: Credits display in DungeonScene — CreditsLabel shows RunData.credits as "[N] cr"

## Threat Model Coverage

| Threat ID | Status |
|-----------|--------|
| T-04-08-01 | Mitigated — Backdrop mouse_filter=STOP + _input() calls set_input_as_handled() on ui_cancel |
| T-04-08-02 | Mitigated — `if relic == null: continue` guard in _update_relic_row() |
| T-04-08-03 | Accepted — _populate_deck_viewer() rebuilds on every open (no caching) |

## Deviations from Plan

### Auto-added improvements

**1. [Rule 2 - Critical Functionality] deck_viewer_layer null check in _on_deck_button_pressed**
- The plan's template included `if deck_viewer_layer == null: return` — kept as written; this is the null-guard pattern used throughout the codebase.

**2. [Rule 2 - Critical Functionality] deck_close_btn null check in _ready()**
- Added `if deck_close_btn != null:` guard before connecting pressed signal, matching the null-guard pattern established in dungeon_scene.gd (all HUD nodes guarded before use).

**3. deck_viewer_layer occurrence count**
- Plan acceptance criterion said 5 occurrences; actual is 8. The additional occurrences come from the close button lambda in _ready() (1 extra) and the three-branch if/else in _on_deck_button_pressed() referencing it 3 times. This is correct — more null-safe code, not fewer.

None of the above required user approval — all are Rule 2 (critical null safety) patterns matching the established codebase style.

## Known Stubs

None. All data flows are wired: CreditsLabel reads RunData.credits, RelicRow reads RunData.relics via RelicRegistry.get_relic(), DeckViewer reads RunData.deck via CardRegistry.get_card().

## Self-Check

### Files exist:
- scenes/dungeon/dungeon_scene.tscn — modified (90 lines added)
- scenes/dungeon/dungeon_scene.gd — modified (88 lines added)
- .planning/phases/04-economy-and-relics/04-08-SUMMARY.md — this file

### Commits exist:
- d3c59ad — feat(04-08): add DeckViewerLayer, RelicRow, CreditsLabel, DeckButton to dungeon_scene.tscn
- 0d8e8c9 — feat(04-08): wire credits, relic row, and deck viewer in dungeon_scene.gd

## Self-Check: PASSED
