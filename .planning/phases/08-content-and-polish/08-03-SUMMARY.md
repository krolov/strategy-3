---
phase: 08-content-and-polish
plan: 03
subsystem: data/cards, data/relics
tags: [content-authoring, card-data, relic-data, unlockables]
dependency_graph:
  requires: [08-02]
  provides: [populated-unlockable-cards, populated-unlockable-relics]
  affects: [CardRegistry, RelicRegistry, MetaData unlock catalog]
tech_stack:
  added: []
  patterns: [gdresource-stub-to-real, ext_resource-effect-composition]
key_files:
  modified:
    - data/cards/unlockable_card_01.tres
    - data/cards/unlockable_card_02.tres
    - data/cards/unlockable_card_03.tres
    - data/cards/unlockable_card_04.tres
    - data/cards/unlockable_card_05.tres
    - data/cards/unlockable_card_06.tres
    - data/cards/unlockable_card_07.tres
    - data/cards/unlockable_card_08.tres
    - data/relics/unlockable_relic_01.tres
    - data/relics/unlockable_relic_02.tres
    - data/relics/unlockable_relic_03.tres
    - data/relics/unlockable_relic_04.tres
    - data/relics/unlockable_relic_05.tres
decisions:
  - "load_steps for dual-effect cards: verified formula is 1(header) + n_ext_resources + n_sub_resources matching iron_wave pattern"
  - "All 5 relic effect_types use existing RelicRegistry match arms — no new code required"
metrics:
  duration: ~10 minutes
  completed: 2026-05-20
  tasks: 2
  files_modified: 13
---

# Phase 8 Plan 03: Populate Unlockable Card and Relic Stubs Summary

**One-liner:** Replaced all 8 unlockable card stubs and 5 relic stubs with real designed game data using StrengthEffect, WeaknessEffect, VulnerabilityEffect, BlockEffect, and relic effect_type strings.

## Tasks Completed

| # | Task | Commit | Files |
|---|------|--------|-------|
| 1 | Populate 8 unlockable card stubs with real designs | 73f671d | data/cards/unlockable_card_01..08.tres |
| 2 | Populate 5 unlockable relic stubs with real designs | 87cc8f7 | data/relics/unlockable_relic_01..05.tres |

## What Was Built

### Task 1: 8 Unlockable Cards

| Card File | Name | Cost | Effects |
|-----------|------|------|---------|
| unlockable_card_01 | Flex | 1 | StrengthEffect 4 |
| unlockable_card_02 | Inflame | 1 | StrengthEffect 2 |
| unlockable_card_03 | Bash | 2 | DamageEffect 8 + VulnerabilityEffect 2 |
| unlockable_card_04 | Clothesline | 2 | DamageEffect 12 + WeaknessEffect 1 |
| unlockable_card_05 | Uppercut | 2 | DamageEffect 13 + WeaknessEffect 1 |
| unlockable_card_06 | Disarm | 1 | WeaknessEffect 2 |
| unlockable_card_07 | Blind | 1 | WeaknessEffect 1 + VulnerabilityEffect 1 |
| unlockable_card_08 | Fortify | 2 | BlockEffect 20 |

All UIDs preserved (uid://unlockcard0Xph6). All id fields preserved. load_steps correct (4 for single-effect, 5 for dual-effect).

### Task 2: 5 Unlockable Relics

| Relic File | Name | effect_type | effect_value |
|-----------|------|-------------|--------------|
| unlockable_relic_01 | Vampiric Blade | heal_hp | 2 |
| unlockable_relic_02 | Tome of Power | add_strength | 3 |
| unlockable_relic_03 | Bulwark Shield | add_block | 8 |
| unlockable_relic_04 | Scholar's Lens | draw_extra | 1 |
| unlockable_relic_05 | Energy Core | add_energy | 1 |

All UIDs preserved (uid://unlockrelic0Xph6). All id fields preserved. All effect_types use existing RelicRegistry match arms.

## Verification Results

- test_unlockable_card_authored.gd: 3/3 passed (GREEN)
- Full GUT suite: 291/319 (28 pre-existing failures for future plans — battle_stance, dual_wield, power_strike, iron_curtain, and unlockable card _plus variants)
- No stub text remaining: grep for "Phase 8 will populate" and "???" returns no results
- No empty effect_type strings in relics
- All UID lines preserved exactly

## Deviations from Plan

None - plan executed exactly as written.

The load_steps formula verification confirmed: for single-effect cards (1 ext_resource for card_data + 1 ext_resource for effect + 1 sub_resource) = 4 total steps. For dual-effect cards (1 + 2 + 2) = 5 total steps. This matches the plan's stated values.

## Known Stubs

None. All 8 unlockable cards and all 5 unlockable relics have real names, descriptions, and effect data.

## Threat Flags

No new security-relevant surface introduced. All changes are pure data files (.tres resources). No new network endpoints, auth paths, or schema changes.

## Self-Check: PASSED

All 13 modified files confirmed present on disk. Both task commits (73f671d, 87cc8f7) confirmed in git log.
