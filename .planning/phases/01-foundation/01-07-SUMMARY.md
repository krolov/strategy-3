---
phase: 01-foundation
plan: "07"
subsystem: testing
tags: [gut, gdscript, unit-tests, card-data, damage-effect, run-data]

# Dependency graph
requires:
  - phase: 01-02
    provides: GUT addon installed and .gutconfig.json configured
  - phase: 01-04
    provides: CardData.deep_duplicate() and DamageEffect.apply() implementations
  - phase: 01-05
    provides: RunData.populate_from_save() and SaveManager autoloads

provides:
  - GUT tests for CardData.deep_duplicate() (FOUN-02) — instance isolation + effects array independence
  - GUT tests for DamageEffect.apply() (FOUN-03) — correct amount dispatch, null-guard verification
  - All 13 GUT tests passing headlessly with exit code 0

affects:
  - Phase 2 (card playing, combat) — test contracts ensure deep_duplicate and DamageEffect cannot regress silently

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "StubTarget inner class: plain GDScript class (no Node) used as test double for take_damage() — avoids scene tree"
    - "assert_push_error_count(1): GUT 9.x pattern for testing code that intentionally calls push_error()"
    - "Array.assign() for typed array deserialization: required when file.get_var() returns untyped Array"

key-files:
  created:
    - test/unit/test_card_data.gd
    - test/unit/test_damage_effect.gd
  modified:
    - scripts/autoloads/RunData.gd

key-decisions:
  - "Use assert_push_error_count(1) instead of bare pass for the null-guard test — GUT 9.x treats push_error as an unexpected error unless explicitly expected"
  - "Fix RunData.populate_from_save() to use .assign() for typed arrays — direct assignment fails at runtime when deserializing from file.get_var()"

patterns-established:
  - "StubTarget inner class: use plain GDScript inner class (no Node, no Resource) for pure logic test doubles"
  - "assert_push_error_count: use when testing intentional null-guard push_error calls in GUT 9.x"
  - "Array.assign() for typed array deserialization from file.get_var()"

requirements-completed:
  - FOUN-02
  - FOUN-03

# Metrics
duration: 6min
completed: "2026-05-17"
---

# Phase 1 Plan 07: GUT Unit Tests for CardData and DamageEffect Summary

**GUT 9.x test suite with 13 passing tests verifying CardData.deep_duplicate() isolation (FOUN-02) and DamageEffect.apply() dispatch with null-guard (FOUN-03)**

## Performance

- **Duration:** 6 min
- **Started:** 2026-05-17T19:16:30Z
- **Completed:** 2026-05-17T19:22:54Z
- **Tasks:** 2
- **Files modified:** 3

## Accomplishments

- `test_card_data.gd`: 2 tests verifying that `deep_duplicate()` returns a distinct instance and that mutating the copy's effect does not affect the original (the critical structural contract for deck integrity)
- `test_damage_effect.gd`: 3 tests verifying DamageEffect dispatches `take_damage(amount)` correctly using a `StubTarget` inner class (no scene tree), and that null-guarded apply does not crash
- All 13 GUT tests (3 files) pass headlessly with exit code 0

## Task Commits

1. **Task 1: Write GUT test for CardData.deep_duplicate (FOUN-02)** - `e017321` (test)
2. **Task 2: Write GUT test for DamageEffect.apply (FOUN-03) + fix RunData typed array** - `f29fdcd` (test + Rule 1 fix)

## Files Created/Modified

- `test/unit/test_card_data.gd` — 2 GUT tests: instance isolation via `get_instance_id()`, effects array independence via mutation of copy
- `test/unit/test_damage_effect.gd` — 3 GUT tests: correct amount dispatch (7), field-driven amount (12), null-guard with `assert_push_error_count(1)`
- `scripts/autoloads/RunData.gd` — Fixed `populate_from_save()` to use `.assign()` for `deck` and `relics` typed arrays (Rule 1 bug fix)

## Decisions Made

- `assert_push_error_count(1)` replaces bare `pass` for the null-guard test: GUT 9.x records `push_error()` calls as unexpected errors, causing the test to fail unless the error count is explicitly expected.
- `Array.assign()` is required for `Array[String]` typed fields when deserializing from `file.get_var()` — the untyped `Array` returned by get_var cannot be directly assigned to a typed array at runtime.

## Deviations from Plan

### Auto-fixed Issues

**1. [Rule 1 - Bug] Fixed RunData.populate_from_save() typed array assignment crash**
- **Found during:** Task 2 (running GUT suite headlessly after writing test_damage_effect.gd)
- **Issue:** `RunData.deck = data.get("deck", [])` caused a GDScript type error at runtime because `file.get_var()` returns an untyped `Array`, which cannot be directly assigned to `Array[String]`. This caused `test_load_run_with_missing_status_effects_key_returns_safe_default` in test_save_manager.gd to fail — the method crashed before reaching the `status_effects` assignment, leaving a stale value from a previous test.
- **Fix:** Changed `deck = data.get(...)` and `relics = data.get(...)` to `deck.assign(data.get(...))` and `relics.assign(data.get(...))`. `Array.assign()` accepts an untyped array and performs the type conversion.
- **Files modified:** `scripts/autoloads/RunData.gd`
- **Verification:** All 8 test_save_manager tests pass, including the forward-compatibility test.
- **Committed in:** `f29fdcd` (Task 2 commit)

**2. [Rule 1 - Bug] Updated null-guard test to use assert_push_error_count(1)**
- **Found during:** Task 2 (first headless run)
- **Issue:** `test_apply_with_null_target_does_not_crash` used bare `pass` as the assertion. GUT 9.x tracks `push_error()` calls as unexpected errors — the test failed with "Unexpected Errors: [1] push_error DamageEffect.apply: context.target is null" even though the null-guard worked correctly.
- **Fix:** Added `assert_push_error_count(1, ...)` after the `apply()` call. This tells GUT that exactly one push_error is expected, converting the failure into a passing assertion that also verifies the null-guard fires exactly once.
- **Files modified:** `test/unit/test_damage_effect.gd`
- **Verification:** Test passes with "[ExpectedError] apply() with null target must push_error exactly once".
- **Committed in:** `f29fdcd` (Task 2 commit)

---

**Total deviations:** 2 auto-fixed (2 Rule 1 bugs)
**Impact on plan:** Both fixes required for exit code 0. No scope creep — all fixes are in files already in scope for this plan.

## Issues Encountered

- GUT 9.x push_error tracking: the framework records any `push_error()` call as an unexpected error unless `assert_push_error_count()` is used. The plan's test template used bare `pass` which is incompatible with GUT 9.x behavior in the headless runner. Fixed before commit.

## User Setup Required

None - no external service configuration required.

## Next Phase Readiness

- All 13 GUT tests passing headlessly — FOUN-02 and FOUN-03 are machine-verified
- Phase 1 foundation is complete: project scaffolding, autoloads, card resources, save system, TileMapLayer scene, and GUT test suite all verified
- Phase 2 (combat, card playing) can begin with confidence that CardData.deep_duplicate() and DamageEffect.apply() contracts are regression-protected

---
*Phase: 01-foundation*
*Completed: 2026-05-17*
