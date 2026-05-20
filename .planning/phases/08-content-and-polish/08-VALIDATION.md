---
phase: 8
slug: content-and-polish
status: draft
nyquist_compliant: true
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
| **Quick run command** | `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://test/unit/ -gexit` |
| **Full suite command** | `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://test/unit/ -gexit` |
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
| 08-01-T1 | 01 | 0 | CARD-01 | T-08-01-01 | .tres loaded via Godot type check | unit (RED gate) | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_card_resources_phase8.gd` | ❌ Wave 0 creates | ⬜ pending |
| 08-01-T2 | 01 | 0 | CARD-01 | T-08-01-02 | No PII in test output | unit (RED gate) | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_heal_effect.gd` | ❌ Wave 0 creates | ⬜ pending |
| 08-02-T1 | 02 | 1 | CARD-01 | T-08-02-02 | HealEffect clamps at max_hp | unit (GREEN) | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_heal_effect.gd` | ❌ W0 creates | ⬜ pending |
| 08-02-T2 | 02 | 1 | CARD-01 | T-08-02-01 | draw_fn.is_valid() guard | unit (GREEN) | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_draw_effect.gd` | ❌ W0 creates | ⬜ pending |
| 08-03-T1 | 03 | 1 | CARD-01 | T-08-03-01 | id field preserved exactly | unit (GREEN) | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_unlockable_card_authored.gd` | ❌ W0 creates | ⬜ pending |
| 08-03-T2 | 03 | 1 | CARD-01 | T-08-03-02 | Only verified effect_type strings | unit (full suite) | `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://test/unit/` | ✅ exists | ⬜ pending |
| 08-04-T1 | 04 | 1 | CARD-01 | T-08-04-02 | UID collision prevented | unit (GREEN) | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_card_resources_phase8.gd` | ❌ W0 creates | ⬜ pending |
| 08-04-T2 | 04 | 1 | CARD-01 | T-08-04-01 | UNLOCKABLE_CARD_IDS / UNLOCK_CARD_COSTS sync | unit (full suite) | `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://test/unit/` | ✅ exists | ⬜ pending |
| 08-04-T3 | 04 | 1 | CARD-01 | T-08-04-01 | _CARD_IDS / UNLOCK_CARD_COSTS alignment | unit (GREEN) | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_progression_scene_filter.gd` | ✅ exists | ⬜ pending |
| 08-05-T1 | 05 | 2 | CARD-01 | T-08-05-01 | Null-guard on get_card() before card_name read | unit (GREEN) | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_progression_scene_filter.gd` | ✅ exists | ⬜ pending |
| 08-05-T2 | 05 | 2 | CARD-01 | T-08-05-02 | WR-01 fix: btn.get_parent() identity check | unit (full suite) | `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://test/unit/` | ✅ exists | ⬜ pending |
| 08-06-T1 | 06 | 2 | CARD-01 | T-08-06-01 | art null-check before TextureRect.texture assign | unit (GREEN) | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_card_ui.gd` | ✅ exists | ⬜ pending |
| 08-07-T1 | 07 | 3 | CARD-01 | — | N/A | unit (full suite) | `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://test/unit/` | ✅ exists | ⬜ pending |
| 08-07-T2 | 07 | 3 | CARD-01 | T-08-07-04 | PNG files exist before .tres art= written | manual | `ls data/cards/art/*.png \| wc -l` >= 20 | N/A | ⬜ pending |
| 08-07-T3 | 07 | 3 | CARD-01 | T-08-07-04 | art= ExtResource matches existing PNG | unit | `grep -l "art = ExtResource" data/cards/battle_stance.tres \| wc -l` >= 1 | N/A | ⬜ pending |
| 08-07-T4 | 07 | 3 | CARD-01 | T-08-07-02 | No softlock in full run loop | manual | Human: 3 full runs + 5 smokes | N/A | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] `test/unit/test_card_resources_phase8.gd` — stubs for CARD-01 (verify all 12 new card IDs load and have correct fields)
- [ ] `test/unit/test_unlockable_card_authored.gd` — verifies all 8 stubs have non-"???" card_name after authoring
- [ ] `test/unit/test_heal_effect.gd` — HealEffect unit tests (RED until Wave 1)
- [ ] `test/unit/test_draw_effect.gd` — DrawEffect unit tests (RED until Wave 1)

*All four files are created by Plan 08-01 (Wave 0). They must fail RED when created — GUT parses
them without "Parse Error" but all tests fail because the referenced classes/resources do not yet exist.*

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| Full 3-floor run completes without crash | CARD-01 SC-2 | Integration across all scenes, no headless path | Start new run, complete 3 floors + boss fight, verify no scene crash or save corruption |
| Full game loop 3× consecutive | CARD-01 SC-3 | Repeated run cycle needs human observation | Run new run → death → meta menu → new run 3 times, verify no state leaks |
| All 20 cards display pixel art in CardUI | CARD-01 SC-1 | Art rendering requires visual inspection | Play each new card in combat and verify art texture is visible (not ColorRect fallback) |
| Progression scene shows real card names | Phase 7 WR-01 | UI rendering requires human check | Open progression screen, verify card names match .tres card_name not "Unlockable Card N" |
| Rest site upgrade loop (deferred from Phase 5) | CARD-05 | Deferred UAT | 9-step rest site UAT: enter rest room, upgrade card, verify upgrade persists in deck viewer |
| Shop remove credit-block guard (deferred Phase 5) | CARD-06 | Deferred smoke | Remove card from shop, verify credits deducted; attempt remove with insufficient credits |
| Deck viewer sync after removal (deferred Phase 5) | CARD-06 | Deferred smoke | Remove card, open deck viewer, verify removed card no longer appears |
| PNG art files exist for all 20 cards | CARD-01 SC-1 | Developer creates art | `ls data/cards/art/*.png \| wc -l` returns >= 20 |

---

## Validation Sign-Off

- [x] All tasks have `<automated>` verify or are human-action/human-verify checkpoints
- [x] Sampling continuity: no 3 consecutive tasks without automated verify
- [x] Wave 0 covers all MISSING references (test/unit/test_card_resources_phase8.gd etc.)
- [x] No watch-mode flags
- [x] Feedback latency < 15s
- [x] `nyquist_compliant: true` set in frontmatter

**Approval:** pending execution
