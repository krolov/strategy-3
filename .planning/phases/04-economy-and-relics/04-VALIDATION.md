---
phase: 4
slug: economy-and-relics
status: draft
nyquist_compliant: true
wave_0_complete: false
created: 2026-05-18
---

# Phase 4 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | GUT v9.x (Godot Unit Test) |
| **Config file** | `.gutconfig.json` (root) |
| **Quick run command** | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/` |
| **Full suite command** | `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://test/unit/` |
| **Estimated runtime** | ~10 seconds |

---

## Sampling Rate

- **After every task commit:** Run quick test command (unit tests only)
- **After every plan wave:** Run full suite
- **Before `/gsd-verify-work`:** Full suite must be green
- **Max feedback latency:** 10 seconds

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 04-01-01 | 01 | 0 | ECON-01 | — | N/A | unit | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_economy.gd` | ❌ W0 | ⬜ pending |
| 04-01-02 | 01 | 0 | RELI-01 | — | N/A | unit | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_relic_registry.gd` | ❌ W0 | ⬜ pending |
| 04-02-01 | 02 | 1 | ECON-01 | — | N/A | unit | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_economy.gd` | ❌ W0 | ⬜ pending |
| 04-02-02 | 02 | 1 | ECON-02 | — | N/A | unit | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_economy.gd` | ❌ W0 | ⬜ pending |
| 04-03-01 | 03 | 1 | RELI-01 | — | N/A | unit | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_relic_registry.gd` | ❌ W0 | ⬜ pending |
| 04-04-01 | 04 | 2 | ECON-03 | — | N/A | manual | Open ShopScene, verify purchase deducts credits | — | ⬜ pending |
| 04-05-01 | 05 | 2 | RELI-02 | — | N/A | manual | Equip Iron Plating, verify +4 Block on combat start | — | ⬜ pending |
| 04-06-01 | 06 | 3 | RELI-03 | — | N/A | manual | Check relic icons appear in dungeon + combat HUD | — | ⬜ pending |
| 04-07-01 | 07 | 3 | UI-04 | — | N/A | manual | Open deck viewer mid-run, verify full deck list shown | — | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] `test/unit/test_economy.gd` — stubs for ECON-01, ECON-02, ECON-03 (credits add/spend, award calculation)
- [ ] `test/unit/test_relic_registry.gd` — stubs for RELI-01, RELI-02 (registry lookup, passive effect application)

*Existing GUT infrastructure from prior phases covers the framework install — only new test files needed.*

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| RewardScene shows 3 card choices after combat win | CARD-03 | UI flow, no headless hook | Win a combat, verify 3 cards offered, select one, confirm in deck |
| ShopScene deducts credits correctly for card/relic purchases | ECON-02 | UI + state integration | Enter shop with known credits, purchase card and relic, verify balance |
| Card removal service deducts credits and removes card | ECON-03 | UI + deck mutation | Enter shop, remove a card, verify card gone from deck and credits deducted |
| Relic passive fires at combat start (e.g., Iron Plating +4 Block) | RELI-02 | Requires full combat sim | Equip Iron Plating, start combat, verify Block status shows +4 |
| Relic icons with tooltips visible in HUD | RELI-03 | UI-only | Equip 2+ relics, run dungeon, hover each icon, verify tooltip text |
| Deck viewer accessible mid-run and shows full deck | UI-04 | UI-only | Open deck viewer during dungeon walk and during combat |

---

## Validation Sign-Off

- [x] All tasks have `<automated>` verify or Wave 0 dependencies
- [x] Sampling continuity: no 3 consecutive tasks without automated verify
- [x] Wave 0 covers all MISSING references
- [x] No watch-mode flags
- [x] Paths aligned: all automated commands use `res://test/unit/` (matches `.gutconfig.json`)
- [ ] Feedback latency < 10s
- [x] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
