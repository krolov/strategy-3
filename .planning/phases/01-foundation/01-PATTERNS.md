# Phase 1: Foundation - Pattern Map

**Mapped:** 2026-05-17
**Files analyzed:** 14 new files
**Analogs found:** 0 / 14 — greenfield project; all patterns sourced from CLAUDE.md + RESEARCH.md

> **Greenfield note:** No source code exists in this repository yet. Phase 1 is the pattern-establishing phase.
> All "analog" references below point to the canonical code excerpts in RESEARCH.md (which are themselves
> cited to official Godot docs, GUT docs, and reference projects guladam/deck_builder_tutorial and
> DesirePathGames/Slay-The-Robot). The planner must treat these excerpts as the templates to copy directly.

---

## File Classification

| New File | Role | Data Flow | Closest Analog | Match Quality |
|----------|------|-----------|----------------|---------------|
| `project.godot` | config | request-response (boot) | RESEARCH.md Pattern 1 | canonical-source |
| `.gitignore` | config | — | Godot standard template | canonical-source |
| `.gutconfig.json` | config | — | RESEARCH.md §.gutconfig.json | canonical-source |
| `scripts/autoloads/Events.gd` | provider (signal bus) | event-driven | RESEARCH.md §Events Autoload | canonical-source |
| `scripts/autoloads/GameState.gd` | provider (scene router) | request-response | RESEARCH.md §GameState Autoload stub | canonical-source |
| `scripts/autoloads/RunData.gd` | store (in-run data) | CRUD | RESEARCH.md §RunData Autoload Schema | canonical-source |
| `scripts/autoloads/MetaData.gd` | store (meta-progress) | CRUD | RESEARCH.md §MetaData Autoload schema | canonical-source |
| `scripts/autoloads/SaveManager.gd` | service | file-I/O | RESEARCH.md Pattern 4 | canonical-source |
| `scripts/autoloads/CardRegistry.gd` | service | request-response | RESEARCH.md §CardRegistry Autoload stub | canonical-source |
| `scripts/resources/card_data.gd` | model | CRUD | RESEARCH.md Pattern 2 | canonical-source |
| `scripts/resources/card_effect.gd` | model (abstract) | request-response | RESEARCH.md Pattern 3 | canonical-source |
| `scripts/resources/effects/damage_effect.gd` | model (concrete effect) | request-response | RESEARCH.md Pattern 3 | canonical-source |
| `scenes/test_tilemap.tscn` | component | — | RESEARCH.md Pattern 5 | canonical-source |
| `test/unit/test_card_data.gd` | test | — | RESEARCH.md Pattern 6 | canonical-source |
| `test/unit/test_damage_effect.gd` | test | — | RESEARCH.md Pattern 6 | canonical-source |

---

## Pattern Assignments

### `project.godot` (config)

**Source:** RESEARCH.md Pattern 1 + §Open Questions Q1

**Autoload registration block** (INI format, `[autoload]` section):
```ini
[autoload]
Events="*res://scripts/autoloads/Events.gd"
GameState="*res://scripts/autoloads/GameState.gd"
RunData="*res://scripts/autoloads/RunData.gd"
MetaData="*res://scripts/autoloads/MetaData.gd"
SaveManager="*res://scripts/autoloads/SaveManager.gd"
CardRegistry="*res://scripts/autoloads/CardRegistry.gd"
```

**Critical order constraint:** Events must be the first entry. Any autoload that references `Events` in
`_ready()` will crash if Events is not already in the scene tree (Pitfall 3 in RESEARCH.md).

**GUT plugin block** (can be hand-written to avoid needing an editor GUI step):
```ini
[editor_plugins]
enabled=PackedStringArray("res://addons/gut/plugin.cfg")
```

**Feature target** (D-09 — declare 4.4 minimum, binary is 4.6.2):
```ini
[application]
config/features=PackedStringArray("4.4", "Forward Plus")
```

---

### `scripts/autoloads/Events.gd` (provider, event-driven)

**Source:** RESEARCH.md §Events Autoload (signal bus, FOUN-01)

**Full file pattern:**
```gdscript
# scripts/autoloads/Events.gd
extends Node

# Phase 1 signals (stubs — wired up in Phase 2+)
signal room_entered(room_id: int, room_type: String)
signal combat_ended(victory: bool)
signal player_died()
signal card_played(card_data: CardData)
signal run_ended(result: Dictionary)
signal deck_reshuffled()
```

**Rules:**
- Contains signal definitions ONLY (D-03: no logic in autoloads)
- All other autoloads connect to these signals in their own `_ready()`; they never define signals themselves
- Signal names are the contract for all future phases — do not rename after Phase 1

---

### `scripts/autoloads/GameState.gd` (provider, request-response)

**Source:** RESEARCH.md §GameState Autoload stub

**Full file pattern:**
```gdscript
# scripts/autoloads/GameState.gd
extends Node

enum Phase { MAIN_MENU, DUNGEON, COMBAT, SHOP, REWARD, DEATH, VICTORY }
var current_phase: Phase = Phase.MAIN_MENU

func transition_to(phase: Phase, scene_path: String = "") -> void:
    current_phase = phase
    if scene_path != "":
        get_tree().change_scene_to_file(scene_path)
```

**Rules:**
- Scene router ONLY — tracks current phase enum and calls `change_scene_to_file()` (D-02)
- Holds no in-run content (hp, deck, gold belong in RunData per D-02)
- `transition_to()` is the single chokepoint for all scene transitions; no scene should call
  `get_tree().change_scene_to_file()` directly

---

### `scripts/autoloads/RunData.gd` (store, CRUD)

**Source:** RESEARCH.md §RunData Autoload Schema

**Full file pattern:**
```gdscript
# scripts/autoloads/RunData.gd
extends Node

# --- In-run fields (reset at run start) ---
var hp: int = 0
var max_hp: int = 80
var gold: int = 0
var floor: int = 1
var deck: Array[String] = []          # card IDs — never Resource objects
var relics: Array[String] = []        # relic IDs
var dungeon_seed: int = 0
var status_effects: Dictionary = {}   # e.g. { "strength": 2, "poison": 0 }

func reset_for_new_run(starting_hp: int = 80) -> void:
    hp = starting_hp
    max_hp = starting_hp
    gold = 0
    floor = 1
    deck = []
    relics = []
    dungeon_seed = randi()
    status_effects = {}

func populate_from_save(data: Dictionary) -> void:
    hp = data.get("hp", max_hp)
    max_hp = data.get("max_hp", 80)
    gold = data.get("gold", 0)
    floor = data.get("floor", 1)
    deck = data.get("deck", [])
    relics = data.get("relics", [])
    dungeon_seed = data.get("dungeon_seed", 0)
    status_effects = data.get("status_effects", {})
```

**Schema contract (D-11):** All fields listed above are forward-compatible across Phases 2–6.
Do NOT add fields without also updating `SaveManager.save_run()` and `populate_from_save()`.
`deck` and `relics` store string IDs only, never Resource objects (D-12).

---

### `scripts/autoloads/MetaData.gd` (store, CRUD)

**Source:** RESEARCH.md §MetaData Autoload schema

**Full file pattern:**
```gdscript
# scripts/autoloads/MetaData.gd
extends Node

var unlocked_cards: Array[String] = []
var unlocked_relics: Array[String] = []
var permanent_buffs: Dictionary = {}
var run_count: int = 0

func populate_from_save(data: Dictionary) -> void:
    unlocked_cards = data.get("unlocked_cards", [])
    unlocked_relics = data.get("unlocked_relics", [])
    permanent_buffs = data.get("permanent_buffs", {})
    run_count = data.get("run_count", 0)
```

**Rules:** Pure data container — no save/load methods. SaveManager owns all file I/O (D-04).

---

### `scripts/autoloads/SaveManager.gd` (service, file-I/O)

**Source:** RESEARCH.md Pattern 4

**Full file pattern:**
```gdscript
# scripts/autoloads/SaveManager.gd
extends Node

const RUN_SAVE_PATH = "user://run.sav"
const META_SAVE_PATH = "user://meta.sav"

func save_run(run_data: RunData) -> void:
    var file = FileAccess.open(RUN_SAVE_PATH, FileAccess.WRITE)
    if file == null:
        push_error("SaveManager: could not open run save for writing: " + str(FileAccess.get_open_error()))
        return
    # Store as plain Dictionary — no Resource objects, only primitives and IDs
    file.store_var({
        "hp": run_data.hp,
        "max_hp": run_data.max_hp,
        "gold": run_data.gold,
        "floor": run_data.floor,
        "deck": run_data.deck,
        "relics": run_data.relics,
        "dungeon_seed": run_data.dungeon_seed,
        "status_effects": run_data.status_effects
    })

func load_run() -> Dictionary:
    if not FileAccess.file_exists(RUN_SAVE_PATH):
        return {}
    var file = FileAccess.open(RUN_SAVE_PATH, FileAccess.READ)
    if file == null:
        push_error("SaveManager: could not open run save for reading")
        return {}
    return file.get_var()

func has_active_run() -> bool:
    return FileAccess.file_exists(RUN_SAVE_PATH)

func delete_run() -> void:
    DirAccess.remove_absolute(ProjectSettings.globalize_path(RUN_SAVE_PATH))

func save_meta(meta_data: MetaData) -> void:
    var file = FileAccess.open(META_SAVE_PATH, FileAccess.WRITE)
    if file == null:
        return
    file.store_var({
        "unlocked_cards": meta_data.unlocked_cards,
        "unlocked_relics": meta_data.unlocked_relics,
        "permanent_buffs": meta_data.permanent_buffs,
        "run_count": meta_data.run_count
    })

func load_meta() -> Dictionary:
    if not FileAccess.file_exists(META_SAVE_PATH):
        return {}
    var file = FileAccess.open(META_SAVE_PATH, FileAccess.READ)
    if file == null:
        return {}
    return file.get_var()
```

**Critical rules:**
- Always serialize to a plain `Dictionary` — never `store_var(run_data_object, true)` (Pitfall 5)
- `file.store_var()` without `full_objects=true` is correct here because all values are primitives /
  Array[String] / Dictionary (Assumption A2 from RESEARCH.md)
- `populate_from_save()` on RunData/MetaData always uses `.get(key, default)` for forward compatibility
- SaveManager is the ONLY class that touches `user://` paths (D-04)

---

### `scripts/autoloads/CardRegistry.gd` (service, request-response)

**Source:** RESEARCH.md §CardRegistry Autoload stub

**Full file pattern:**
```gdscript
# scripts/autoloads/CardRegistry.gd
extends Node

# In Phase 1 this is a stub — no .tres files exist yet.
# Phase 8 populates this with real card Resources.
var _cards: Dictionary = {}  # id -> CardData

func register_card(card: CardData) -> void:
    _cards[card.id] = card

func get_card(id: String) -> CardData:
    return _cards.get(id, null)
```

**Phase 1 behavior:** `get_card()` returns `null` for all inputs — acceptable for stub tests (see Deferred
in CONTEXT.md). Callers must null-check the return value. `get_card(id).deep_duplicate()` is the correct
call site pattern once real .tres files exist (D-12).

---

### `scripts/resources/card_data.gd` (model, CRUD)

**Source:** RESEARCH.md Pattern 2

**Full file pattern:**
```gdscript
# scripts/resources/card_data.gd
class_name CardData
extends Resource

@export var id: String = ""
@export var card_name: String = ""
@export var cost: int = 1
@export var description: String = ""
@export var effects: Array[CardEffect] = []
@export var art: Texture2D

## Returns a new independent instance of this card.
## Must be called before adding to a deck — shared Resource mutation
## is the #1 structural pitfall for card games in Godot.
func deep_duplicate() -> CardData:
    return duplicate(true) as CardData
```

**Rules:**
- `class_name CardData` is required — GUT tests and CardRegistry reference this type by name
- `duplicate(true)` (deep=true) is mandatory; shallow `duplicate()` shares the `effects` Array (Pitfall 1)
- `effects: Array[CardEffect]` is a typed array — all elements must be CardEffect subclasses
- No save/load logic here — SaveManager stores only `id: String` from this resource

---

### `scripts/resources/card_effect.gd` (model, request-response)

**Source:** RESEARCH.md Pattern 3

**Full file pattern:**
```gdscript
# scripts/resources/card_effect.gd
class_name CardEffect
extends Resource

## Override in subclasses. context must have .caster and .target.
func apply(context: Dictionary) -> void:
    push_error("CardEffect.apply() not implemented in subclass: " + get_class())
```

**Interface contract (D-06):** `apply(context)` receives a Dictionary with keys `caster` and `target`.
This signature must not change after Phase 1 — all 20–30 card effects in Phases 4–8 depend on it.
`push_error()` in the base class makes accidental use of the abstract base detectable at runtime.

---

### `scripts/resources/effects/damage_effect.gd` (model, request-response)

**Source:** RESEARCH.md Pattern 3

**Full file pattern:**
```gdscript
# scripts/resources/effects/damage_effect.gd
class_name DamageEffect
extends CardEffect

@export var amount: int = 0

func apply(context: Dictionary) -> void:
    if context.get("target") == null:
        push_error("DamageEffect.apply: context.target is null")
        return
    context.target.take_damage(amount)
```

**Rules (D-07):**
- `amount` is an `@export` int so it can be set in the Godot editor and in .tres files
- `apply()` calls `context.target.take_damage(amount)` — flat damage, no status modifier checks in Phase 1
- Null-guard on `context.target` matches the GUT test `test_apply_with_null_target_does_not_crash`
- This file is the working example and the template for all future effect subclasses (open/closed principle)

---

### `scenes/test_tilemap.tscn` (component)

**Source:** RESEARCH.md Pattern 5

**Scene structure (editor-created, not code):**
```
Node2D  (root, any name)
  └── TileMapLayer     # node type must be TileMapLayer, NOT TileMap
        tile_set: <TileSet resource with at least 1 texture source>
```

**Verification command (FOUN-05 gate):**
```bash
grep -r "TileMap\"" res://scenes/
# Must return zero matches — any hit indicates a deprecated TileMap node
```

This scene exists solely to prove the TileMapLayer API works and the project uses no deprecated TileMap
nodes. Full dungeon rendering is Phase 3.

---

### `test/unit/test_card_data.gd` (test)

**Source:** RESEARCH.md Pattern 6

**Full file pattern:**
```gdscript
# test/unit/test_card_data.gd
extends GutTest

func test_deep_duplicate_returns_different_instance() -> void:
    var original := CardData.new()
    original.id = "strike"
    original.cost = 1

    var copy := original.deep_duplicate()

    assert_not_null(copy, "deep_duplicate should not return null")
    assert_ne(original.get_instance_id(), copy.get_instance_id(),
              "deep_duplicate must return a NEW object with a different instance_id")
    assert_eq(copy.id, "strike", "id should be copied to the duplicate")

func test_deep_duplicate_effects_are_independent() -> void:
    var effect := DamageEffect.new()
    effect.amount = 5
    var original := CardData.new()
    original.effects.append(effect)

    var copy := original.deep_duplicate()

    (copy.effects[0] as DamageEffect).amount = 99
    assert_eq(effect.amount, 5, "Original effect must be unaffected by mutation of the copy")
```

**GUT conventions (Godot 4.6 / GUT 9.6.0):**
- `extends GutTest` — not the old string-path form `extends "res://addons/gut/test.gd"` (RESEARCH.md §State of the Art)
- All test functions named `test_*`
- Use `assert_eq`, `assert_ne`, `assert_not_null` — the standard assertion set

---

### `test/unit/test_damage_effect.gd` (test)

**Source:** RESEARCH.md Pattern 6

**Full file pattern:**
```gdscript
# test/unit/test_damage_effect.gd
extends GutTest

class StubTarget:
    var last_damage: int = 0
    func take_damage(amount: int) -> void:
        last_damage = amount

func test_apply_calls_take_damage_on_target() -> void:
    var effect := DamageEffect.new()
    effect.amount = 7
    var target := StubTarget.new()
    var context := { "caster": null, "target": target }

    effect.apply(context)

    assert_eq(target.last_damage, 7, "apply() must call target.take_damage(amount)")

func test_apply_with_null_target_does_not_crash() -> void:
    var effect := DamageEffect.new()
    effect.amount = 3
    var context := { "caster": null, "target": null }

    effect.apply(context)
    pass  # reaching here without crashing is the assertion
```

**StubTarget:** An inner class (no scene, no Node) is the correct GUT pattern for testing pure logic.
It receives `take_damage()` calls without requiring any scene tree.

---

### `.gutconfig.json` (config)

**Source:** RESEARCH.md §.gutconfig.json

**Full file pattern:**
```json
{
    "dirs": ["res://test/unit/"],
    "double_strategy": "SCRIPT_ONLY",
    "include_subdirs": true,
    "log_level": 1,
    "prefix": "test_",
    "should_exit": true,
    "suffix": ".gd"
}
```

**CLI test command from RESEARCH.md §Validation Architecture:**
```bash
godot --path . -s addons/gut/gut_cmdln.gd -gdir=res://test -gexit
```

---

## Shared Patterns

### Pattern: extends Node for all autoloads
**Apply to:** Events.gd, GameState.gd, RunData.gd, MetaData.gd, SaveManager.gd, CardRegistry.gd

Every autoload must have an explicit `extends Node`. GDScript without `extends` defaults to `RefCounted`,
which cannot be added to the Godot scene tree as a singleton and will cause a boot crash (RESEARCH.md
Anti-Patterns section).

```gdscript
extends Node
```

### Pattern: No logic in autoloads
**Apply to:** All 6 autoload files (D-03)

Autoloads expose data (variables) and emit signals via Events. Battle logic, card resolution, shop logic
all live in scene scripts. If you find yourself writing `if` blocks that resolve gameplay outcomes inside
an autoload, that code belongs in a Scene script instead.

### Pattern: `data.get(key, default)` for all save deserialization
**Apply to:** RunData.populate_from_save(), MetaData.populate_from_save()

Always use the `.get(key, default)` form when reading from a saved Dictionary. This makes loading
forward-compatible — missing keys from older save files silently take the default rather than crashing.

```gdscript
hp = data.get("hp", max_hp)    # safe default if field is missing
```

### Pattern: push_error() for detectable failures (not crashes)
**Apply to:** SaveManager, CardEffect base, DamageEffect

Use `push_error()` + early `return` for failure conditions that must be visible in development but should
not crash the game. The GUT test `test_apply_with_null_target_does_not_crash` specifically validates this
pattern for DamageEffect.

```gdscript
if context.get("target") == null:
    push_error("DamageEffect.apply: context.target is null")
    return
```

### Pattern: class_name on all Resource subclasses
**Apply to:** CardData, CardEffect, DamageEffect

`class_name` makes the type available globally in GDScript without `preload()`. Required so GUT tests can
call `CardData.new()` directly, and so `Array[CardEffect]` typed arrays work correctly.

```gdscript
class_name CardData
extends Resource
```

---

## No Analog Found

All 14 files have no existing codebase analog (greenfield project). The table below records why each file
falls back to RESEARCH.md patterns rather than an in-project file:

| File | Role | Data Flow | Reason |
|------|------|-----------|--------|
| All 14 files listed in File Classification | various | various | Repository contains only CLAUDE.md and planning documents. Phase 1 establishes the patterns that all future phases will use as analogs. |

---

## Metadata

**Analog search scope:** `/Users/krolov/study/strategy-3` (entire repository)
**Files scanned:** 1 source file (`CLAUDE.md`), 2 planning files (`01-CONTEXT.md`, `01-RESEARCH.md`)
**Source of all patterns:** RESEARCH.md (which cites Godot 4 official docs, GUT 9.6.0 docs, guladam/deck_builder_tutorial, DesirePathGames/Slay-The-Robot, CLAUDE.md)
**Pattern extraction date:** 2026-05-17
