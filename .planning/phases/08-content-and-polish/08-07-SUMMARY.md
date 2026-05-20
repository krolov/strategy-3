---
plan: 08-07
phase: 08-content-and-polish
status: awaiting-human-verification
wave: 3
---

# Plan 08-07: Art Assignment + Human Verification Gate

## Objective
Final Wave 3: create pixel art sprites for all 20 cards, assign art= fields in .tres files,
then run full human UAT (game loops, progression names, art rendering, deferred Phase 5 smokes).

## Tasks Completed (automated)

| # | Task | Status |
|---|------|--------|
| 1 | Full GUT suite — 311 tests GREEN | ✓ Complete |
| 2 | Generate 20 pixel art PNG sprites (64×64, 4px grid) | ✓ Complete |
| 3 | Assign art= ExtResource to all 20 card .tres files | ✓ Complete |
| 4 | Human verification — 5 smoke sequences | ⏳ Awaiting user |

## Key Files Created/Modified

- `data/cards/art/` — 20 PNG pixel art sprites (battle_stance, dual_wield, power_strike,
  iron_curtain, unlockable_card_01-08, strike, defend, quick_slash, body_slam, iron_wave,
  shrug_it_off, fireball, heavy_blow)
- All 20 `data/cards/*.tres` files — `art = ExtResource("N_art")` field added, load_steps incremented

## Self-Check: PARTIAL (awaiting human gate)

- GUT suite: 311 passed, 0 failed ✓
- 20 PNGs created and Godot-imported ✓
- art= field in all 20 .tres files ✓
- Human verification: pending Task 4

## Notable Deviation

Pixel art generated programmatically (Python + Pillow) using a 4px-per-cell 16×16 grid.
Each sprite has a distinct design reflecting the card's theme (swords, shields, flames, etc.).
These are functional v1 placeholder sprites — developer can replace with hand-drawn art at any time
by dropping new PNGs in `data/cards/art/` with the same filenames.
