---
phase: 2
slug: card-combat-sandbox
status: draft
nyquist_compliant: false
wave_0_complete: false
created: 2026-05-17
---

# Phase 2 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | GUT v9.x (Godot Unit Test for Godot 4) |
| **Config file** | `.gutconfig.json` (Wave 0 installs if absent) |
| **Quick run command** | `gut -gdir=res://test/unit/ -gexit` |
| **Full suite command** | `gut -gdir=res://test/unit/ -gexit -glog=2` |
| **Estimated runtime** | ~10 seconds |

---

## Sampling Rate

- **After every task commit:** Run `gut -gdir=res://test/unit/ -gexit`
- **After every plan wave:** Run `gut -gdir=res://test/unit/ -gexit -glog=2`
- **Before `/gsd-verify-work`:** Full suite must be green
- **Max feedback latency:** 10 seconds

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 02-01-01 | 01 | 1 | COMB-01 | — | N/A | unit | `gut -gdir=res://test/unit/ -gexit` | ❌ W0 | ⬜ pending |
| 02-01-02 | 01 | 1 | COMB-02 | — | N/A | unit | `gut -gdir=res://test/unit/ -gexit` | ❌ W0 | ⬜ pending |
| 02-01-03 | 01 | 1 | COMB-03 | — | N/A | unit | `gut -gdir=res://test/unit/ -gexit` | ❌ W0 | ⬜ pending |
| 02-02-01 | 02 | 2 | COMB-04 | — | N/A | unit | `gut -gdir=res://test/unit/ -gexit` | ❌ W0 | ⬜ pending |
| 02-02-02 | 02 | 2 | COMB-05 | — | N/A | unit | `gut -gdir=res://test/unit/ -gexit` | ❌ W0 | ⬜ pending |
| 02-03-01 | 03 | 2 | COMB-06 | — | N/A | unit | `gut -gdir=res://test/unit/ -gexit` | ❌ W0 | ⬜ pending |
| 02-04-01 | 04 | 3 | COMB-07 | — | N/A | unit | `gut -gdir=res://test/unit/ -gexit` | ❌ W0 | ⬜ pending |
| 02-04-02 | 04 | 3 | CARD-02 | — | N/A | unit | `gut -gdir=res://test/unit/ -gexit` | ❌ W0 | ⬜ pending |
| 02-05-01 | 05 | 3 | UI-02 | — | N/A | manual | Visual inspection in Godot editor | — | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] `test/unit/test_combat_logic.gd` — stubs for COMB-01, COMB-02, COMB-03, COMB-05, COMB-07
- [ ] `test/unit/test_deck.gd` — stubs for COMB-03 (draw/discard cycle)
- [ ] `test/unit/test_status_effects.gd` — stubs for COMB-07 (Strength, Weakness, Vulnerability, Block)
- [ ] GUT v9.x installed via Asset Library if not already present

*If GUT already installed from Phase 1: "Existing infrastructure covers all phase requirements."*

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Combat scene runs end-to-end in Godot editor | COMB-01 | Requires Godot scene tree and renderer | Open scenes/battle/combat_scene.tscn, run, play 2–3 full combat rounds |
| Enemy intent icon visible before enemy turn | COMB-06 | UI rendering — requires visual inspection | Confirm intent icon + damage/block value appears above enemy sprite before ENEMY_TURN executes |
| Energy rejected card visually highlighted | COMB-04 | UI animation — requires visual inspection | Attempt to play card when 0 energy remains; card should flash red and not be played |
| "Fun gate" — 5 combats feel engaging | D-12/D-13 | Subjective developer play test | Developer plays 5 combat runs; if they want to play again, gate passes |

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 10s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
