---
phase: 01-foundation
plan: "04"
subsystem: card-system
tags: [godot, gdscript, resource, card-data, card-effect, gut-testing]

# Dependency graph
requires:
  - phase: 01-foundation
    provides: "scripts/resources/effects/ directory created in Plan 01"

provides:
  - "CardData Resource with 6 @export fields and deep_duplicate() using duplicate(true)"
  - "CardEffect abstract base with virtual apply(context: Dictionary) and push_error guard"
  - "DamageEffect concrete effect with null-guarded take_damage call"
  - "GUT test stubs for CardData and DamageEffect (Wave 5 expansion targets)"

affects:
  - 01-05
  - 01-07
  - phase-02-battle
  - phase-08-content

# Tech tracking
tech-stack:
  added: []
  patterns:
    - "Resource subclass pattern: data defined in .gd with class_name, instantiated from .tres files"
    - "Abstract effect pattern: CardEffect base with push_error guard, subclasses override apply()"
    - "Deep duplicate pattern: deep_duplicate() wraps duplicate(true) to prevent shared Resource mutation"
    - "Null guard pattern: context.get(key) == null check before calling methods on context values"

key-files:
  created:
    - scripts/resources/card_data.gd
    - scripts/resources/card_effect.gd
    - scripts/resources/effects/damage_effect.gd
    - test/unit/test_card_data.gd
    - test/unit/test_damage_effect.gd
  modified: []

key-decisions:
  - "deep_duplicate() must call duplicate(true) — shallow duplicate() shares effects Array and causes cross-run mutation (Pitfall 1)"
  - "context parameter in CardEffect.apply() is Dictionary, not a typed class — keeps effects decoupled from combat scene specifics (D-06)"
  - "DamageEffect.apply() in Phase 1 is flat damage only — strength/weakness modifiers deferred to Phase 2 (D-07)"
  - "CardEffect.apply() base implementation calls push_error (not assert/crash) — non-fatal, detectable in development (T-04-03 mitigation)"

patterns-established:
  - "Resource-for-data: CardData and CardEffect are Resources, not Nodes — no scene overhead for data"
  - "Composable effects: each effect type is a separate Resource subclass, add new effects = add new files"
  - "Null guard before external call: always check context.get('target') == null before calling target methods"

requirements-completed: [FOUN-02, FOUN-03]

# Metrics
duration: 8min
completed: 2026-05-17
---

# Phase 01 Plan 04: Card Resources Summary

**CardData, CardEffect (abstract), and DamageEffect (concrete) as GDScript Resource subclasses establishing the apply(context) and deep_duplicate() contracts for all 20-30 cards in Phase 8**

## Performance

- **Duration:** 8 min
- **Started:** 2026-05-17T18:46:34Z
- **Completed:** 2026-05-17T18:54:14Z
- **Tasks:** 3
- **Files modified:** 5

## Accomplishments

- CardData Resource with all 6 @export fields (id, card_name, cost, description, effects, art) and deep_duplicate() using duplicate(true)
- CardEffect abstract base with push_error guard establishing the apply(context: Dictionary) contract for all future effects
- DamageEffect concrete subclass with @export amount, null-guard on context.target, and take_damage call
- GUT test stubs for Wave 5 expansion — GUT runner finds placeholder tests on every intermediate commit

## Task Commits

Each task was committed atomically:

1. **Task 1: Create CardEffect abstract base and DamageEffect concrete subclass** - `32e523d` (feat)
2. **Task 2: Create CardData Resource with deep_duplicate helper** - `2d4a2cf` (feat)
3. **Task 3: Write minimal GUT test stubs for Wave 3 sampling continuity** - `41b201c` (test)

## Files Created/Modified

- `scripts/resources/card_effect.gd` - Abstract CardEffect base; apply(context) with push_error guard; open/closed design for new effects
- `scripts/resources/effects/damage_effect.gd` - DamageEffect extends CardEffect; @export amount; null-guarded context.target.take_damage(amount)
- `scripts/resources/card_data.gd` - CardData extends Resource; 6 @export fields; deep_duplicate() wraps duplicate(true) to prevent cross-run mutation
- `test/unit/test_card_data.gd` - GUT stub (extends GutTest, placeholder test); full suite added in Plan 07
- `test/unit/test_damage_effect.gd` - GUT stub (extends GutTest, placeholder test); full suite added in Plan 07

## Decisions Made

- deep_duplicate() uses duplicate(true) (deep=true) — not bare duplicate() which shares the effects Array between copies. Mutation of card effects in combat would otherwise permanently modify the base card definition for all future runs (RESEARCH.md Pitfall 1, T-04-02).
- context parameter is Dictionary not a typed class — keeps CardEffect subclasses decoupled from any specific scene or combat model (D-06).
- Phase 1 DamageEffect is flat damage only — strength/weakness modifiers are a Phase 2 concern applied by CombatScene before calling apply() (D-07).

## Deviations from Plan

None - plan executed exactly as written.

## Issues Encountered

None.

## Known Stubs

| File | Stub Description | Reason |
|------|-----------------|--------|
| `test/unit/test_card_data.gd` | Placeholder `test_placeholder()` only | Full test suite deferred to Plan 07 (Wave 5) per plan specification |
| `test/unit/test_damage_effect.gd` | Placeholder `test_placeholder()` only | Full test suite deferred to Plan 07 (Wave 5) per plan specification |

These stubs are intentional per plan instructions — they satisfy the Nyquist sampling rule between Wave 3 and Wave 5. Plan 07 will overwrite them with full test suites including `test_deep_duplicate_effects_are_independent` (T-04-02 coverage).

## Threat Flags

No new threat surface introduced. All three threats in T-04-01/T-04-02/T-04-03 are mitigated by the implementations:
- T-04-01: null-guard in DamageEffect.apply() catches malformed .tres embedded effects at runtime
- T-04-02: deep_duplicate() uses duplicate(true) — Plan 07 will add `test_deep_duplicate_effects_are_independent` to verify
- T-04-03: CardEffect.apply() calls push_error() (non-fatal) — accidental base class instantiation is detectable

## Next Phase Readiness

- CardData/CardEffect/DamageEffect contracts are now frozen — these interfaces must not change after Phase 1 (architectural invariants)
- Plan 05 (CardRegistry autoload) can now import CardData as a typed return value
- Plan 07 (GUT full test suite, Wave 5) will overwrite the stub files with full test coverage
- Phase 2 (CombatScene) will use context dict pattern from CardEffect.apply() — no further interface changes needed

---
*Phase: 01-foundation*
*Completed: 2026-05-17*
