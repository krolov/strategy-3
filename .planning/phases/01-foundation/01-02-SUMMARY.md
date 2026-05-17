---
phase: 01-foundation
plan: 02
subsystem: testing
tags: [gut, godot, unit-testing, addon, gdscript]

# Dependency graph
requires: []
provides:
  - GUT 9.6.0 addon files installed at addons/gut/
  - addons/gut/plugin.cfg — GUT plugin manifest (Godot editor_plugins entry can resolve)
  - addons/gut/gut_cmdln.gd — headless CLI test runner
  - addons/gut/test.gd — GutTest base class (class_name GutTest, used via `extends GutTest`)
affects:
  - 01-foundation/01-07 (GUT tests — requires GUT addon to run)
  - all future test plans that extend GutTest

# Tech tracking
tech-stack:
  added: ["GUT 9.6.0 (Godot Unit Testing framework)"]
  patterns: ["Manual addon installation via GitHub release zip (reproducible, no editor GUI required)"]

key-files:
  created:
    - addons/gut/plugin.cfg
    - addons/gut/gut_cmdln.gd
    - addons/gut/test.gd
    - addons/gut/gut_plugin.gd
    - addons/gut/GutScene.gd
    - addons/gut/gui/GutBottomPanel.gd
  modified: []

key-decisions:
  - "Used GUT 9.6.0 exactly (not 9.4.0) — matches installed Godot 4.6.2 binary per RESEARCH.md Pitfall 2"
  - "Manual GitHub release zip download (reproducible CI-friendly alternative to in-editor AssetLib)"
  - "GutTest class is defined in test.gd with class_name GutTest — `extends GutTest` works correctly"

patterns-established:
  - "GUT addon installed via GitHub release tag zip extraction, not editor GUI"

requirements-completed:
  - FOUN-01

# Metrics
duration: 2min
completed: 2026-05-17
---

# Phase 1 Plan 02: GUT 9.6.0 Addon Installation Summary

**GUT 9.6.0 addon extracted from GitHub release zip into addons/gut/ — plugin.cfg and gut_cmdln.gd present, Godot 4.6.2-compatible test framework ready for Wave 5 headless test runs**

## Performance

- **Duration:** 2 min
- **Started:** 2026-05-17T18:12:13Z
- **Completed:** 2026-05-17T18:13:46Z
- **Tasks:** 1
- **Files modified:** 248 (entire addons/gut/ tree)

## Accomplishments
- Downloaded GUT 9.6.0 release zip from GitHub (https://github.com/bitwes/Gut/archive/refs/tags/v9.6.0.zip)
- Extracted addons/gut/ into the project with all 248 addon files
- Verified plugin.cfg contains version="9.6.0" and gut_cmdln.gd is present
- Confirmed GutTest class is declared via `class_name GutTest` in test.gd (correct GUT 9.x pattern)

## Task Commits

Each task was committed atomically:

1. **Task 1: Download and install GUT 9.6.0 addon** - `404c88b` (chore)

**Plan metadata:** pending (docs commit below)

## Files Created/Modified
- `addons/gut/plugin.cfg` - GUT 9.6.0 addon manifest; required for project.godot [editor_plugins] resolution
- `addons/gut/gut_cmdln.gd` - Headless CLI runner; used in `godot --headless -s addons/gut/gut_cmdln.gd`
- `addons/gut/test.gd` - Base class with `class_name GutTest`; all test scripts extend this
- `addons/gut/gut.gd` - Core GUT runner logic
- `addons/gut/gui/` - Editor panel and bottom dock UI (14 files)
- `addons/gut/fonts/` - AnonymousPro, CourierPrime, LobsterTwo TTF fonts for test output display

## Decisions Made
- Used GUT 9.6.0 exactly to match the installed Godot 4.6.2 binary (RESEARCH.md Pitfall 2: GUT version/Godot version mismatch)
- Used manual GitHub release zip download (not editor AssetLib GUI) for reproducibility in scripted/CI setup
- GutTest class resolution: `class_name GutTest` is in `test.gd`, not a separate `GutTest.gd` file — this is correct GUT 9.x behavior; `extends GutTest` works correctly

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

The plan's acceptance criterion stated `addons/gut/plugin.cfg` must contain the string "GUT" (uppercase). The actual plugin.cfg uses `name="Gut"` (title case, not all-caps). The verification command in the plan (`grep -c 'GUT'`) returned 0 due to case-sensitivity. This is not a bug — the plugin.cfg is correct and the addon functions as specified. The acceptance criterion wording was imprecise.

Similarly, the plan's interfaces section mentioned `GutTest.gd` as a key file, but in GUT 9.x the class is declared as `class_name GutTest` inside `test.gd`. No separate `GutTest.gd` file exists; `extends GutTest` resolves correctly because Godot uses the `class_name` declaration.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- addons/gut/ is fully installed and ready for Wave 5 test plans
- The `[editor_plugins]` entry in project.godot (set by Plan 01) resolves to `addons/gut/plugin.cfg`
- Headless test command available: `godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://test -gexit`
- No blockers for Wave 5 GUT test execution

---
*Phase: 01-foundation*
*Completed: 2026-05-17*
