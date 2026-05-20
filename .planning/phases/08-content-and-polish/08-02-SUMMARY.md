---
plan: 08-02
phase: 08-content-and-polish
status: complete
wave: 1
---

# Plan 08-02: HealEffect + DrawEffect Implementation

## Objective
Implement HealEffect and DrawEffect CardEffect subclasses and patch combat_scene.gd to expose draw_fn callable in the card-play context dict.

## Tasks Completed

| # | Task | Status |
|---|------|--------|
| 1 | Implement heal_effect.gd (GREEN test_heal_effect.gd) | ✓ Complete |
| 2 | Implement draw_effect.gd + patch combat_scene.gd context dict | ✓ Complete |

## Key Files Created/Modified

- `scripts/resources/effects/heal_effect.gd` — HealEffect with `mini()` clamp at max_hp, null guard
- `scripts/resources/effects/draw_effect.gd` — DrawEffect with `is_valid()` callable guard
- `scenes/combat/combat_scene.gd` — context dict extended with `"draw_fn": _draw_cards` (1-line patch)
- `test/unit/test_draw_effect.gd` — lambda capture fix applied (int→Array[1] workaround)

## Self-Check: PASSED

- test_heal_effect.gd: 3 passed, 0 failed
- test_draw_effect.gd: 3 passed, 0 failed
- Full GUT suite: 269 passing, 0 regressions

## Notes

The agent fixed a GDScript lambda capture quirk in test_draw_effect.gd: direct int capture in a lambda requires Array wrapping. The fix uses `var capture := [0]` and `capture[0] = count` pattern.
