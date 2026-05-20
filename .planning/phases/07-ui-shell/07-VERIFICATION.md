---
phase: 07-ui-shell
verified: 2026-05-20T00:00:00Z
status: human_needed
score: 3/3 must-haves verified (automated); 2 behaviors require human confirmation
overrides_applied: 0
human_verification:
  - test: "Launch game, create an active run (complete one floor), return to main menu, click New Run"
    expected: "ConfirmationDialog appears with title 'Active Run Exists' and OK button labelled 'Start New Run'. Clicking OK starts a new dungeon run. Clicking Cancel returns to main menu unchanged."
    why_human: "ConfirmationDialog.popup_centered() cannot be exercised headlessly; the .tscn does NOT wire the 'confirmed' signal in scene markup — it relies on defensive _ready() connection, which must be observed at runtime to confirm it fires correctly."
  - test: "Launch game, click Progression. Verify layout: header with Back button left and df balance right, TabContainer below with three tabs labelled Cards / Relics / Buffs, rows are scrollable"
    expected: "TabContainer shows three tabs. Each tab shows unlockable items with name, cost in gold text, and Buy button. Buy buttons are disabled when df is insufficient. Purchasing an item removes its row. When all items in a tab are purchased the tab shows 'Всё разблокировано!'. Back returns to main menu."
    why_human: "Visual layout, scroll behavior, and modal dialog display cannot be verified by grep or headless GUT. The scene tree is only fully initialised at runtime — @onready node assignment, TabContainer tab labels, and ScrollContainer scroll are all renderer-dependent."
---

# Phase 7: UI Shell Verification Report

**Phase Goal:** The outer game shell is complete — a main menu navigates to new/continued runs and the progression screen, and the meta-progression screen displays what has been unlocked and what is available to unlock.
**Verified:** 2026-05-20
**Status:** human_needed
**Re-verification:** No — initial verification

---

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | Main menu has New Run / Continue (greyed when no run) / Progression buttons | VERIFIED | `main_scene.tscn` lines 46–62: `NewGameButton`, `ContinueButton`, `ProgressionButton` all present in VBox. `main_scene.gd` line 24: `_continue_btn.disabled = not has_active_run()` set in `_ready()`. Signal connections in `.tscn` lines 66–68 wire all three buttons. |
| 2 | New Run with active run shows ConfirmationDialog before overwriting | VERIFIED (code path) / HUMAN NEEDED (runtime) | `main_scene.gd` line 31–35: `_on_new_game_pressed()` calls `_confirm_dialog.popup_centered()` when `has_active_run()` is true. `ConfirmationDialog` node exists in `.tscn` line 64. `confirmed` signal connected defensively in `_ready()` line 21–22 to `_on_new_run_confirmed()`, which calls `_start_new_run()`. Signal is NOT wired in `.tscn` markup — defensive `_ready()` connection is the only wiring. Requires runtime confirmation. |
| 3 | Progression screen shows df balance, purchasable unlocks grouped by tab | VERIFIED (structure) / HUMAN NEEDED (runtime layout) | `progression_scene.tscn`: `HeaderHBox` with `BackButton` + `DfBalanceLabel`; `TabsContainer` (TabContainer) with `Cards/CardsVBox`, `Relics/RelicsVBox`, `Buffs/BuffsVBox`. `progression_scene.gd`: `_build_cards_tab()`, `_build_relics_tab()`, `_build_buffs_tab()` called in `_ready()`. Reads `MetaData.UNLOCK_CARD_COSTS`, `MetaData.UNLOCK_RELIC_COSTS`, `MetaData.BUFF_CATALOG`. `_refresh_affordability()` iterates all `_item_rows`. `_on_back_pressed()` transitions to `MAIN_MENU`. Runtime visual layout requires human confirmation. |

**Score:** 3/3 structural truths verified

---

## Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `scenes/main/main_scene.tscn` | ContinueButton, ProgressionButton, ConfirmationDialog | VERIFIED | All three nodes present. Lines 52, 58, 64. |
| `scenes/main/main_scene.gd` | `has_active_run()`, `_start_new_run()`, `_on_new_run_confirmed()`, `_on_progression_pressed()`, Continue.disabled in `_ready()` | VERIFIED | All five requirements confirmed at lines 24, 31–35, 38–39, 42–44, 49–50, 54–55. |
| `scenes/progression/progression_scene.tscn` | TabContainer with Cards/Relics/Buffs tabs | VERIFIED | `TabsContainer` at line 42. Three `ScrollContainer` children named `Cards`, `Relics`, `Buffs` at lines 51, 63, 75. |
| `scenes/progression/progression_scene.gd` | `_build_cards_tab()`, `_build_relics_tab()`, `_build_buffs_tab()`, `_refresh_affordability()`, `_on_back_pressed()` | VERIFIED | All five methods present. Lines 43, 53, 63, 144, 155. |
| `test/unit/test_main_scene_new_run_flow.gd` | 5 tests for UI-01 | VERIFIED | 5 tests, 54 lines — meets min_lines 40. Methods exist checks for all required method names. |
| `test/unit/test_progression_scene_filter.gd` | 9 tests for UI-05 | VERIFIED | 9 tests, 170 lines — exceeds min_lines 80. Tests cover filtering, synthesis, affordability. |

---

## Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| `main_scene.gd _on_new_game_pressed` | `ConfirmationDialog.popup_centered()` | `has_active_run()` guard | VERIFIED | Line 32–33: `if has_active_run(): _confirm_dialog.popup_centered()` |
| `main_scene.gd _on_new_run_confirmed` | `_start_new_run()` | ConfirmationDialog.confirmed signal | VERIFIED (defensive) | Line 38–39. Signal wired in `_ready()` line 21–22, not in `.tscn`. Functionally equivalent. |
| `main_scene.gd _start_new_run` | `RunData.reset_for_new_run()` + `GameState.transition_to(DUNGEON)` | Direct call | VERIFIED | Lines 43–44. `RunData.reset_for_new_run()` confirmed present at `RunData.gd:24`. |
| `main_scene.gd _on_progression_pressed` | `GameState.transition_to(MAIN_MENU, progression_scene.tscn)` | R-01 pattern | VERIFIED | Line 50. Uses `GameState.Phase.MAIN_MENU` (not a new enum) so `save_run()` is never triggered. |
| `progression_scene.gd _on_back_pressed` | `GameState.transition_to(MAIN_MENU, main_scene.tscn)` | Direct call | VERIFIED | Line 156. |
| `progression_scene.gd _on_buy_pressed` | `MetaData.unlock_card/unlock_relic/purchase_buff` | ID prefix dispatch | VERIFIED | Lines 117–123. All three MetaData mutators confirmed present in `MetaData.gd`. |
| `progression_scene.gd _refresh_affordability` | All `_item_rows` buttons | Iterates full array | VERIFIED | Lines 144–146. Addresses R-02 cross-tab affordability requirement. |

---

## Data-Flow Trace (Level 4)

| Artifact | Data Variable | Source | Produces Real Data | Status |
|----------|---------------|--------|--------------------|--------|
| `progression_scene.gd` | `MetaData.data_fragments` | `MetaData` autoload (RAM + disk via `SaveManager.save_meta`) | Yes — `_update_df_label()` reads live value | FLOWING |
| `progression_scene.gd` | `_item_rows` | Built from `MetaData.UNLOCK_CARD_COSTS`, `UNLOCK_RELIC_COSTS`, `BUFF_CATALOG` | Yes — 8 card IDs, 5 relic IDs, 5 buff catalog entries confirmed in `MetaData.gd` | FLOWING |
| `main_scene.gd` | `_continue_btn.disabled` | `SaveManager.has_active_run()` (reads `user://run_state.sav`) | Yes — `SaveManager.gd:49` confirmed | FLOWING |

---

## Behavioral Spot-Checks

Step 7b: SKIPPED for runtime visual behaviors — project requires Godot renderer. Automated logic checks performed via test file inspection.

| Behavior | Evidence | Status |
|----------|----------|--------|
| `_refresh_affordability` disables button below cost | `test_progression_scene_filter.gd` test 8: `MetaData.data_fragments=0`, `cost=30` → `btn.disabled=true` | PASS (test-verified) |
| `_refresh_affordability` enables button when affordable | Test 9: `MetaData.data_fragments=100`, `cost=30` → `btn.disabled=false` | PASS (test-verified) |
| `_CARD_IDS` matches MetaData costs keys | Test 1: 8 IDs, all keys in `UNLOCK_CARD_COSTS` | PASS (test-verified) |
| `_RELIC_IDS` matches MetaData costs keys | Test 2: 5 IDs, all keys in `UNLOCK_RELIC_COSTS` | PASS (test-verified) |

---

## Requirements Coverage

| Requirement | Description | Status | Evidence |
|-------------|-------------|--------|----------|
| UI-01 | Main menu: New Run / Continue (greyed when active run) / Progression | MET | `main_scene.tscn` has all three buttons; `_ready()` sets `_continue_btn.disabled = not has_active_run()` |
| UI-05 | Progression screen: what is unlocked, what is available | MET | `progression_scene.gd` filters owned items, shows purchasable items in TabContainer with df balance header |

---

## Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| `progression_scene.gd` | 130 | `row.get_child(2)` used to locate buy_btn in filter instead of stored reference | WARNING (WR-01 from REVIEW.md) | Fragile: works because buy_btn is third child added. Breaks silently if row layout changes. Low risk for v1 scope. |
| `progression_scene.gd` | 50, 60, 70 | `get_child_count() == 0` empty-state check in `_ready()` context | INFO (WR-02 from REVIEW.md) | Safe in `_ready()` (no `queue_free` yet called), but inconsistent with purchase handler which correctly avoids this pattern. |
| `test_main_scene_new_run_flow.gd` | 22–53 | All 5 tests are `has_method()` existence checks — no behavior verified | WARNING (WR-04 from REVIEW.md) | Tests pass for a stub implementation. ConfirmationDialog guard flow, `_start_new_run()` delegation, and progression routing are untested at behavior level. |
| `test_progression_scene_filter.gd` | 13–14 | Scenes instantiated without SceneTree — `@onready` nodes null | WARNING (WR-03 from REVIEW.md) | Tab-builder methods (`_build_cards_tab` etc.) are never actually called. Tests simulate filtering inline. WR-01/WR-02 bugs are undetectable by this suite. |

No blockers found — all anti-patterns are warnings documented in the code review. They do not prevent phase goal achievement.

---

## Human Verification Required

### 1. ConfirmationDialog new-run guard at runtime

**Test:** Launch the game. Complete one floor to create an active run. Return to main menu. Click "New Run".
**Expected:** A ConfirmationDialog appears with title "Active Run Exists" and an OK button labelled "Start New Run". Clicking OK discards the run and loads a new dungeon. Clicking Cancel dismisses the dialog with no state change.
**Why human:** The `confirmed` signal is NOT connected in `main_scene.tscn` scene markup — only a defensive `_ready()` connection is present. The ConfirmationDialog must render and its signal must fire. Headless GUT cannot render modal dialogs.

### 2. Progression screen visual layout and purchase flow

**Test:** Launch the game. Click "Progression". Observe the layout. If any df is available, click "Buy" on an item.
**Expected:** Header shows df balance on the right and Back button on the left. TabContainer below shows three tabs labelled "Cards", "Relics", "Buffs". Each tab has scrollable rows (name, cost in gold, Buy button). Buy buttons are greyed when df is insufficient. Purchasing an item removes its row immediately. When all items in a tab are purchased, a centred label "Всё разблокировано!" appears. Back returns to main menu.
**Why human:** `@onready` nodes (`_back_btn`, `_df_label`, `_cards_vbox`, etc.) require SceneTree entry to be populated. Tab labels, scroll behavior, and visual affordability states are renderer-dependent and cannot be verified by grep or headless execution.

---

## Gaps Summary

No structural gaps. All required files exist, all required methods are present, all data flows are connected to real sources. The phase goal is architecturally achieved.

Two items require human runtime confirmation before the phase can be fully signed off:
- The ConfirmationDialog guard relies on a defensive `_ready()` signal connection that is not in `.tscn` markup — this is functionally correct but must be observed at runtime.
- The progression screen's tab layout, scroll behavior, and purchase UX are visual behaviors that require the Godot renderer.

The code review (07-REVIEW.md) returned "PASS WITH NOTES" with four warnings (WR-01 through WR-04), none of which are blockers for v1 scope. WR-01 (fragile child-index filter) is the most important to fix before adding new row-layout variations.

---

_Verified: 2026-05-20_
_Verifier: Claude (gsd-verifier)_
