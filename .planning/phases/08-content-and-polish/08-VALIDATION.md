---
phase: 8
slug: content-and-polish
status: draft
nyquist_compliant: false
wave_0_complete: false
created: 2026-05-20
---

# Phase 8 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | GUT 9.6.0 (Godot Unit Testing) |
| **Config file** | `.gutconfig.json` |
| **Quick run command** | `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/ -gexit` |
| **Full suite command** | `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://tests/ -gexit` |
| **Estimated runtime** | ~15 seconds |

---

## Sampling Rate

- **After every task commit:** Run quick suite (all GUT tests)
- **After every plan wave:** Run full suite
- **Before `/gsd-verify-work`:** Full suite must be green
- **Max feedback latency:** 15 seconds

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 08-01-01 | 01 | 0 | CARD-01 | — | N/A | unit | GUT full suite | ❌ W0 | ⬜ pending |
| 08-02-01 | 02 | 1 | CARD-01 | — | N/A | unit | GUT full suite | ❌ W0 | ⬜ pending |
| 08-03-01 | 03 | 2 | CARD-01 | — | N/A | manual | Human run loop | N/A | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] `tests/test_card_content.gd` — stubs for CARD-01 (verify all 20 card IDs load without error)
- [ ] New effect subclass tests if HealEffect / DrawEffect are added

*If none of the above apply: "Existing infrastructure covers all phase requirements."*

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Full 3-floor run completes without crash | CARD-01 SC-2 | Integration across all scenes, no headless path | Start new run, complete 3 floors + boss fight, verify no scene crash or save corruption |
| Full game loop 3× consecutive | CARD-01 SC-3 | Repeated run cycle needs human observation | Run new run → death → meta menu → new run 3 times, verify no state leaks |
| All 20 cards display pixel art in CardUI | CARD-01 SC-1 | Art rendering requires visual inspection | Play each new card in combat and verify art texture is visible |
| Progression scene shows real card names | Phase 7 WR-01 | UI rendering requires human check | Open progression screen, verify card names match .tres card_name not "Unlockable Card N" |
| Rest site upgrade loop (deferred from Phase 5) | CARD-05 | Deferred UAT | 9-step rest site UAT: enter rest room, upgrade card, verify upgrade persists in deck viewer |
| Shop remove credit-block guard (deferred Phase 5) | CARD-06 | Deferred smoke | Remove card from shop, verify credits deducted; attempt remove with insufficient credits |
| Deck viewer sync after removal (deferred Phase 5) | CARD-06 | Deferred smoke | Remove card, open deck viewer, verify removed card no longer appears |

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 15s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
