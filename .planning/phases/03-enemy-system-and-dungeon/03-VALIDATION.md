---
phase: 3
slug: enemy-system-and-dungeon
status: draft
nyquist_compliant: false
wave_0_complete: false
created: 2026-05-18
---

# Phase 3 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | GUT v9.x (Godot Unit Testing for Godot 4) |
| **Config file** | `.gut_editor_config.json` / `res://tests/` |
| **Quick run command** | `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/ -gprefix=test_` |
| **Full suite command** | `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/ -gprefix=test_ -gexit` |
| **Estimated runtime** | ~15 seconds |

---

## Sampling Rate

- **After every task commit:** Run quick run command
- **After every plan wave:** Run full suite command
- **Before `/gsd-verify-work`:** Full suite must be green
- **Max feedback latency:** 15 seconds

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 3-W0-01 | W0 | 0 | DUNG-01 | — | N/A | unit | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://tests/test_bsp_generator.gd` | ❌ W0 | ⬜ pending |
| 3-W0-02 | W0 | 0 | COMB-08/09 | — | N/A | unit | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://tests/test_enemy_data_phases.gd` | ❌ W0 | ⬜ pending |
| 3-W0-03 | W0 | 0 | COMB-08 | — | N/A | unit | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://tests/test_combat_new_intents.gd` | ❌ W0 | ⬜ pending |
| 3-01-01 | 01 | 1 | DUNG-01/02 | — | N/A | unit | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://tests/test_bsp_generator.gd` | ✅ | ⬜ pending |
| 3-02-01 | 02 | 1 | DUNG-03/04 | — | N/A | manual | See manual table | N/A | ⬜ pending |
| 3-03-01 | 03 | 1 | COMB-08/09 | — | N/A | unit | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://tests/test_enemy_data_phases.gd` | ✅ | ⬜ pending |
| 3-04-01 | 04 | 2 | DUNG-05/06 | — | N/A | manual | See manual table | N/A | ⬜ pending |
| 3-05-01 | 05 | 2 | UI-03 | — | N/A | manual | See manual table | N/A | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] `tests/test_bsp_generator.gd` — unit tests for BSP: room count in range, no isolated rooms, min 4x4 size, deterministic seed (DUNG-01, DUNG-02)
- [ ] `tests/test_enemy_data_phases.gd` — unit tests for EnemyData phases field: empty array = regular enemy, phase transitions at HP threshold (COMB-09)
- [ ] `tests/test_combat_new_intents.gd` — unit tests for new intent types: vulnerability, strength_buff, multi_attack, attack_and_block resolve correctly in combat_logic.gd (COMB-08)

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Fog of war: room silhouettes visible, type hidden as "?" until REVEAL_RADIUS | DUNG-03/04 | TileMapLayer visual state requires running scene | Launch dungeon, verify all rooms show as "?" at start; walk toward room, confirm icon appears at ≈5 tiles |
| Tile-based player movement and camera follow | DUNG-05/06 | Requires player input and scene | Move player through corridors, verify smooth camera follow, collision with walls |
| Room type routing: entering combat room starts CombatScene with correct enemy | DUNG-05 | Scene transition requires full game loop | Enter combat room, verify CombatScene loads with correct EnemyData |
| Boss multi-phase transition with telegraph | COMB-09 | Requires combat playthrough | Reduce boss HP to 50%, verify telegraph intent displays, phase 2 cycle begins |
| Floor transition via staircase/portal | DUNG-01 | Requires full game loop | Enter staircase tile, verify RunData.floor increments and new BSP dungeon generates |
| Victory screen on boss defeat | COMB-09 | Requires combat playthrough | Defeat floor 3 boss, verify Events.combat_ended(true) triggers run victory |
| Dungeon screen orientation (camera scroll) | UI-03 | Visual/UX requirement | Verify player can scroll to see all 15–20 rooms on a floor |

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 15s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
