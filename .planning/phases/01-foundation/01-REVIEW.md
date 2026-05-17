---
phase: 01-foundation
reviewed: 2026-05-17T00:00:00Z
depth: standard
files_reviewed: 15
files_reviewed_list:
  - scripts/autoloads/Events.gd
  - scripts/autoloads/GameState.gd
  - scripts/autoloads/RunData.gd
  - scripts/autoloads/MetaData.gd
  - scripts/autoloads/SaveManager.gd
  - scripts/autoloads/CardRegistry.gd
  - scripts/resources/card_data.gd
  - scripts/resources/card_effect.gd
  - scripts/resources/effects/damage_effect.gd
  - test/unit/test_card_data.gd
  - test/unit/test_damage_effect.gd
  - test/unit/test_save_manager.gd
  - project.godot
  - scenes/test_tilemap.tscn
  - .gutconfig.json
findings:
  critical: 4
  warning: 5
  info: 3
  total: 12
status: issues_found
---

# Phase 01: Code Review Report

**Reviewed:** 2026-05-17
**Depth:** standard
**Files Reviewed:** 15
**Status:** issues_found

## Summary

Phase 1 lays the autoload backbone (Events, GameState, RunData, MetaData, SaveManager, CardRegistry), two resource types, one concrete effect, and the test suite. The architecture choices are broadly sound: the Resource/Scene split is respected, autoloads are kept lean, and the save schema correctly avoids storing Resource objects. However, four blockers exist: a silent data-loss path in `load_run()` / `load_meta()` when `file.get_var()` returns `null`; a type-safety hole in `MetaData.populate_from_save()` that will crash at runtime; a missing `file.close()` that leaves file handles open for the entire session; and a test that uses the global `RunData` singleton as mutable shared state without a `before_each` reset, creating test-order dependence. Several warnings and info items follow.

---

## Critical Issues

### CR-01: `load_run()` / `load_meta()` silently return `null` when the save file is corrupt or empty

**File:** `scripts/autoloads/SaveManager.gd:34` and `scripts/autoloads/SaveManager.gd:61`

**Issue:** `file.get_var()` returns `null` when the file is empty, truncated, or the stored bytes are not a valid Godot variant. Both `load_run()` and `load_meta()` return whatever `get_var()` produces with no null-check. Every caller that receives `null` and then passes it to `populate_from_save(data: Dictionary)` will crash immediately because GDScript does not silently coerce `null` to `Dictionary` at a typed parameter boundary. Corrupt saves — which happen naturally on mobile/desktop power-loss — will hard-crash the game on the next boot.

**Fix:**
```gdscript
func load_run() -> Dictionary:
    if not FileAccess.file_exists(RUN_SAVE_PATH):
        return {}
    var file := FileAccess.open(RUN_SAVE_PATH, FileAccess.READ)
    if file == null:
        push_error("SaveManager: could not open run save for reading")
        return {}
    var data = file.get_var()
    file.close()
    if not data is Dictionary:
        push_error("SaveManager: run save is corrupt or empty — resetting")
        return {}
    return data

# Apply the same pattern to load_meta().
```

---

### CR-02: `MetaData.populate_from_save()` uses direct Dictionary assignment for typed `Array[String]` fields — will crash at runtime

**File:** `scripts/autoloads/MetaData.gd:12-13`

**Issue:** Lines 12–13 assign the return value of `data.get(...)` directly to `unlocked_cards` and `unlocked_relics`, which are declared `Array[String]`. `RunData.populate_from_save()` correctly uses `.assign()` for the same pattern (with a comment explaining why), but `MetaData.populate_from_save()` omits it. When a save file is loaded, `file.get_var()` returns untyped `Array` objects. Assigning an untyped `Array` to a typed `Array[String]` field raises a runtime type error in Godot 4 GDScript. The bug is currently masked because no save files exist in Phase 1, but it will surface the moment a meta save is written and reloaded.

**Fix:**
```gdscript
func populate_from_save(data: Dictionary) -> void:
    unlocked_cards.assign(data.get("unlocked_cards", []))   # was: = data.get(...)
    unlocked_relics.assign(data.get("unlocked_relics", []))  # was: = data.get(...)
    permanent_buffs = data.get("permanent_buffs", {})
    run_count = data.get("run_count", 0)
```

---

### CR-03: `FileAccess` handles are never closed — resource leak across all four I/O methods

**File:** `scripts/autoloads/SaveManager.gd:10-25` (save_run), `27-34` (load_run), `42-52` (save_meta), `54-61` (load_meta)

**Issue:** None of the four methods call `file.close()`. In Godot 4, `FileAccess` does not automatically flush and close when the variable goes out of scope (unlike a Python `with` block). For write operations this is especially dangerous: if the game exits abnormally after `save_run()` returns but before GDScript's garbage collector finalises the `FileAccess` object, the file may be left in a partially-written state, producing corrupt saves that trigger CR-01. For read operations the file descriptor is held open for the lifetime of the autoload (i.e., the entire game session).

**Fix:** Call `file.close()` before every `return` in each method:
```gdscript
func save_run(run_data: RunData) -> void:
    var file := FileAccess.open(RUN_SAVE_PATH, FileAccess.WRITE)
    if file == null:
        push_error("SaveManager: could not open run save for writing: " + str(FileAccess.get_open_error()))
        return
    file.store_var({ ... })
    file.close()   # ADD THIS

func load_run() -> Dictionary:
    ...
    var data = file.get_var()
    file.close()   # ADD THIS
    ...
```

---

### CR-04: Test state contamination — `RunData` singleton is mutated without reset in `before_each`

**File:** `test/unit/test_save_manager.gd:23-89`

**Issue:** Multiple tests write directly to the global `RunData` singleton (`RunData.hp = 45`, `RunData.deck = ["strike", ...]`) but there is no `before_each()` that resets `RunData` to a clean state before each test. `after_each()` deletes the save files but does not restore `RunData`'s fields. This means the test run order determines test outcomes:

- `test_populate_from_save_applies_loaded_data_to_run_data` sets `RunData.deck = ["strike"]`, then saves and reloads. If `test_save_run_and_load_run_preserves_all_fields` ran first and left `RunData.deck = ["strike", "defend", "bash"]`, the intermediate save written in the second test is clean — but if tests run in the opposite order, residual field values from prior tests can bleed into later assertions.
- `test_has_active_run_false_when_no_save_exists` relies on no save file being present, but if `after_each` is skipped due to an earlier test error, this assertion will fail incorrectly.

**Fix:** Add a `before_each()` that calls `RunData.reset_for_new_run()` and resets `MetaData` to known-good defaults:
```gdscript
func before_each() -> void:
    RunData.reset_for_new_run()
    MetaData.unlocked_cards = []
    MetaData.unlocked_relics = []
    MetaData.permanent_buffs = {}
    MetaData.run_count = 0
```

---

## Warnings

### WR-01: `load_run()` / `load_meta()` return an untyped value — return type annotation is missing

**File:** `scripts/autoloads/SaveManager.gd:27` and `54`

**Issue:** Both functions return `Dictionary` in all code paths, but neither declares `-> Dictionary` in its signature. This suppresses GDScript's static type checker for all callers, meaning a future refactor that accidentally returns a wrong type will produce a runtime crash instead of a compile-time warning. The pattern is inconsistent with `has_active_run() -> bool` in the same file.

**Fix:**
```gdscript
func load_run() -> Dictionary:
func load_meta() -> Dictionary:
```

---

### WR-02: `GameState.transition_to()` swallows invalid `scene_path` silently

**File:** `scripts/autoloads/GameState.gd:11-14`

**Issue:** When `scene_path` is provided but the file does not exist, `change_scene_to_file()` will emit an error in the Godot editor log but will not propagate an error back to the caller, and `current_phase` has already been updated to the new phase before the scene load attempt. This leaves the game in an inconsistent state where `current_phase` says `DUNGEON` but the scene tree still shows the previous scene. Because `transition_to()` has no return value and no error signal, callers have no way to detect or recover from this failure.

**Fix:** At minimum, validate the path before changing `current_phase`:
```gdscript
func transition_to(phase: Phase, scene_path: String = "") -> void:
    if scene_path != "" and not ResourceLoader.exists(scene_path):
        push_error("GameState.transition_to: scene_path does not exist: " + scene_path)
        return
    current_phase = phase
    if scene_path != "":
        get_tree().change_scene_to_file(scene_path)
```

---

### WR-03: `CardRegistry.get_card()` return type is `CardData` but can return `null` — callers will not be warned by the type checker

**File:** `scripts/autoloads/CardRegistry.gd:13-14`

**Issue:** The function is annotated `-> CardData` but returns `null` when the ID is not found (`_cards.get(id, null)`). In Godot 4 GDScript, a `-> CardData` return type does not include `null` unless the type is declared nullable (`-> CardData` in strict mode is not nullable). This means the static analyser will not flag call sites that use the return value without a null-check, yet the call will crash if the ID is unregistered. The doc comment says "callers must null-check the return value", but static analysis does not enforce this — any caller that skips the check will crash silently.

**Fix:** Declare the return type as nullable to make the contract explicit and get a compiler assist:
```gdscript
func get_card(id: String) -> CardData:   ## keep as-is for Godot 4 compatibility
```
In Godot 4 strict mode or when `@warning_ignore` is not suppressed, prefer returning an `Optional`-style wrapper or document clearly that callers must use `if card != null`. At minimum, add a `push_warning` at the call site to surface unregistered IDs during development:
```gdscript
func get_card(id: String) -> CardData:
    var card: CardData = _cards.get(id, null)
    if card == null:
        push_warning("CardRegistry.get_card: unregistered card id: " + id)
    return card
```

---

### WR-04: `DamageEffect.apply()` accesses `context.target` via property access after a null-check on `context.get("target")` — inconsistent access pattern

**File:** `scripts/resources/effects/damage_effect.gd:10-13`

**Issue:** Line 10 uses `context.get("target")` (safe dictionary access that returns `null` if the key is missing) to check for null. But line 13 uses `context.target` (direct property access) to call `take_damage()`. If the key `"target"` is absent entirely from the dictionary, `context.get("target") == null` evaluates to `true` and the guard fires correctly. However, if a future caller passes a `context` without the `"target"` key at all AND the null-guard logic changes, the direct `context.target` access on line 13 would raise a `Invalid get index 'target' on base 'Dictionary'` error. This is fragile: the two access styles should be consistent.

**Fix:** Use a local variable for consistency and safety:
```gdscript
func apply(context: Dictionary) -> void:
    var target = context.get("target")
    if target == null:
        push_error("DamageEffect.apply: context.target is null")
        return
    target.take_damage(amount)
```

---

### WR-05: `RunData.reset_for_new_run()` uses `randi()` which is not seeded — violates the project's "Do Not Use Godot's Built-In Random Without Seeding" rule

**File:** `scripts/autoloads/RunData.gd:23`

**Issue:** CLAUDE.md explicitly states "Do Not Use Godot's Built-In Random Without Seeding". `randi()` uses the engine's global random state, which is seeded from system time by default. During automated testing this produces non-deterministic `dungeon_seed` values each run, making dungeon reproduction impossible without a saved seed. The project intends to support reproducible runs via `dungeon_seed`, but the seed used to generate it is itself not recorded.

**Fix:** Use `randi_range()` or generate the seed via a seeded `RandomNumberGenerator` instance, and expose the seed source so tests can inject a deterministic value:
```gdscript
## In production: generate a seed from the system and record it.
## Store the seed so the run can be reproduced from it.
dungeon_seed = randi()  ## acceptable IF the intent is "random each run"
```
If the intent is reproducibility for debugging, consider accepting the seed as a parameter:
```gdscript
func reset_for_new_run(starting_hp: int = 80, seed: int = -1) -> void:
    ...
    dungeon_seed = seed if seed >= 0 else randi()
```

---

## Info

### IN-01: `test_tilemap.tscn` references a tileset asset that does not exist in the repository

**File:** `scenes/test_tilemap.tscn:3`

**Issue:** The scene references `res://data/tilesets/test_tileset.tres` as an external resource. If this `.tres` file is not present (e.g., not committed to git), Godot will print an error on load and the `TileMapLayer` will have no tile set. This is a dev-time annoyance but will cause the scene to fail silently if used in a test.

**Fix:** Either commit `data/tilesets/test_tileset.tres`, or convert the scene to use a built-in tileset resource so it has no external dependency.

---

### IN-02: `SaveManager` has no `delete_meta()` method — test cleanup workarounds the API directly

**File:** `test/unit/test_save_manager.gd:15-17` and `scripts/autoloads/SaveManager.gd`

**Issue:** `after_each()` in the test file manually constructs the `user://meta.sav` path and calls `DirAccess.remove_absolute()` because `SaveManager` exposes no `delete_meta()` method. This means: (a) the meta save path is duplicated between `SaveManager` and the test (a future rename breaks only the test, silently), and (b) tests reach around the API boundary they are supposed to test. The comment acknowledges this is a Phase 1 limitation.

**Fix:** Add a `delete_meta()` method to `SaveManager` symmetric with `delete_run()`:
```gdscript
func delete_meta() -> void:
    DirAccess.remove_absolute(ProjectSettings.globalize_path(META_SAVE_PATH))
```

---

### IN-03: `.gutconfig.json` does not configure `gut_output_dir` — test output files may accumulate in the project root

**File:** `.gutconfig.json`

**Issue:** GUT 9.x writes test result files (XML JUnit output, HTML report) to a default location when `gut_output_dir` is not set. Without configuring this, test artefacts may appear in the project root and need to be manually excluded from version control. Additionally, `log_level: 1` (minimal logging) makes it harder to diagnose test failures in CI — consider `log_level: 2` for CI runs.

**Fix:** Add output configuration:
```json
{
    "dirs": ["res://test/unit/"],
    "double_strategy": "SCRIPT_ONLY",
    "include_subdirs": true,
    "log_level": 1,
    "prefix": "test_",
    "should_exit": true,
    "suffix": ".gd",
    "gut_output_dir": "res://.gut_output"
}
```
Add `.gut_output/` to `.gitignore`.

---

_Reviewed: 2026-05-17_
_Reviewer: Claude (gsd-code-reviewer)_
_Depth: standard_
