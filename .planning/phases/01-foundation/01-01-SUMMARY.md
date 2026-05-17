---
phase: 01-foundation
plan: "01"
subsystem: infra
tags: [godot, gdscript, gut, project-config, gitignore]

# Dependency graph
requires: []
provides:
  - project.godot with 6 autoloads registered in correct boot order (Events first)
  - GUT 9.6.0 addon installed in addons/gut/ and declared in [editor_plugins]
  - Standard Godot 4 .gitignore excluding .godot/, *.import, *.uid, export artifacts
  - .gutconfig.json pointing to res://test/unit/ for headless CI test runs
  - Full project directory tree: scripts/autoloads/, scripts/resources/effects/, scenes/, data/cards/, test/unit/, addons/
affects:
  - 01-02 (autoload scripts must exist in scripts/autoloads/)
  - 01-03 (CardData/CardEffect resources go in scripts/resources/)
  - 01-04 (SaveManager uses paths declared here)
  - 01-05 (TileMapLayer test goes in scenes/)
  - 01-06 (GUT tests go in test/unit/)
  - all subsequent phases (consume this project skeleton)

# Tech tracking
tech-stack:
  added:
    - "Godot 4.6.2 (engine binary, already installed)"
    - "GUT 9.6.0 (Godot Unit Testing addon)"
  patterns:
    - "project.godot INI hand-crafted for reproducibility (no editor-GUI step required)"
    - "Events autoload registered first — boot order constraint"
    - ".gitignore excludes .godot/, *.uid (Godot-generated), export artifacts"
    - ".gutconfig.json enables headless CI test runs via gut_cmdln.gd"

key-files:
  created:
    - project.godot
    - .gitignore
    - .gutconfig.json
    - addons/gut/ (GUT 9.6.0 addon, 148 files)
    - scripts/autoloads/ (directory)
    - scripts/resources/effects/ (directory)
    - scenes/ (directory)
    - data/cards/ (directory)
    - test/unit/ (directory)
  modified: []

key-decisions:
  - "Events is the first entry in [autoload] — required because other autoloads may call Events signals in _ready(); loading order is the crash prevention"
  - "GUT plugin declared directly in project.godot [editor_plugins] section — eliminates need for editor GUI step during project bootstrap"
  - "config/features targets 4.4 per D-09 — compatibility minimum declaration, not version enforcement; Godot 4.6.2 binary opens 4.4-targeted projects without error"
  - "GUT 9.6.0 included in commit — matches installed Godot 4.6.2 binary per GUT version matrix"
  - ".uid files excluded via .gitignore — Godot generates these at import; excluding reduces repo noise"

patterns-established:
  - "Pattern: project.godot hand-crafted with config_version=5 INI format — all phases read autoload names from this file"
  - "Pattern: .gitkeep files in empty directories — git does not track empty directories; .gitkeep makes structure explicit"

requirements-completed:
  - FOUN-01

# Metrics
duration: 3min
completed: 2026-05-17
---

# Phase 01 Plan 01: Project Skeleton Summary

**Godot 4 project skeleton with 6 autoloads registered in boot order, GUT 9.6.0 addon installed, and full res:// directory tree committed**

## Performance

- **Duration:** ~3 min
- **Started:** 2026-05-17T18:12:00Z
- **Completed:** 2026-05-17T18:13:43Z
- **Tasks:** 1
- **Files modified:** 148 (including GUT addon)

## Accomplishments

- Created project.godot with Events first in [autoload] — the critical boot-order constraint ensuring no null-reference crashes on startup
- Declared GUT 9.6.0 in [editor_plugins] via hand-crafted INI, eliminating any editor GUI setup step
- Created .gitignore covering all Godot 4 generated artifacts (.godot/, *.import, *.uid, export/)
- Created .gutconfig.json configured for headless test runs against res://test/unit/
- Established full project directory tree: scripts/autoloads/, scripts/resources/effects/, scenes/, data/cards/, test/unit/, addons/
- GUT 9.6.0 addon (pre-installed in worktree) committed alongside config — immediately usable

## Task Commits

1. **Task 1: Create project.godot and supporting config files** - `5619a1e` (feat)

**Plan metadata:** committed as part of SUMMARY.md final commit

## Files Created/Modified

- `/project.godot` - Godot 4 INI project config with 6 autoloads + GUT plugin + 4.4 feature target
- `/.gitignore` - Standard Godot 4 VCS exclusions
- `/.gutconfig.json` - GUT CLI config pointing to res://test/unit/
- `/addons/gut/` - GUT 9.6.0 addon (148 files; plugin.cfg declares version 9.6.0)
- `/scripts/autoloads/.gitkeep` - Marks autoload directory in git
- `/scripts/resources/effects/.gitkeep` - Marks effects subdirectory in git
- `/scenes/.gitkeep` - Marks scenes directory in git
- `/data/cards/.gitkeep` - Marks card data directory in git
- `/test/unit/.gitkeep` - Marks test directory in git
- `/addons/.gitkeep` - Marks addons directory in git

## Decisions Made

- Included GUT addon files in commit rather than deferring to CI install — the addon was pre-installed in the worktree; committing it makes the project immediately runnable without any setup step
- Used .gitkeep files in empty directories — ensures the directory structure is committed and visible to other developers/agents cloning the repo

## Deviations from Plan

None - plan executed exactly as written. GUT 9.6.0 was already present in the worktree; this accelerated the task rather than requiring a separate install step.

## Issues Encountered

None. The verification check for "Events is first autoload" initially showed a false negative because `grep -A 1 '[autoload]'` captured the blank line between the section header and the first entry (standard Godot INI format has a blank line after section headers). Manual inspection confirmed Events is correctly the first entry.

## User Setup Required

None - no external service configuration required. The Godot project opens directly after cloning.

## Next Phase Readiness

- Project skeleton complete; all 6 autoload .gd files can now be created in scripts/autoloads/
- GUT addon installed and declared; test scripts can be added to test/unit/ immediately
- Directory tree established; all subsequent plans have their target directories
- Plan 01-02 (autoload scripts) and 01-03 (Resource schemas) can proceed in parallel

---

## Self-Check: PASSED

- `project.godot` exists: FOUND
- `.gitignore` exists: FOUND
- `.gutconfig.json` exists: FOUND
- `addons/gut/plugin.cfg` exists: FOUND (version 9.6.0)
- Commit `5619a1e` exists: FOUND
- All 6 autoloads in project.godot: FOUND (Events, GameState, RunData, MetaData, SaveManager, CardRegistry)
- Events is first autoload: CONFIRMED
- All required directories exist: CONFIRMED

---
*Phase: 01-foundation*
*Completed: 2026-05-17*
