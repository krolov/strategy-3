---
phase: 5
slug: card-upgrades-and-balance
status: draft
nyquist_compliant: false
wave_0_complete: false
created: 2026-05-19
---

# Phase 5 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | GUT 9.x (Godot Unit Test) |
| **Config file** | `.gutconfig.json` (project root) |
| **Quick run command** | `godot --headless --path . -s addons/gut/gut_cmdln.gd -gselect=<changed_test_file> -gexit` |
| **Full suite command** | `godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://test/unit -gexit` |
| **Estimated runtime** | ~10 seconds (full unit suite) |

---

## Sampling Rate

- **After every task commit:** Run quick command on the changed test file
- **After every plan wave:** Run full suite command
- **Before `/gsd-verify-work`:** Full suite must be green
- **Max feedback latency:** ~10 seconds

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 05-W0-01 | W0 | 0 | CARD-05 | — | N/A | unit | `... -gselect=test_card_registry_overlay.gd -gexit` | ❌ W0 | ⬜ pending |
| 05-W0-02 | W0 | 0 | CARD-05 | — | N/A | unit | `... -gselect=test_run_stats.gd -gexit` | ❌ W0 | ⬜ pending |
| 05-W0-03 | W0 | 0 | CARD-05 | — | N/A | unit | `... -gselect=test_rest_scene_deck_mutation.gd -gexit` | ❌ W0 | ⬜ pending |
| 05-01-XX | 01 | 1 | CARD-05 | — | N/A | unit | `... test_card_registry_overlay.gd ...` | ❌ W0 | ⬜ pending |
| 05-02-XX | 02 | 2 | CARD-05 | — | N/A | unit | `... test_run_stats.gd ...` | ❌ W0 | ⬜ pending |
| 05-03-XX | 03 | 2 | CARD-05 | — | N/A | unit | `... test_rest_scene_deck_mutation.gd ...` | ❌ W0 | ⬜ pending |
| 05-04-XX | 04 | 3 | CARD-05 | — | N/A | manual | end-to-end playtest | — | ⬜ pending |
| 05-05-XX | 05 | 3 | CARD-06 | — | regression smoke | unit | `... test_economy.gd::test_card_removal_* ...` | ✅ Exists | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

*Plan-level Task IDs (`05-NN-MM`) will be finalized by the planner; this table will be reconciled after PLAN.md files are generated.*

---

## Wave 0 Requirements

- [ ] `test/unit/test_card_registry_overlay.gd` — covers CARD-05 overlay assembly (10 assertions: cost sentinel inherits, cost=0 overrides, empty effects inherits, non-empty effects replaces wholesale, deep_duplicate independence, missing overlay graceful, all 8 base cards have `_plus`)
- [ ] `test/unit/test_run_stats.gd` — covers CARD-05 counter + JSON I/O (8 assertions: card_played increments, flush writes valid JSON, accumulates across runs, integer roundtrip preserved, reset clears, RunData.reset_for_new_run calls RunStats.reset_run_counters, flush clears _per_run post-write)
- [ ] `test/unit/test_rest_scene_deck_mutation.gd` — covers CARD-05 RestScene mutation logic (4 assertions: pick swaps first occurrence, skip leaves deck unchanged, pick and skip both mark room cleared, _plus rows disabled)
- [ ] No framework install needed — GUT 9.x already present in project
- [ ] No new shared fixtures needed — each test uses `before_each()` to reset RunData and remove `user://card_stats.json`

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| End-to-end rest flow: enter rest room → choose card → return to dungeon → next combat plays upgraded card with correct stats | CARD-05 | Scene transitions + visual confirmation require human eye | 1) New run; 2) Walk to rest room; 3) Pick Strike to upgrade; 4) Exit; 5) Enter combat; 6) Confirm `Strike+` shows description "Deal 9 damage" and resolves correctly |
| Shop "Remove" blocked when credits < 50 | CARD-06 | No automated test exists for this path | Manual: enter shop with <50 cr, attempt remove, confirm error label appears |
| Deck viewer reflects removal immediately after shop transaction | CARD-06 | UI sync verification | Manual: enter shop, remove card, leave, open deck viewer, confirm card absent |
| `user://card_stats.json` after dev playtest: no card >40% of `totals` sum | CARD-05 (success criterion #3) | Requires playtest data | Read `user://card_stats.json` after several runs; compute max %; if any card >40%, adjust its `.tres` or `.upgrade.tres` values |

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references (3 new test files identified above)
- [ ] No watch-mode flags (headless `gut_cmdln.gd` runs are single-shot)
- [ ] Feedback latency < 15s for quick, < 30s for full suite
- [ ] `nyquist_compliant: true` set in frontmatter after planner reconciles Task IDs

**Approval:** pending
