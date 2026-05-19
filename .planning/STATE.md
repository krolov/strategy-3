---
gsd_state_version: 1.0
milestone: v1.0
milestone_name: milestone
status: executing
stopped_at: Phase 5 context gathered
last_updated: "2026-05-19T18:19:49.023Z"
last_activity: 2026-05-19 -- Phase 04 complete; all 9 plans executed; 139/139 GUT tests passing
progress:
  total_phases: 9
  completed_phases: 5
  total_plans: 31
  completed_plans: 31
  percent: 100
---

# Project State

## Project Reference

See: .planning/PROJECT.md (updated 2026-05-17)

**Core value:** Затягивающий цикл «исследование лабиринта → сбор карт → победа боссов» с permadeath и meta-progression, который мотивирует начать новый забег сразу после смерти.
**Current focus:** Phase 05 — card-upgrades-and-balance

## Current Position

Phase: 04 (economy-and-relics) — COMPLETE
Phase: 05 (card-upgrades-and-balance) — NEXT
Last activity: 2026-05-19 -- Phase 04 complete; all 9 plans executed; 139/139 GUT tests passing

Progress: [██████████] 100%

Next: Phase 4 (Economy and Relics)

## Performance Metrics

**Velocity:**

- Total plans completed: 13
- Average duration: —
- Total execution time: —

**By Phase:**

| Phase | Plans | Total | Avg/Plan |
|-------|-------|-------|----------|
| — | — | — | — |
| 01 | 7 | - | - |
| 02 | 6 | - | - |

**Recent Trend:**

- Last 5 plans: —
- Trend: —

*Updated after each plan completion*
| Phase 03.1 P01 | 3m | 2 tasks | 2 files |
| Phase 03.1 P02 | 90s | 2 tasks | 2 files |

## Accumulated Context

### Decisions

Decisions are logged in PROJECT.md Key Decisions table.
Recent decisions affecting current work:

- Phase 1: `deep_duplicate()` must be written before any card enters a deck — shared Resource mutation is the #1 structural pitfall
- Phase 1: Five focused autoloads only (Events, GameState, RunData, MetaData, SaveManager); no logic in autoloads
- Phase 1: TileMapLayer (not deprecated TileMap) — enforce from day one
- Phase 2: Fun gate — do not start Phase 3 until 3 non-developer players want to keep playing after first run
- Phase 2: CardEffect as subclassed Resources with `apply(context)` — not enum+match
- Phase 6: Save two separate files (run.tres + meta.tres); use FileAccess.store_var(), never JSON
- Phase 03.1: Node2D.new() preserves world-space position through add_child (Control.new() resets it)
- Phase 03.1: Programmer art through Phase 7; single Label node simpler than Label+ColorRect pair
- Phase 03.1: match event.keycode with KEY_* constants is more reliable than InputMap action strings (Godot 4 keycodes are 4194xxx, not 1677xxx Godot 3 range)
- Phase 03.1: floor_layer.get_cell_atlas_coords() for wall collision is deterministic; RayCast2D has async physics init timing issues

### Pending Todos

None yet.

### Roadmap Evolution

- Phase 03.1 inserted after Phase 03 (URGENT) — fix dungeon grid layout, enemy intent visibility during player turn, and movement

### Blockers/Concerns

- [Open question] Dungeon navigation UX: tile-based free movement vs. Dream Quest-style room-node click-to-travel — decide before Phase 3 begins; affects TileMapLayer complexity and fog-of-war scope
- [Open question] Card upgrade storage: separate .tres per upgraded variant vs. is_upgraded bool — decide before Phase 5 content authoring
- [Art constraint] Pixel art is the binding constraint on Phase 8 velocity; use programmer art (colored rectangles) through Phase 7

## Deferred Items

| Category | Item | Status | Deferred At |
|----------|------|--------|-------------|
| *(none)* | | | |

## Session Continuity

Last session: 2026-05-19T18:19:49.005Z
Stopped at: Phase 5 context gathered
Resume file: .planning/phases/05-card-upgrades-and-balance/05-CONTEXT.md
