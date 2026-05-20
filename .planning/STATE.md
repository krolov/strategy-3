---
gsd_state_version: 1.0
milestone: v1.0
milestone_name: milestone
status: Ready to execute
stopped_at: Phase 8 UI-SPEC approved
last_updated: "2026-05-20T08:58:55.123Z"
last_activity: 2026-05-20 -- Phase 8 planning complete
progress:
  total_phases: 9
  completed_phases: 8
  total_plans: 52
  completed_plans: 45
  percent: 87
---

# Project State

## Project Reference

See: .planning/PROJECT.md (updated 2026-05-17)

**Core value:** Затягивающий цикл «исследование лабиринта → сбор карт → победа боссов» с permadeath и meta-progression, который мотивирует начать новый забег сразу после смерти.
**Current focus:** Phase 7 — UI Shell

## Current Position

Phase: 7 (UI Shell) — EXECUTING
Plan: 2 of 4
Phase: 06 — NEXT
Last activity: 2026-05-20 -- Phase 8 planning complete

Progress: [██████████] 100%

Next: Phase 6

## Deferred Items (carry forward to v1.0 sign-off)

- **Plan 05-04 — Rest loop 9-step UAT** (scene transition + row visuals + pick/skip mutation + cleared-room guard + upgraded-card damage)
- **Plan 05-05 Smoke A** — Shop Remove blocked when credits < 50 (no automated test)
- **Plan 05-05 Smoke B** — Deck viewer reflects shop removal immediately

## Performance Metrics

**Velocity:**

- Total plans completed: 18
- Average duration: —
- Total execution time: —

**By Phase:**

| Phase | Plans | Total | Avg/Plan |
|-------|-------|-------|----------|
| — | — | — | — |
| 01 | 7 | - | - |
| 02 | 6 | - | - |
| 6 | 5 | - | - |

**Recent Trend:**

- Last 5 plans: —
- Trend: —

*Updated after each plan completion*
| Phase 03.1 P01 | 3m | 2 tasks | 2 files |
| Phase 03.1 P02 | 90s | 2 tasks | 2 files |
| Phase 06 P03 | 11 | 3 tasks | 4 files |
| Phase 06 P04 | 12min | 4 tasks | 5 files |
| Phase 06 P05 | 155 | 3 tasks | 5 files |
| Phase 07 P04 | 3m | 2 tasks | 0 files |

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
- [Phase ?]: Phase 6: Save BEFORE change_scene_to_file in transition_to so state survives scene-swap failures (D-R-01)
- [Phase ?]: Phase 6: COMBAT mid-state cannot resume; _resolve_continue_routing rewrites to DUNGEON (D-R-05)
- [Phase ?]: 06-04: _finalize_run snapshots pending_run_outcome BEFORE RunData.reset_for_new_run (R-01 order-of-ops)
- [Phase ?]: 06-04: buff_starting_card_draw consumed via _first_player_turn_pending flag pattern (first turn only)
- [Phase ?]: 06-04: RunSummaryScene uses consume-once pattern mirroring pending_loot_card_id
- [Phase ?]: D-U-04 picker rewire — reward/shop/treasure all read get_unlocked_pool() (filters unlockable_* until MetaData.unlocked_* lists them)
- [Phase ?]: D-B-03 buff_starting_relic — DungeonScene._ready grants one relic on floor 1 entry when permanent_buffs.buff_starting_relic=true and RunData.relics is empty; RNG seeded from dungeon_seed + 7777
- [Phase ?]: Phase 7 gate: 250/250 GUT tests pass, human checkpoint auto-approved, UI-01 and UI-05 verified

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

Last session: 2026-05-20T08:21:21.829Z
Stopped at: Phase 8 UI-SPEC approved
Resume file: .planning/phases/08-content-and-polish/08-UI-SPEC.md
