---
phase: 1
slug: foundation
status: draft
nyquist_compliant: true
wave_0_complete: true
created: 2026-05-17
---

# Phase 1 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | GUT 9.6.0 (Godot Unit Test for Godot 4.x) |
| **Config file** | `.gutconfig.json` — Wave 0 installs |
| **Quick run command** | `godot --headless --script addons/gut/gut_cmdln.gd -gdir=res://test/unit -gexit` |
| **Full suite command** | `godot --headless --script addons/gut/gut_cmdln.gd -gdir=res://test/unit -gexit` |
| **Estimated runtime** | ~5 seconds |

---

## Sampling Rate

- **After every task commit:** Run `godot --headless --script addons/gut/gut_cmdln.gd -gdir=res://test/unit -gexit`
- **After every plan wave:** Run `godot --headless --script addons/gut/gut_cmdln.gd -gdir=res://test/unit -gexit`
- **Before `/gsd-verify-work`:** Full suite must be green
- **Max feedback latency:** 10 seconds

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 1-01-01 | 01 | 1 | FOUN-01 | — | N/A | unit | `godot --headless --script addons/gut/gut_cmdln.gd -gdir=res://test/unit -gexit` | ❌ W0 | ⬜ pending |
| 1-01-02 | 01 | 1 | FOUN-02 | — | N/A | unit | `godot --headless --script addons/gut/gut_cmdln.gd -gdir=res://test/unit -gexit` | ❌ W0 | ⬜ pending |
| 1-01-03 | 01 | 1 | FOUN-03 | — | N/A | unit | `godot --headless --script addons/gut/gut_cmdln.gd -gdir=res://test/unit -gexit` | ❌ W0 | ⬜ pending |
| 1-01-04 | 01 | 1 | FOUN-04 | — | N/A | unit | `godot --headless --script addons/gut/gut_cmdln.gd -gdir=res://test/unit -gexit` | ❌ W0 | ⬜ pending |
| 1-01-05 | 01 | 1 | FOUN-05 | — | N/A | manual | `godot --headless` (editor check) | ❌ W0 | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] `test/unit/test_card_data.gd` — GUT test for CardData.deep_duplicate() (FOUN-02)
- [ ] `test/unit/test_damage_effect.gd` — GUT test for DamageEffect.apply(context) (FOUN-03)
- [ ] `test/unit/test_save_manager.gd` — GUT test for SaveManager round-trip (FOUN-04)
- [ ] GUT 9.6.0 addon installed in `addons/gut/`
- [ ] `.gutconfig.json` — GUT CLI configuration pointing to `res://test/unit/`

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| TileMapLayer renders test tile map in-editor | FOUN-05 | Requires Godot editor display; no headless tile render verification | Open project in Godot 4.6.2 editor, open test scene, verify TileMapLayer node shows tiles and no "deprecated TileMap" warnings |
| All 6 autoloads boot without errors | FOUN-01 | Boot-time null refs require headless playtest | Run `godot --headless --path . --quit`; verify exit code 0 and no ERR_* in stdout |

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 10s
- [x] `nyquist_compliant: true` set in frontmatter
- [x] `wave_0_complete: true` set in frontmatter — Wave 0 file list updated to `test/unit/` path

**Approval:** pending
