---
phase: 07-ui-shell
reviewed: 2026-05-20T00:00:00Z
depth: standard
files_reviewed: 6
files_reviewed_list:
  - scenes/main/main_scene.tscn
  - scenes/main/main_scene.gd
  - scenes/progression/progression_scene.tscn
  - scenes/progression/progression_scene.gd
  - test/unit/test_main_scene_new_run_flow.gd
  - test/unit/test_progression_scene_filter.gd
findings:
  critical: 0
  warning: 4
  info: 3
  total: 7
status: issues_found
---

# Phase 07: Code Review Report

**Reviewed:** 2026-05-20
**Depth:** standard
**Files Reviewed:** 6
**Status:** issues_found

## Summary

Phase 7 adds a UI shell over Phase 6's MetaData/SaveManager API: a reworked main menu with a ConfirmationDialog new-run guard and a tabbed meta-progression screen. The overall architecture is sound. The autoload API surface is used correctly, `get_ok_button()` is called as a method (not a property), and the `GameState.Phase.MAIN_MENU` routing decision is correctly followed. No security vulnerabilities, no eval/shell calls, and no unsafe file I/O patterns were found.

Four warnings were found. The most impactful is a fragile child-index assumption in `_on_buy_pressed` that will silently break if the row layout changes. The remaining issues are an inconsistent empty-state check strategy in the tab builders, test-tree isolation failures, and hollow test coverage that verifies method existence rather than actual behavior.

---

## Warnings

### WR-01: `_on_buy_pressed` filters `_item_rows` by child index instead of stored reference

**File:** `scenes/progression/progression_scene.gd:130`

**Issue:**
The filter that removes the purchased row from `_item_rows` uses `row.get_child(2)` to locate the button:

```gdscript
_item_rows = _item_rows.filter(func(e): return e["btn"] != row.get_child(2))
```

`_item_rows` stores the `buy_btn` reference directly (line 100). The correct key to filter on is that stored reference, not a child-index lookup. The current code works only because `buy_btn` happens to be the third child added (index 2). If a separator, icon, or any other node is ever inserted before the button, `row.get_child(2)` returns the wrong node, the filter removes nothing from `_item_rows`, and the purchased row remains in the affordability refresh loop forever — producing calls on a freed button node and potential crashes.

**Fix:**
Pass the `buy_btn` reference directly into the buy handler so the filter can compare against it without relying on index:

```gdscript
# In _add_item_row, bind buy_btn explicitly:
buy_btn.pressed.connect(_on_buy_pressed.bind(id, cost, buy_btn, row, vbox))

# Update signature:
func _on_buy_pressed(id: String, cost: int, btn: Button, row: HBoxContainer, vbox: VBoxContainer) -> void:
    ...
    _item_rows = _item_rows.filter(func(e): return e["btn"] != btn)
    row.queue_free()
```

This eliminates the implicit layout dependency entirely.

---

### WR-02: Tab-builder empty-state check uses `get_child_count()` — inconsistent with the project's own stated pitfall

**File:** `scenes/progression/progression_scene.gd:50, 60, 70`

**Issue:**
The three tab-builder functions (`_build_cards_tab`, `_build_relics_tab`, `_build_buffs_tab`) all check for empty state using the node count method the code itself warns against:

```gdscript
if _cards_vbox.get_child_count() == 0:   # line 50
if _relics_vbox.get_child_count() == 0:  # line 60
if _buffs_vbox.get_child_count() == 0:   # line 70
```

The inline comment at line 129 explicitly states that `get_child_count()` cannot be trusted because `queue_free` is deferred. In `_ready()` no `queue_free` has been called, so these specific calls are safe today. However:

1. The code sets up a conceptual inconsistency: the pattern is prohibited in one place but used in three adjacent places without explanation.
2. If any future refactor calls `_build_*_tab()` after a `queue_free` (e.g., to rebuild a tab on refresh), the checks will give wrong results silently.

The comment at line 128–129 already identifies the correct approach: use `_item_rows.filter()` to count items by vbox reference.

**Fix:**
Replace the three `get_child_count()` empty-state checks with `_item_rows.filter()` to match the purchase-handler pattern and eliminate the inconsistency:

```gdscript
func _build_cards_tab() -> void:
    for i in _CARD_IDS.size():
        ...
    var cards_remaining := _item_rows.filter(func(e): return e["vbox"] == _cards_vbox)
    if cards_remaining.is_empty():
        _add_empty_label(_cards_vbox)
```

Apply the same change to `_build_relics_tab` and `_build_buffs_tab`.

---

### WR-03: Test scenes instantiated without a SceneTree — `@onready` nodes are null; tests that call scene logic will crash or silently pass on `null`

**File:** `test/unit/test_progression_scene_filter.gd:13-14` and `test/unit/test_main_scene_new_run_flow.gd:18-19`

**Issue:**
Both test files create scene instances with `ClassName.new()` and never add them to the scene tree:

```gdscript
func _make_scene() -> Node:
    var scene := ProgressionScene.new()
    return scene  # never add_child_autoqfree(scene) or add_child(scene)
```

In Godot 4, `@onready` variables are only resolved when a node enters the SceneTree. Until then they are `null`. Specifically:
- `progression_scene.gd` has five `@onready` vars (`_back_btn`, `_df_label`, `_cards_vbox`, `_relics_vbox`, `_buffs_vbox`).
- `main_scene.gd` has four `@onready` vars (`_new_game_btn`, `_continue_btn`, `_progression_btn`, `_confirm_dialog`).

Tests 8 and 9 in `test_progression_scene_filter.gd` call `scene._refresh_affordability()` on an instance whose `_item_rows` was manually populated (bypassing `_ready()`). These tests pass because `_refresh_affordability()` iterates only `_item_rows` without touching `@onready` nodes. However, any test that calls `_ready()` directly or exercises methods that touch `_cards_vbox`, `_df_label`, etc. will crash with a null dereference. The test suite is currently safe by accident — the tests for tab filtering (tests 3, 4) simulate logic by reimplementing the filter inline rather than calling `_build_cards_tab()` directly, precisely to avoid this crash.

This means the tests do not actually exercise `_build_cards_tab()`, `_build_relics_tab()`, or `_build_buffs_tab()` — the methods with the WR-01 and WR-02 bugs above go completely untested.

**Fix:**
Either:
1. Add the scene to the tree using GUT's `add_child_autoqfree(scene)` before calling any method that accesses `@onready` nodes, providing a proper integration test context.
2. Separate pure logic (filter counts, name synthesis) into tree-independent helper functions and test those. The current test structure already does this for some tests but not consistently.

For the tab-builder tests in particular, use option 1 so `_build_cards_tab()` is actually called and WR-01/WR-02 would be caught by tests.

---

### WR-04: `test_main_scene_new_run_flow.gd` — all 5 tests are pure existence checks; no behavior is verified

**File:** `test/unit/test_main_scene_new_run_flow.gd:22-53`

**Issue:**
Every test in this file consists of `has_method()` assertions only:

```gdscript
assert_true(scene.has_method("has_active_run"), ...)
assert_true(scene.has_method("_on_progression_pressed"), ...)
assert_true(scene.has_method("_start_new_run"), ...)
assert_true(scene.has_method("_on_new_run_confirmed"), ...)
assert_true(scene.has_method("_on_continue_pressed"), ...)
```

These tests confirm method names exist, which is satisfied by pasting an empty stub. None of the key behaviors described in the test comments (and required by UI-01 acceptance criteria) are actually verified:

- Whether `_on_progression_pressed` transitions to `GameState.Phase.MAIN_MENU` and not some other phase (R-01 guard is stated but untested).
- Whether `_on_new_game_pressed` calls `_confirm_dialog.popup_centered()` when `has_active_run()` returns true.
- Whether `_start_new_run` calls `RunData.reset_for_new_run()` before the scene transition.
- Whether `_on_new_run_confirmed` actually delegates to `_start_new_run()` (the wiring, not the method name).

A rename of any method would break real behavior but only change one `has_method()` call in a test that otherwise still passes.

**Fix:**
Replace existence checks with behavioral assertions using GUT doubles/stubs for `SaveManager` and `GameState`. At minimum, test the conditional guard in `_on_new_game_pressed`:

```gdscript
func test_new_game_without_active_run_transitions_to_dungeon() -> void:
    # Stub SaveManager.has_active_run() -> false
    # Call scene._on_new_game_pressed()
    # Assert GameState.current_phase == GameState.Phase.DUNGEON
```

Mocking autoloads in GUT requires `double()` or replacing node references; this is achievable within the existing headless test setup.

---

## Info

### IN-01: `ConfirmationDialog` has no `canceled` signal handler — cancel flow is unconfirmed but acceptable

**File:** `scenes/main/main_scene.gd:21-22`, `scenes/main/main_scene.tscn:64`

**Issue:**
`ConfirmationDialog` emits both `confirmed` and `canceled` signals. Only `confirmed` is connected. When the player dismisses the dialog via the Cancel button or the close button, nothing happens — the dialog closes and the player returns to the main menu with no side effects. This is the correct desired behavior for a destructive-action guard, but it is not explicitly documented or tested. If future changes expect a specific UI state reset after cancellation (e.g., disabling a spinner or restoring button state), the missing `canceled` handler would be a silent omission.

**Fix:**
No code change required unless a canceled state requires cleanup. Consider adding an inline comment in `_ready()` acknowledging that the `canceled` signal is intentionally unhandled:

```gdscript
## canceled signal intentionally unconnected: dialog.hide() is called automatically.
## No state to reset on cancel — player stays on main menu.
```

---

### IN-02: `_CARD_IDS` and `_RELIC_IDS` are `const` but accessed as instance properties in tests

**File:** `test/unit/test_progression_scene_filter.gd:31, 43`

**Issue:**
Tests access `scene._CARD_IDS` and `scene._RELIC_IDS` as instance properties. In GDScript 4, `const` values declared at the class level are class-scoped constants, not instance variables. Accessing them via an instance reference (`scene._CARD_IDS`) works in practice because GDScript resolves constants through the instance's class, but it obscures that these are constants. The test comment on line 29 acknowledges this with "GUT allows reading class constants from an instance." The tests still pass but the idiom can confuse readers who expect `const` to require class-level access.

**Fix:**
Access constants via the class type reference in tests for clarity:

```gdscript
var card_ids: Array = ProgressionScene._CARD_IDS
```

This is a style note, not a correctness issue.

---

### IN-03: `after_each` resets `MetaData` by direct field assignment — bypasses `populate_from_save`, may leave stale state on failure

**File:** `test/unit/test_progression_scene_filter.gd:17-22`

**Issue:**
The `after_each` hook resets MetaData state by assigning directly to fields:

```gdscript
MetaData.data_fragments = 0
MetaData.unlocked_cards = []
MetaData.unlocked_relics = []
MetaData.permanent_buffs = {}
```

This does not reset `MetaData.run_count` (which is not used by any test here, but is part of the autoload state). More importantly, if a test mutates MetaData via `unlock_card()` or `purchase_buff()`, these mutators call `SaveManager.save_meta(self)` — which writes to `user://meta.sav` on disk. The `after_each` hook resets in-memory state but does not delete the file, leaving a dirty save on disk that could affect other test runs or the development environment. This is the same issue documented in `test_meta_data.gd` and `test_save_manager.gd`.

**Fix:**
Add `SaveManager.delete_meta_if_exists()` (or equivalent) to the teardown, or stub `SaveManager.save_meta` in tests that trigger purchases. At minimum, add `SaveManager` cleanup to `after_each`:

```gdscript
func after_each() -> void:
    MetaData.data_fragments = 0
    MetaData.unlocked_cards = []
    MetaData.unlocked_relics = []
    MetaData.permanent_buffs = {}
    # Clean up disk state written by MetaData mutators during test:
    if FileAccess.file_exists("user://meta.sav"):
        DirAccess.remove_absolute(ProjectSettings.globalize_path("user://meta.sav"))
```

---

## Verdict

**PASS WITH NOTES**

No blockers. The implementation is structurally correct and production-safe for v1 scope. Ship with awareness of the four warnings:

- **WR-01** should be fixed before adding any new row-layout variations — the child-index assumption is a silent time bomb.
- **WR-02** is a maintenance consistency issue; fix alongside WR-01.
- **WR-03** and **WR-04** mean the test suite gives false confidence: the critical tab-builder logic (including the WR-01/WR-02 bugs) has no test coverage. The tests will not catch a regression in purchase flow behavior.

---

_Reviewed: 2026-05-20_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
