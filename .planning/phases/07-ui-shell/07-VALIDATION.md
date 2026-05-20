---
phase: 7
slug: ui-shell
status: draft
nyquist_compliant: false
wave_0_complete: false
created: 2026-05-20
---

# Phase 7 — Validation Strategy

> Per-phase validation contract for feedback sampling during execution.

---

## Test Infrastructure

| Property | Value |
|----------|-------|
| **Framework** | GUT v9.x (Godot 4) |
| **Config file** | `.gutconfig.json` (present, points to `res://test/unit/`) |
| **Quick run command** | `godot --headless -s addons/gut/gut_cmdln.gd` |
| **Full suite command** | `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://test/unit/` |
| **Estimated runtime** | ~15 seconds |

---

## Sampling Rate

- **After every task commit:** Run `test_meta_data.gd` + `test_main_scene_continue.gd` (existing, fast)
- **After every plan wave:** Run full suite `res://test/unit/`
- **Before `/gsd-verify-work`:** Full suite must be green
- **Max feedback latency:** ~15 seconds

---

## Per-Task Verification Map

| Task ID | Plan | Wave | Requirement | Threat Ref | Secure Behavior | Test Type | Automated Command | File Exists | Status |
|---------|------|------|-------------|------------|-----------------|-----------|-------------------|-------------|--------|
| 7-01-01 | 01 | 1 | UI-01 | — | Continue.disabled = not has_active_run() | unit | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_main_scene_continue.gd` | ✅ (partial) | ⬜ pending |
| 7-01-02 | 01 | 1 | UI-01 | — | New Run without active run → immediate start, no dialog | unit | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_main_scene_new_run_flow.gd` | ❌ Wave 0 | ⬜ pending |
| 7-01-03 | 01 | 1 | UI-01 | — | New Run with active run → ConfirmationDialog shown (not transition) | manual | manual — requires Godot editor | manual only | ⬜ pending |
| 7-01-04 | 01 | 1 | UI-01 | — | Progression button → transitions with MAIN_MENU phase (not in _IN_RUN_PHASES) | unit | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_main_scene_progression_transition.gd` | ❌ Wave 0 | ⬜ pending |
| 7-02-01 | 02 | 2 | UI-05 | — | Unlocked cards excluded from Cards tab rows | unit | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_progression_scene_filter.gd` | ❌ Wave 0 | ⬜ pending |
| 7-02-02 | 02 | 2 | UI-05 | — | Buy card succeeds → MetaData.unlock_card returns true, df deducted | unit | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_meta_data.gd` | ✅ | ⬜ pending |
| 7-02-03 | 02 | 2 | UI-05 | — | All items in tab purchased → empty-state label shown | unit | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_progression_scene_filter.gd` | ❌ Wave 0 | ⬜ pending |
| 7-02-04 | 02 | 2 | UI-05 | — | After purchase, all Buy buttons across all tabs disabled when df = 0 | unit | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_progression_scene_filter.gd` | ❌ Wave 0 | ⬜ pending |

*Status: ⬜ pending · ✅ green · ❌ red · ⚠️ flaky*

---

## Wave 0 Requirements

- [ ] `test/unit/test_main_scene_new_run_flow.gd` — stubs for UI-01 (new-run path: no active run case; active run ConfirmationDialog trigger without full Godot scene tree)
- [ ] `test/unit/test_main_scene_progression_transition.gd` — stubs for UI-01 progression routing (MAIN_MENU phase not in _IN_RUN_PHASES)
- [ ] `test/unit/test_progression_scene_filter.gd` — stubs for UI-05 (tab filtering, empty-state logic, affordability refresh — pure logic, does not require full scene tree)

*Existing `test_meta_data.gd` and `test_main_scene_continue.gd` already provide infrastructure. Wave 0 adds the new test stubs only.*

---

## Manual-Only Verifications

| Behavior | Requirement | Why Manual | Test Instructions |
|----------|-------------|------------|-------------------|
| ConfirmationDialog appears when New Run clicked with active run.sav | UI-01 | Requires Godot editor scene rendering — headless cannot display modal dialog | 1. Open Godot editor. 2. Create a run.sav (play through one floor). 3. Return to main menu. 4. Click "New Run". 5. Verify ConfirmationDialog appears with "Start New Run" OK button. 6. Click OK. 7. Verify new run starts (dungeon loads). |
| TabContainer layout correct (3 tabs visible, scroll works) | UI-05 | Visual layout requires Godot renderer | 1. Run game. 2. Click Progression. 3. Verify 3 tabs: Cards / Relics / Buffs. 4. Verify scroll within each tab. 5. Verify header shows df balance. |

---

## Validation Sign-Off

- [ ] All tasks have `<automated>` verify or Wave 0 dependencies
- [ ] Sampling continuity: no 3 consecutive tasks without automated verify
- [ ] Wave 0 covers all MISSING references
- [ ] No watch-mode flags
- [ ] Feedback latency < 15s
- [ ] `nyquist_compliant: true` set in frontmatter

**Approval:** pending
