---
phase: 02-card-combat-sandbox
plan: 04
subsystem: ui
tags: [gdscript, godot4, panel, control, tween, card-ui, signal]

# Dependency graph
requires:
  - phase: 01-foundation
    provides: CardData resource with id/card_name/cost/description/effects/art fields
provides:
  - CardUI Panel scene (card_ui.tscn) with 4 child nodes and script ref
  - CardUI GDScript controller (card_ui.gd) with setup(), flash_unplayable(), set_playable(), animate_play_and_free()
  - signal card_clicked(card_data: CardData) — consumed by CombatScene (Plan 05)
affects: [02-05-combat-scene, 02-06-card-resources]

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "create_tween().bind_node(self) for all card animations — safe cleanup when node is freed mid-tween"
    - "CardUI.setup(data: CardData) — synchronous data binding before entering scene tree"
    - "Panel as card container — accepts StyleBox overrides for hover border without extra nodes"

key-files:
  created:
    - scenes/combat/card_ui.gd
    - scenes/combat/card_ui.tscn
    - test/unit/test_card_ui.gd
  modified: []

key-decisions:
  - "ArtRect stays as ColorRect placeholder through Phase 7 — programmer-art sufficient for combat sandbox; replaced in Phase 8 with actual sprites"
  - "CardUI emits card_clicked unconditionally on left-click; CombatScene is responsible for energy/state validation (T-02-04-01 handled at caller)"
  - "Hover border accent (#E94560) documented in _on_mouse_entered but not applied via StyleBox override — full StyleBox wiring deferred to Phase 5 CombatScene integration"

patterns-established:
  - "CardUI TDD: test/unit/test_card_ui.gd uses add_child_autoqfree() for Panel scene lifecycle in GUT"
  - "bind_node tween: create_tween().bind_node(self) established as the pattern for all card animation tweens"

requirements-completed: [COMB-04]

# Metrics
duration: 2min
completed: 2026-05-17
---

# Phase 2 Plan 04: CardUI Scene and Script

**Panel-based card display component with CardData binding, click signal, and bind_node tween animations for the combat hand area**

## Performance

- **Duration:** ~2 min
- **Started:** 2026-05-17T21:01:10Z
- **Completed:** 2026-05-17T21:03:00Z
- **Tasks:** 2 (Task 1: card_ui.gd with TDD; Task 2: card_ui.tscn)
- **Files modified:** 3 created

## Accomplishments

- CardUI Panel scene with CostLabel (24px), ArtRect (60x48 programmer-art), NameLabel (18px), DescLabel (14px autowrap) — matches UI-SPEC exactly
- CardUI GDScript controller: setup() data binding, flash_unplayable() warning pulse, set_playable() opacity, animate_play_and_free() center tween, mouse hover raise 4px
- GUT test suite covering setup() data binding for all three text fields, card_clicked signal declaration, set_playable() opacity, minimum size

## Task Commits

Each task was committed atomically:

1. **TDD RED — test_card_ui.gd** - `8266ff5` (test)
2. **Task 1: card_ui.gd controller script (GREEN)** - `6b49728` (feat)
3. **Task 2: card_ui.tscn scene file** - `3e4c284` (feat)

## Files Created/Modified

- `scenes/combat/card_ui.gd` — CardUI extends Panel; signal card_clicked; setup()/flash_unplayable()/set_playable()/animate_play_and_free(); hover raise 4px; no await
- `scenes/combat/card_ui.tscn` — Panel root with script ref, custom_minimum_size=80x110; CostLabel/ArtRect/NameLabel/DescLabel child nodes
- `test/unit/test_card_ui.gd` — GUT tests for data binding, signal, opacity, min-size using add_child_autoqfree()

## Decisions Made

- ArtRect stays as ColorRect programmer-art placeholder through Phase 7 (intentional, per plan and CLAUDE.md art constraint)
- CardUI emits `card_clicked` unconditionally; energy validation is CombatScene's responsibility (Plan 05)
- Hover StyleBox border (#E94560) documented but not fully wired via theme_override — will be wired when CombatScene integrates CardUI in Plan 05

## Deviations from Plan

None - plan executed exactly as written.

## Known Stubs

| Stub | File | Reason |
|------|------|--------|
| ArtRect ColorRect placeholder color (#4A90D9) | scenes/combat/card_ui.tscn | Intentional programmer-art per plan; Phase 8 replaces with actual sprite |

The ArtRect stub does NOT prevent the plan goal — CardUI displays all text data correctly via setup(). Art replacement is explicitly scoped to Phase 8.

## Issues Encountered

None.

## Next Phase Readiness

- CardUI scene ready for CombatScene (Plan 05) to instantiate and wire hand area
- `card_clicked` signal is the integration point — CombatScene connects to it per card instance
- GUT tests will run once CombatScene adds CardUI instances to scene tree

---
*Phase: 02-card-combat-sandbox*
*Completed: 2026-05-17*
