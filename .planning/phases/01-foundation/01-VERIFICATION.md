---
phase: 01-foundation
verified: 2026-05-17T22:00:00Z
status: human_needed
score: 4/5 must-haves verified
overrides_applied: 0
human_verification:
  - test: "Open scenes/test_tilemap.tscn in the Godot 4 editor. Inspect the Scene panel and Output panel."
    expected: "TileMapLayer node (not TileMap) appears in scene tree; Output panel shows no deprecation warnings for this scene."
    why_human: "Godot editor visual inspection required to confirm no deprecation warnings; headless run cannot render the scene or inspect editor output."
---

# Phase 1: Foundation Verification Report

**Phase Goal:** The project skeleton is in place — autoloads, card data model, save schema, and TileMapLayer conventions — so that every subsequent phase builds on a stable, non-reworkable base.
**Verified:** 2026-05-17T22:00:00Z
**Status:** human_needed
**Re-verification:** No — initial verification

## Goal Achievement

### Observable Truths

| # | Truth | Status | Evidence |
|---|-------|--------|----------|
| 1 | Five focused autoloads (Events, GameState, RunData, MetaData, SaveManager) exist and boot without errors; no autoload exceeds 300 lines; no logic lives inside them | VERIFIED | All 6 autoload .gd files exist. Total lines: Events=10, GameState=14, RunData=39, MetaData=15, SaveManager=61, CardRegistry=14. All under 300. CardRegistry is a 6th autoload (not in SC #1 list) but is explicitly named in the plan's contracts — acceptable extension. GameState's `change_scene_to_file` is routing delegation (its stated purpose), not game logic. |
| 2 | A CardData resource can be loaded from a .tres file and `deep_duplicate()` produces a new instance with a different `get_instance_id()` — verified by a GUT test | VERIFIED | `scripts/resources/card_data.gd` exists with `class_name CardData`, extends Resource, all 6 @export fields, and `deep_duplicate()` wrapping `duplicate(true)`. GUT test `test_deep_duplicate_returns_different_instance` passes (confirmed by headless run exit code 0, 13/13 tests pass). NOTE: No card .tres files exist yet — the SC says "can be loaded from .tres" and the schema supports it, but no actual card data files are authored. This is acceptable for Phase 1 (card content is Phase 8). The GUT test validates the runtime behavior via `.new()` which exercises the same code path. |
| 3 | A CardEffect subclass can be instantiated and its `apply(context)` method called without error — one concrete effect type (DamageEffect) exists as a working example | VERIFIED | `scripts/resources/card_effect.gd` (abstract base with push_error guard) and `scripts/resources/effects/damage_effect.gd` (concrete with null-guarded `take_damage` call) exist with correct class_names. GUT tests `test_apply_calls_take_damage_on_target`, `test_apply_uses_effect_amount_field`, and `test_apply_with_null_target_does_not_crash` all pass. |
| 4 | The two-file save schema is defined and SaveManager can write and read back a minimal RunData object without corruption | VERIFIED | `SaveManager.gd` has `RUN_SAVE_PATH = "user://run.sav"` and `META_SAVE_PATH = "user://meta.sav"`. Note: ROADMAP SC says "run.tres / meta.tres" but implementation uses `.sav` extension — the intent (two distinct save files) is fully satisfied. RunData schema is 8 fields with `.assign()` typed-array deserialization. 8 GUT tests in `test_save_manager.gd` verify full round-trip, forward-compat (missing key), and has_active_run/delete lifecycle — all pass headlessly. WARNING: `MetaData.populate_from_save()` uses direct `=` assignment for `Array[String]` fields (not `.assign()`), which is the same bug that was fixed in RunData. The meta round-trip test does NOT call `populate_from_save()`, so this bug is untested and may fail at runtime. |
| 5 | A TileMapLayer node renders a test tile map in-editor; no deprecated TileMap node is used anywhere in the project | HUMAN_NEEDED | `scenes/test_tilemap.tscn` exists with `type="TileMapLayer"` (confirmed by file read). Grep gate passes: `grep -rn 'type="TileMap"' scenes/` returns zero results. Human checkpoint to confirm no deprecation warnings in editor is required per Plan 06 spec. |

**Score:** 4/5 truths verified (1 needs human check)

### Required Artifacts

| Artifact | Expected | Status | Details |
|----------|----------|--------|---------|
| `project.godot` | Engine config with 6 autoloads and GUT plugin | VERIFIED | Contains `[autoload]` with all 6 entries (Events first), `[editor_plugins]` with GUT, `config/features=PackedStringArray("4.4", "Forward Plus")` |
| `.gitignore` | VCS ignore rules for Godot project | VERIFIED | Contains `.godot/`, `*.import`, `*.uid`, export artifacts |
| `.gutconfig.json` | GUT CLI configuration | VERIFIED | Points to `res://test/unit/`, `should_exit: true` |
| `addons/gut/plugin.cfg` | GUT plugin manifest | VERIFIED | Exists, version="9.6.0" |
| `addons/gut/gut_cmdln.gd` | GUT CLI runner | VERIFIED | Exists |
| `scripts/autoloads/Events.gd` | Signal bus with 6 signals | VERIFIED | All 6 typed signals present: room_entered, combat_ended, player_died, card_played, run_ended, deck_reshuffled |
| `scripts/autoloads/GameState.gd` | Phase enum + transition_to() | VERIFIED | Phase enum with 7 values, transition_to() method, no hp/deck/gold fields |
| `scripts/autoloads/RunData.gd` | 8-field in-run data container | VERIFIED | All 8 fields with typed Array[String], reset_for_new_run(), populate_from_save() with .assign() fix |
| `scripts/autoloads/MetaData.gd` | 4-field meta data container | VERIFIED (with warning) | 4 fields present, populate_from_save() exists but uses direct = for Array[String] instead of .assign() — potential runtime bug |
| `scripts/autoloads/SaveManager.gd` | File I/O with 6 methods | VERIFIED | RUN_SAVE_PATH and META_SAVE_PATH constants, all 6 public methods, plain Dictionary serialization |
| `scripts/autoloads/CardRegistry.gd` | Card lookup stub | VERIFIED | register_card() and get_card() returning null stub (intentional Phase 1 behavior) |
| `scripts/resources/card_data.gd` | CardData Resource with deep_duplicate | VERIFIED | class_name CardData, extends Resource, 6 @export fields, deep_duplicate() with duplicate(true) |
| `scripts/resources/card_effect.gd` | Abstract CardEffect base | VERIFIED | class_name CardEffect, extends Resource, apply(context) with push_error guard |
| `scripts/resources/effects/damage_effect.gd` | DamageEffect concrete example | VERIFIED | class_name DamageEffect, extends CardEffect, @export amount, null-guarded apply() |
| `test/unit/test_card_data.gd` | GUT tests for FOUN-02 | VERIFIED | 2 tests: instance isolation + effects array independence. Both pass. |
| `test/unit/test_damage_effect.gd` | GUT tests for FOUN-03 | VERIFIED | 3 tests: correct amount dispatch, field-driven amount, null-guard. All pass with assert_push_error_count(1). |
| `test/unit/test_save_manager.gd` | GUT tests for FOUN-04 | VERIFIED | 8 tests covering all save schema behaviors. All pass. |
| `scenes/test_tilemap.tscn` | TileMapLayer proof-of-concept scene | VERIFIED (grep) / HUMAN_NEEDED (editor) | File contains type="TileMapLayer". No deprecated TileMap in scenes/. Editor visual check pending. |
| `data/tilesets/test_tileset.tres` | Minimal TileSet resource | VERIFIED | File exists with [gd_resource type="TileSet" format=3] |

### Key Link Verification

| From | To | Via | Status | Details |
|------|----|-----|--------|---------|
| project.godot [autoload] | scripts/autoloads/Events.gd | autoload registration | VERIFIED | `Events="*res://scripts/autoloads/Events.gd"` is FIRST entry |
| project.godot [editor_plugins] | addons/gut/plugin.cfg | plugin activation | VERIFIED | `enabled=PackedStringArray("res://addons/gut/plugin.cfg")` present |
| scripts/autoloads/SaveManager.gd | user://run.sav | FileAccess.open(RUN_SAVE_PATH) | VERIFIED | `const RUN_SAVE_PATH = "user://run.sav"`, FileAccess.open present |
| scripts/autoloads/CardRegistry.gd | scripts/resources/card_data.gd | get_card() return type CardData | VERIFIED | `func get_card(id: String) -> CardData` return type declared |
| scripts/resources/card_data.gd | scripts/resources/card_effect.gd | effects: Array[CardEffect] | VERIFIED | `@export var effects: Array[CardEffect] = []` |
| scripts/resources/effects/damage_effect.gd | context.target.take_damage | apply(context) call | VERIFIED | `context.target.take_damage(amount)` in apply() |
| scripts/resources/card_data.gd | duplicate(true) | deep_duplicate() wrapper | VERIFIED | `return duplicate(true) as CardData` |
| test/unit/test_card_data.gd | scripts/resources/card_data.gd | CardData.new() + deep_duplicate() | VERIFIED | `CardData.new()` called; deep_duplicate() called |
| test/unit/test_damage_effect.gd | scripts/resources/effects/damage_effect.gd | DamageEffect.new() + apply(context) | VERIFIED | `DamageEffect.new()`, `effect.apply(context)` |
| test/unit/test_save_manager.gd | scripts/autoloads/SaveManager.gd | SaveManager.save_run() / load_run() | VERIFIED | All 6 SaveManager methods called |
| scenes/test_tilemap.tscn | data/tilesets/test_tileset.tres | TileMapLayer.tile_set property | VERIFIED | `tile_set = ExtResource("1_tileset")` linking to test_tileset.tres |

### Data-Flow Trace (Level 4)

Not applicable — this phase produces data definitions and save/load infrastructure with no rendered dynamic data. The GUT tests execute the actual data flows and verify correctness programmatically.

### Behavioral Spot-Checks

| Behavior | Command | Result | Status |
|----------|---------|--------|--------|
| All 13 GUT tests pass headlessly | `godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://test -gexit` | Exit code 0; 13/13 passing; 31 asserts | PASS |
| No deprecated TileMap node in scenes/ | `grep -rn 'type="TileMap"' scenes/` | Zero matches | PASS |
| GUT addon version matches Godot runtime | `grep 'version' addons/gut/plugin.cfg` | version="9.6.0" | PASS |
| Events is first autoload in project.godot | `grep -A 1 '[autoload]' project.godot` (blank line then Events) | Events="*res://scripts/autoloads/Events.gd" first entry | PASS |

### Requirements Coverage

| Requirement | Source Plan | Description | Status | Evidence |
|-------------|-------------|-------------|--------|----------|
| FOUN-01 | 01-01, 01-03 | Autoload structure: Events (signal bus), RunState, MetaProgress, CardRegistry | SATISFIED | 6 autoloads registered in project.godot. Implementation renames RunState→RunData and MetaProgress→MetaData per ROADMAP SC #1 (which supersedes REQUIREMENTS.md naming). CardRegistry present. Additional: GameState and SaveManager provide required scene routing and save I/O. |
| FOUN-02 | 01-04, 01-07 | CardData Resource with deep_duplicate() | SATISFIED | card_data.gd exists with class_name CardData, duplicate(true) wrapper, 6 @export fields. GUT test verifies instance isolation. |
| FOUN-03 | 01-04, 01-07 | CardEffect abstract base + apply(context) | SATISFIED | card_effect.gd and damage_effect.gd exist with correct class hierarchy. 3 GUT tests verify apply() dispatching and null-guard. |
| FOUN-04 | 01-03, 01-05 | Two-file save schema | SATISFIED (with warning) | SaveManager with RUN_SAVE_PATH and META_SAVE_PATH. 8 GUT tests verify RunData round-trip, forward-compat, and lifecycle. MetaData.populate_from_save() has untested typed-array assignment bug. |
| FOUN-05 | 01-06 | TileMapLayer (not TileMap) | SATISFIED (grep gate) / HUMAN_NEEDED (editor check) | test_tilemap.tscn uses type="TileMapLayer". Grep gate passes. Editor deprecation warning check is human-only. |

### Anti-Patterns Found

| File | Line | Pattern | Severity | Impact |
|------|------|---------|----------|--------|
| `scripts/autoloads/MetaData.gd` | 12-13 | `unlocked_cards = data.get(...)` assigns untyped Array to `Array[String]` without `.assign()` | WARNING | At runtime when `populate_from_save()` is called after `FileAccess.get_var()`, GDScript will raise a type error. RunData had the same bug and was fixed in Plan 07. MetaData was not updated. The save schema GUT tests do NOT call `MetaData.populate_from_save()`, so the bug is currently masked. This will surface in Phase 6 when meta-progression loading is integrated. |
| `scripts/autoloads/CardRegistry.gd` | 13-14 | `get_card()` returns `null` for all IDs | INFO | Intentional Phase 1 stub. Comment documents that Phase 8 populates `_cards`. Not a blocker. |
| `scripts/autoloads/SaveManager.gd` | 29, 33, 56, 60 | `return {}` | INFO | All four `return {}` occurrences are error-path guards (file-not-found or file-open-failure branches), not hollow stubs. Each is preceded by a null check or file existence check with `push_error`. |

### Human Verification Required

#### 1. TileMapLayer Scene Editor Check

**Test:** Open the Godot 4.6 editor with `godot --editor --path /Users/krolov/study/strategy-3`. In the FileSystem panel, double-click `scenes/test_tilemap.tscn`. Check the Scene panel and Output panel.

**Expected:** Scene panel shows `TestTileMap (Node2D)` with child `TileMapLayer`. No deprecation warnings appear in the Output panel for this scene.

**Why human:** Godot editor visual inspection is required to confirm the TileMapLayer renders correctly and emits no deprecation warnings. The headless CLI cannot render scenes or inspect editor output.

### Gaps Summary

No blocking gaps found. All 5 requirements are satisfied at the code level. One warning-level issue:

**MetaData.populate_from_save() typed array bug (WARNING):** `MetaData.gd` lines 12-13 use direct `=` assignment for `Array[String]` fields when deserializing from `file.get_var()`. This will cause a GDScript runtime type error when `populate_from_save()` is actually called in Phase 6 meta-progression loading. The parallel issue in `RunData.gd` was caught by GUT tests and fixed in Plan 07, but `MetaData.gd` was not updated. The Phase 1 GUT test suite does not test `MetaData.populate_from_save()`, so this bug is currently masked. The fix is one line: change `unlocked_cards = data.get(...)` to `unlocked_cards.assign(data.get(...))` and same for `unlocked_relics`.

This is a WARNING (not a BLOCKER) because: (a) Phase 1's own success criteria are all met, (b) FOUN-04 is satisfied for RunData round-trip which is the primary tested path, and (c) the bug will be caught before it matters at Phase 6. However, it is recommended to fix this now rather than discovering it during Phase 6 integration.

---

_Verified: 2026-05-17T22:00:00Z_
_Verifier: Claude (gsd-verifier)_
