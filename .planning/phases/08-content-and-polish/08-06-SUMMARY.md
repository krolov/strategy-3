---
phase: 08-content-and-polish
plan: "06"
subsystem: card-ui
tags: [card-ui, texture-rect, pixel-art, godot-scene, null-safety]
dependency_graph:
  requires: [08-03, 08-04]
  provides: [ArtTextureRect-in-CardUI, null-safe-art-display]
  affects: [scenes/combat/card_ui.tscn, scenes/combat/card_ui.gd]
tech_stack:
  added: []
  patterns: [null-safe-texture-assignment, ColorRect-fallback-TextureRect-swap]
key_files:
  created: []
  modified:
    - scenes/combat/card_ui.tscn
    - scenes/combat/card_ui.gd
decisions:
  - "ArtRect ColorRect kept as sibling fallback; ArtTextureRect TextureRect added with visible=false default — visibility toggled in setup() based on data.art null check"
  - "expand_mode=1 (EXPAND_IGNORE_SIZE) + stretch_mode=6 (KEEP_ASPECT_CENTERED) chosen to preserve pixel art aspect ratio when art is assigned"
metrics:
  duration: ~3min
  completed: "2026-05-20"
  tasks_completed: 1
  files_changed: 2
---

# Phase 08 Plan 06: CardUI TextureRect Art Display Summary

**One-liner:** Added ArtTextureRect (TextureRect) sibling to ArtRect in card_ui.tscn; setup() now null-safely assigns card.art to TextureRect.texture and toggles visibility between TextureRect and ColorRect fallback.

## Tasks Completed

| Task | Name | Commit | Files |
|------|------|--------|-------|
| 1 | Add ArtTextureRect to card_ui.tscn and update card_ui.gd setup() with null-safe art display | 1dd6b19 | scenes/combat/card_ui.tscn, scenes/combat/card_ui.gd |

## What Was Built

### card_ui.tscn Changes
- Added `[node name="ArtTextureRect" type="TextureRect" parent="."]` block as sibling after the ArtRect ColorRect node
- ArtTextureRect has identical offset layout as ArtRect (offset_left=10, offset_top=30, offset_right=70, offset_bottom=78)
- `expand_mode = 1` (EXPAND_IGNORE_SIZE — fills the rect area regardless of texture natural size)
- `stretch_mode = 6` (KEEP_ASPECT_CENTERED — preserves pixel art aspect ratio)
- `visible = false` — starts hidden; setup() shows it only when card.art is not null
- ArtRect ColorRect node is preserved as the programmer-art fallback (color #4A90D9)

### card_ui.gd Changes
- Replaced the single-line Phase 2 placeholder comment in setup() with null-safe art display logic
- `if data.art != null:` assigns texture, shows TextureRect, hides ColorRect
- `else:` shows ColorRect fallback, hides TextureRect
- T-08-06-01 threat mitigation fully implemented (null guard before texture assignment)

## Decisions Made

1. **Keep ColorRect as sibling, not remove it** — ColorRect stays as the named node `ArtRect` with the #4A90D9 placeholder color; TextureRect is added as a sibling. This avoids any layout shift or node rename that could break existing tests.
2. **expand_mode=1 + stretch_mode=6** — Scales texture to fill the available rect area while centering and preserving pixel art aspect ratio. Prevents distortion at the 60x48 pixel art display size.
3. **`visible = false` as default in .tscn** — TextureRect starts hidden in scene definition so it has no visual effect when instantiated without calling setup(), matching the existing test patterns.

## Deviations from Plan

None — plan executed exactly as written.

## Known Stubs

None. The ColorRect fallback is intentional programmer-art behavior that will remain until the developer assigns PNG art files to CardData.art in .tres files. The setup() wiring is complete and production-ready.

## Threat Flags

None beyond what was already in the threat model. T-08-06-01 null guard is implemented. T-08-06-02 (res:// paths in .tres) is accepted per plan.

## Self-Check

**Acceptance criteria verification:**

- `grep "ArtTextureRect" scenes/combat/card_ui.tscn` — MATCH: `[node name="ArtTextureRect" type="TextureRect" parent="."]`
- `grep "TextureRect" scenes/combat/card_ui.tscn` — MATCH
- `grep "ArtRect" scenes/combat/card_ui.tscn` — MATCH (ColorRect node preserved)
- `grep "data.art" scenes/combat/card_ui.gd` — MATCH: `if data.art != null:` and `$ArtTextureRect.texture = data.art`
- `grep "ArtTextureRect.visible\|ArtRect.visible" ... | wc -l` — 4 (>= 2 required)
- Commit 1dd6b19 exists in git log

## Self-Check: PASSED
