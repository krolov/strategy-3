---
phase: 08-content-and-polish
plan: 01
subsystem: testing
tags: [gut, gdscript, tdd, card-resources, heal-effect, draw-effect]

# Dependency graph
requires:
  - phase: 05-content
    provides: unlockable_card_01..08 stub .tres files (structural only)
  - phase: 05-content
    provides: CardRegistry.UNLOCKABLE_CARD_IDS array pattern
  - phase: 02-card-foundation
    provides: existing effect classes (DamageEffect, BlockEffect, StrengthEffect, WeaknessEffect, VulnerabilityEffect)
provides:
  - 4 GUT test files establishing Wave 0 RED gate for Phase 8 CARD-01 requirement
  - test_card_resources_phase8.gd: 60 tests for all 12 new card IDs (correctness gate)
  - test_unlockable_card_authored.gd: 3 tests verifying stub authoring (authoring gate)
  - test_heal_effect.gd: 3 tests defining HealEffect contract (new effect gate)
  - test_draw_effect.gd: 3 tests defining DrawEffect callable contract (new effect gate)
affects: [08-02, 08-03, 08-04]

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "Wave 0 RED gate: all new tests fail RED before implementation exists"
    - "load() pattern for test files referencing non-existent classes (avoids parse-time type errors)"
    - "5-test per card pattern: id, card_name, cost, effects, _plus registration"

key-files:
  created:
    - test/unit/test_card_resources_phase8.gd
    - test/unit/test_unlockable_card_authored.gd
    - test/unit/test_heal_effect.gd
    - test/unit/test_draw_effect.gd
  modified: []

key-decisions:
  - "Used load() pattern in test_heal_effect.gd and test_draw_effect.gd to avoid GDScript parse-time errors on undefined class names (HealEffect/DrawEffect don't exist yet in Wave 0)"
  - "test_card_resources_phase8.gd references unlockable stub .tres files directly — stubs exist from Phase 6 but have placeholder content, causing tests to fail RED on cost/effect/name checks"

patterns-established:
  - "load()-based RED testing: when target class doesn't exist yet, use load('res://...gd').new() inside each test function instead of static typing to prevent parse errors while still achieving RED state"

requirements-completed:
  - CARD-01

# Metrics
duration: 6min
completed: 2026-05-20
---

# Phase 8 Plan 01: TDD Wave 0 — Card Test Scaffolds Summary

**4 GUT test files (69 tests) establish RED acceptance gates for 12 new card IDs, HealEffect, and DrawEffect before any implementation exists**

## Performance

- **Duration:** ~6 min
- **Started:** 2026-05-20T08:46:44Z
- **Completed:** 2026-05-20T08:52:30Z
- **Tasks:** 2
- **Files modified:** 4 (all new)

## Accomplishments

- Created test_card_resources_phase8.gd with 60 tests covering all 12 new card IDs (5 tests each: id, card_name, cost, effects type/amount, _plus registry)
- Created test_unlockable_card_authored.gd with 3 tests verifying unlockable stub authoring (real name, real description, at least one effect)
- Created test_heal_effect.gd with 3 tests defining HealEffect contract (adds HP, clamps at max_hp, null-guard)
- Created test_draw_effect.gd with 3 tests defining DrawEffect callable contract (calls draw_fn with amount, null-guard for missing draw_fn)
- GUT full suite: 263 existing tests still GREEN, 56 new tests failing RED (Wave 0 gate intact)

## Task Commits

1. **Task 1: test_card_resources_phase8.gd + test_unlockable_card_authored.gd** - `83e6e8f` (test)
2. **Task 2: test_heal_effect.gd + test_draw_effect.gd** - `a2201c9` (test)

## Files Created/Modified

- `test/unit/test_card_resources_phase8.gd` - 60 RED tests for all 12 new cards; fails until Wave 1 populates stubs and creates new .tres files
- `test/unit/test_unlockable_card_authored.gd` - 3 RED tests verifying stub authoring; fails because stubs have placeholder card_name "???" and stub descriptions
- `test/unit/test_heal_effect.gd` - 3 RED tests for HealEffect; fails because heal_effect.gd doesn't exist yet
- `test/unit/test_draw_effect.gd` - 3 RED tests for DrawEffect; fails because draw_effect.gd doesn't exist yet

## Decisions Made

**1. Used load() pattern in test_heal_effect.gd and test_draw_effect.gd**

The plan specified `HealEffect.new()` and `DrawEffect.new()` directly in test bodies. However, GDScript resolves class names at parse time — using `HealEffect.new()` when `heal_effect.gd` doesn't exist causes GUT to emit "Parse Error: Identifier 'HealEffect' not declared" and ignore the file entirely (rather than failing RED with FAILED tests). Using `load("res://...gd").new()` defers class resolution to runtime, allowing GUT to parse the file cleanly and emit FAILED tests when the script doesn't exist.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Rewrote HealEffect/DrawEffect tests to use load() instead of direct class references**

- **Found during:** Task 2 (test_heal_effect.gd and test_draw_effect.gd creation)
- **Issue:** Plan template used `HealEffect.new()` / `DrawEffect.new()` directly. GDScript parse-time type resolution fails for undefined class names, causing GUT to emit "Parse Error" and skip the file entirely — opposite of the required RED state (FAILED, not ignored)
- **Fix:** Replaced direct class instantiation with `var script = load("res://scripts/resources/effects/heal_effect.gd")` + `var effect = script.new()` inside each test function, with a null-guard on the load result
- **Files modified:** test/unit/test_heal_effect.gd, test/unit/test_draw_effect.gd
- **Verification:** GUT output shows "0/3 passed" (FAILED) for both files with no "Parse Error" lines
- **Committed in:** a2201c9 (Task 2 commit)

---

**Total deviations:** 1 auto-fixed (Rule 1 — bug in plan template that would prevent RED gate from working)
**Impact on plan:** Fix was necessary to achieve correct RED state. No scope creep. The load() pattern is documented as an established pattern for future similar cases.

## Issues Encountered

- Godot worktree required `godot --headless --import` before GUT could run (`.godot/` cache not present in fresh worktree). Import completed successfully.

## Known Stubs

None — this plan creates only test files, not implementation. The stubs being tested (unlockable_card_01..08) were created in Phase 6 and are intentionally placeholder-content; they are what the RED tests are detecting.

## Threat Flags

None — test files only; no new network endpoints, auth paths, file access patterns, or schema changes introduced.

## TDD Gate Compliance

- RED commits: `83e6e8f` (Task 1), `a2201c9` (Task 2) — Wave 0 gate established
- GREEN commits: Not yet — Wave 1 (plans 08-02..08-04) will provide GREEN commits
- This plan is Wave 0 only; GREEN is expected in subsequent plans

## Self-Check: PASSED

Files created:
- test/unit/test_card_resources_phase8.gd — FOUND
- test/unit/test_unlockable_card_authored.gd — FOUND
- test/unit/test_heal_effect.gd — FOUND
- test/unit/test_draw_effect.gd — FOUND

Commits:
- 83e6e8f — FOUND
- a2201c9 — FOUND

GUT suite: 263 existing GREEN, 56 new RED, 0 parse errors — CONFIRMED

## Next Phase Readiness

- Wave 0 gate is active: 56 tests will go GREEN when Wave 1 (08-02 through 08-04) populates cards, creates HealEffect, and creates DrawEffect
- test_card_resources_phase8.gd has tests for both the _plus registry variants — these will go GREEN after CardRegistry.UNLOCKABLE_CARD_IDS is extended (08-05) and upgrade overlays are authored

---
*Phase: 08-content-and-polish*
*Completed: 2026-05-20*
