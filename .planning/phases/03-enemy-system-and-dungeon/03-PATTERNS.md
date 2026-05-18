# Phase 3: Enemy System and Dungeon - Pattern Map

**Mapped:** 2026-05-18
**Files analyzed:** 11 (new/modified)
**Analogs found:** 10 / 11

---

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `scripts/resources/enemy_data.gd` | resource/model | CRUD | `scripts/resources/card_data.gd` | role-match (both are @export Resource classes) |
| `scripts/combat_logic.gd` | utility/logic | transform | `scripts/combat_logic.gd` (self — additive) | exact |
| `scenes/combat/combat_scene.gd` | scene/controller | event-driven FSM | `scenes/combat/combat_scene.gd` (self — additive) | exact |
| `scripts/autoloads/GameState.gd` | autoload/store | request-response | `scripts/autoloads/RunData.gd` | role-match (both are pure-data autoloads) |
| `scripts/dungeon/bsp_generator.gd` | service/logic | transform | `scripts/combat_logic.gd` (RefCounted headless) | role-match (same class structure) |
| `scenes/dungeon/dungeon_scene.gd` | scene/controller | event-driven | `scenes/combat/combat_scene.gd` | role-match (scene root with FSM-style logic) |
| `scenes/dungeon/dungeon_scene.tscn` | config/scene | — | `scenes/combat/` (directory pattern) | structural-match |
| `data/enemies/*.tres` | config/data | — | `data/cards/strike.tres`, `data/cards/defend.tres` | exact (same Resource .tres pattern) |
| `test/unit/test_bsp_generator.gd` | test | — | `test/unit/test_combat_logic.gd` | exact (headless GUT unit test) |
| `test/unit/test_enemy_data_phases.gd` | test | — | `test/unit/test_card_resources.gd` | exact (GUT .tres resource load test) |
| `test/unit/test_combat_new_intents.gd` | test | — | `test/unit/test_combat_fsm.gd` | exact (GUT headless logic test) |

---

## Pattern Assignments

### `scripts/resources/enemy_data.gd` (resource, CRUD — MODIFY)

**Analog:** `scripts/resources/card_data.gd`

**Current file state** (`scripts/resources/enemy_data.gd`, lines 1–14):
```gdscript
class_name EnemyData
extends Resource

@export var enemy_name: String = ""
@export var max_hp: int = 40
@export var intent_cycle: Array = []
```

**Analog: Resource class structure** (`scripts/resources/card_data.gd`, lines 1–12):
```gdscript
class_name CardData
extends Resource

## Card definition — loaded from .tres files in data/cards/.

@export var id: String = ""
@export var card_name: String = ""
@export var cost: int = 1
@export var description: String = ""
@export var effects: Array[CardEffect] = []
@export var art: Texture2D
```

**Pattern to apply — additive field extension:**
Add `@export var phases: Array = []` below the existing `intent_cycle` field. No other changes. Maintains backward compatibility: empty array = regular enemy (no phase transitions).

```gdscript
# Additive addition only — append after line 13:
@export var phases: Array = []
## Format: [ { "cycle": Array, "hp_threshold": float }, ... ]
## Empty array = regular enemy (no phase transitions).
## Last entry hp_threshold must be 0.0 (final phase never transitions further).
```

---

### `scripts/combat_logic.gd` (utility, transform — MODIFY)

**Analog:** `scripts/combat_logic.gd` itself (additive pass — no structural change)

**Existing class structure** (lines 1–6):
```gdscript
class_name CombatLogic
extends RefCounted

## Pure combat math — no scene tree, no autoload access.
## All functions are static so GUT tests can call CombatLogic.calculate_damage() directly
## without instantiating CombatLogic. extends RefCounted for clean memory management.
```

**Existing static function signature pattern** (lines 13–20):
```gdscript
static func calculate_damage(base: int, attacker: Dictionary, defender: Dictionary) -> int:
    var dmg: float = float(base)
    dmg += float(attacker.status_effects.get("strength", 0))
    if attacker.status_effects.get("weakness", 0) > 0:
        dmg = floor(dmg * 0.75)
    if defender.status_effects.get("vulnerability", 0) > 0:
        dmg = ceil(dmg * 1.5)
    return int(dmg)
```

**Pattern to apply:** No new functions needed in CombatLogic. The four new intent types (`vulnerability`, `strength_buff`, `multi_attack`, `attack_and_block`) are handled as `match` cases directly in `combat_scene.gd._execute_enemy_turn()`. CombatLogic.calculate_damage() is already called correctly — `multi_attack` simply calls it N times in a loop.

**Note on `vulnerability` status already in CombatLogic (line 19):** The `vulnerability` status effect is already wired into `calculate_damage()` as a defender modifier. The new `vulnerability` **intent type** (enemy applies vulnerability stacks to the player) is handled in CombatScene — it sets `player_entity.status_effects["vulnerability"]`, which CombatLogic already reads. No change to CombatLogic.gd is needed for this intent.

---

### `scenes/combat/combat_scene.gd` (scene/controller, event-driven FSM — MODIFY)

**Analog:** `scenes/combat/combat_scene.gd` itself (additive extensions only)

**Existing `_on_restart_timer_timeout()` — the part that MUST change** (lines 456–460):
```gdscript
func _on_restart_timer_timeout() -> void:
    ## Guard: node may have been freed if the scene exited while the timer was pending.
    if not is_instance_valid(self):
        return
    get_tree().reload_current_scene()  # <-- Phase 3: REPLACE with GameState.transition_to(DUNGEON, path)
```

**Existing `_ready()` stub — the part that changes for pending_enemy** (lines 126–137):
```gdscript
func _ready() -> void:
    # Create stub enemy data for Phase 2 (Phase 3 will load from file).
    if enemy_data == null:
        enemy_data = EnemyData.new()
        enemy_data.enemy_name = "Stub Enemy"
        ...
    _start_combat()
```

**Existing `_execute_enemy_turn()` match block — location for new intent cases** (lines 367–393):
```gdscript
func _execute_enemy_turn() -> void:
    enemy_entity.status_effects["block"] = 0
    var intent: Dictionary = _get_current_intent()
    match intent.get("type", ""):
        "attack":
            ...
        "block":
            ...
        "weakness":
            ...
    _clear_intent_display()
    _advance_enemy_intent()
    _update_ui()
    _set_state(State.STATUS_PHASE)
```

**Existing `_get_current_intent()` — to be replaced with phase-aware version** (lines 470–473):
```gdscript
func _get_current_intent() -> Dictionary:
    if enemy_data == null or enemy_data.intent_cycle.is_empty():
        return {"type": "attack", "value": 6}
    return enemy_data.intent_cycle[_enemy_intent_index % enemy_data.intent_cycle.size()]
```

**Existing timer pattern to copy for all new timers** (lines 352–353):
```gdscript
var timer := get_tree().create_timer(INTENT_DISPLAY_DURATION)
timer.timeout.connect(_on_intent_timer_timeout, CONNECT_ONE_SHOT)
```

**Existing freed-node guard to copy** (lines 456–459):
```gdscript
if not is_instance_valid(self):
    return
```

**New vars to add (declared near `_enemy_intent_index`):**
```gdscript
var _current_phase_index: int = 0
var _phase_transitioning: bool = false
```

**Pattern to apply — phase-aware `_get_current_intent()`:**
Replace the existing 3-line function with the phase-aware version. Use `_phase_transitioning` flag to inject the `telegraph` intent. Use `_current_phase_index` to select the correct cycle from `enemy_data.phases`.

**Pattern to apply — `_check_phase_transition()`:**
New private function called from `_handle_card_click()` after `_check_combat_end()`. Guard with `_phase_transitioning` to prevent double-trigger (RESEARCH.md Pitfall 4).

**Pattern to apply — new match cases in `_execute_enemy_turn()`:**
Append four new `match` cases inside the existing block — directly after the `"weakness":` case. Follow the existing `.get(key, default)` Dictionary access pattern consistently.

---

### `scripts/autoloads/GameState.gd` (autoload/store, request-response — MODIFY)

**Analog:** `scripts/autoloads/RunData.gd` (pure-data autoload pattern)

**RunData pattern — pure data fields** (`scripts/autoloads/RunData.gd`, lines 1–13):
```gdscript
extends Node

## In-run data container. Pure data — no save/load methods (SaveManager owns I/O per D-04).

var hp: int = 0
var max_hp: int = 80
var gold: int = 0
var floor: int = 1
var deck: Array[String] = []
var relics: Array[String] = []
var dungeon_seed: int = 0
var status_effects: Dictionary = {}
```

**Existing GameState.gd** (`scripts/autoloads/GameState.gd`, lines 1–14):
```gdscript
extends Node

enum Phase { MAIN_MENU, DUNGEON, COMBAT, SHOP, REWARD, DEATH, VICTORY }

var current_phase: Phase = Phase.MAIN_MENU

func transition_to(phase: Phase, scene_path: String = "") -> void:
    current_phase = phase
    if scene_path != "":
        get_tree().change_scene_to_file(scene_path)
```

**Pattern to apply:** Add a single field after `var current_phase`. Follow the RunData pattern — typed var, null default, no methods.

```gdscript
## Pending enemy Resource for DungeonScene → CombatScene handoff.
## Set by DungeonScene before calling transition_to(COMBAT, ...).
## Cleared by CombatScene._ready() immediately after reading.
var pending_enemy: EnemyData = null
```

---

### `scripts/dungeon/bsp_generator.gd` (service/logic, transform — NEW)

**Analog:** `scripts/combat_logic.gd` (headless RefCounted class with static-style interface)

**CombatLogic class header pattern** (`scripts/combat_logic.gd`, lines 1–6):
```gdscript
class_name CombatLogic
extends RefCounted

## Pure combat math — no scene tree, no autoload access.
## All functions are static so GUT tests can call CombatLogic.calculate_damage() directly
## without instantiating CombatLogic. extends RefCounted for clean memory management.
```

**Pattern to apply:** BSPGenerator follows the same headless-class pattern. `extends RefCounted`, `class_name BSPGenerator`. No `@onready`, no `get_tree()`, no autoload access. Public API is a single `generate(seed_value, map_size) -> Dictionary` method.

**Inner class pattern** (no existing inner-class analog in project — use RESEARCH.md Pattern 1 directly):
```gdscript
class Branch:
    var position: Vector2i
    var size: Vector2i
    var left: Branch
    var right: Branch
    var room: Rect2i
    var room_id: int = -1

    func _init(pos: Vector2i, sz: Vector2i) -> void:
        position = pos; size = sz

    func is_leaf() -> bool:
        return left == null and right == null
```

**Seeded RNG pattern** (from `scripts/combat_logic.gd` consumer — `combat_scene.gd` lines 119–120, 158):
```gdscript
var rng := RandomNumberGenerator.new()
# ...
rng.seed = RunData.dungeon_seed if RunData.dungeon_seed != 0 else 1
```
Apply in BSPGenerator as: `rng.seed = max(1, seed_value)` (RESEARCH.md security note: never pass 0).

**Dictionary output contract** (return shape consumed by DungeonScene):
```gdscript
return {
    "rooms": rooms,          # Array of Dictionaries: { id, rect: Rect2i, type: String, enemy_id: String, cleared: bool }
    "floor_tiles": floor_tiles,     # Array[Vector2i]
    "corridor_tiles": corridor_tiles,  # Array[Vector2i]
    "map_size": map_size     # Vector2i
}
```

---

### `scenes/dungeon/dungeon_scene.gd` (scene/controller, event-driven — NEW)

**Analog:** `scenes/combat/combat_scene.gd` (scene root with `_ready()` initialization, `@onready` node refs, event-driven logic, Events autoload signals)

**Scene root pattern** (`scenes/combat/combat_scene.gd`, lines 1–2):
```gdscript
extends Control
## [doc comment explaining responsibilities]
```
DungeonScene extends Node2D (not Control — dungeon is spatial).

**`@onready` node reference pattern** (`scenes/combat/combat_scene.gd`, lines 82–95):
```gdscript
@onready var hand_area: HBoxContainer = $HandArea
@onready var end_turn_button: Button = $ActionBar/EndTurnButton
@onready var player_hp_bar: ProgressBar = $PlayerArea/PlayerHPBar
```
DungeonScene uses the same pattern for TileMapLayer nodes:
```gdscript
@onready var floor_layer: TileMapLayer = $FloorLayer
@onready var fog_layer: TileMapLayer = $FogLayer
@onready var player_token: Node2D = $PlayerToken
```

**`_ready()` initialization pattern** (`scenes/combat/combat_scene.gd`, lines 126–137):
```gdscript
func _ready() -> void:
    if enemy_data == null:
        ...
    _start_combat()
```
DungeonScene mirrors: `func _ready() -> void:` calls `_load_floor(RunData.floor)`.

**Events signal emit pattern** (`scenes/combat/combat_scene.gd`, lines 445–447):
```gdscript
if not victory:
    Events.player_died.emit()
Events.combat_ended.emit(victory)
```
DungeonScene emits `Events.room_entered.emit(room_id, room.type)` using the same `Events.signal_name.emit(args)` pattern.

**GameState.transition_to pattern** (`scenes/combat/combat_scene.gd`, line 460):
```gdscript
get_tree().reload_current_scene()  # Phase 2 — Phase 3 replaces with:
GameState.transition_to(GameState.Phase.DUNGEON, "res://scenes/dungeon/dungeon_scene.tscn")
```
DungeonScene uses: `GameState.transition_to(GameState.Phase.COMBAT, "res://scenes/combat/combat_scene.tscn")`

**Freed-node guard for timer callbacks** (`scenes/combat/combat_scene.gd`, lines 356–358):
```gdscript
func _on_intent_timer_timeout() -> void:
    if not is_instance_valid(self):
        return
```
Copy verbatim into any DungeonScene callback connected to a `create_timer()`.

**Timer connection pattern** (no `await` — `scenes/combat/combat_scene.gd`, lines 352–353):
```gdscript
var timer := get_tree().create_timer(INTENT_DISPLAY_DURATION)
timer.timeout.connect(_on_intent_timer_timeout, CONNECT_ONE_SHOT)
```

**Constants declaration pattern** (`scenes/combat/combat_scene.gd`, lines 58–71):
```gdscript
const TEST_DECK: Array[String] = [...]
const MAX_ENERGY: int = 3
const INTENT_DISPLAY_DURATION: float = 0.8
const COMBAT_END_DELAY: float = 1.5
```
DungeonScene uses:
```gdscript
const TILE_SIZE: int = 32
const REVEAL_RADIUS: int = 5
const ROOM_COUNT_RANGE := Vector2i(15, 20)
const MAP_SIZE := Vector2i(60, 60)
```

**Deduplication guard pattern** (see Pitfall 3 in RESEARCH.md — must invent, no exact analog):
```gdscript
var _last_entered_room_id: int = -1
# In _on_player_moved():
if room_id == _last_entered_room_id:
    return
_last_entered_room_id = room_id
```

---

### `scenes/dungeon/dungeon_scene.tscn` (scene file — NEW)

**Analog:** `scenes/combat/` directory convention (scene + script in same folder, tscn wires @onready refs)

**Pattern to apply:** Follow the exact same directory structure as `scenes/combat/`. The .tscn node tree must include at minimum:
- Root `Node2D` (script: `dungeon_scene.gd`)
  - `TileMapLayer` named `FloorLayer` (floor + wall tiles, collision on wall atlas tile)
  - `TileMapLayer` named `FogLayer` (fog tile only, NO collision shapes)
  - `Node2D` named `PlayerToken` (script: player movement logic)
    - `Camera2D` (child of PlayerToken — reparenting is idiomatic Godot 4)
    - `RayCast2D` named `ray` (target_position set at runtime per move direction)

---

### `data/enemies/*.tres` (resource files — NEW, 6 files)

**Analog:** `data/cards/strike.tres`, `data/cards/defend.tres`

**Card .tres loading pattern** (from `test/unit/test_card_resources.gd`, lines 8–9):
```gdscript
var strike: CardData = load("res://data/cards/strike.tres")
assert_eq(strike.id, "strike", ...)
```
Enemy .tres files follow the same `load("res://data/enemies/NAME.tres")` pattern, producing `EnemyData` instances.

**Resource field structure for a regular enemy .tres:**
- `enemy_name`: String
- `max_hp`: int
- `intent_cycle`: Array of Dictionaries (each: `{"type": String, "value": int, ...}`)
- `phases`: Array (empty `[]` for all non-boss enemies)

**Resource field structure for the boss .tres:**
- `enemy_name`: String
- `max_hp`: int (120 recommended by RESEARCH.md)
- `intent_cycle`: Array (empty `[]` — phases array drives the boss)
- `phases`: Array of Dictionaries (each: `{"cycle": Array, "hp_threshold": float}`)

**Files to create:**
```
data/enemies/goblin.tres
data/enemies/orc_warrior.tres
data/enemies/witch.tres
data/enemies/shield_guard.tres
data/enemies/cursed_archer.tres
data/enemies/dungeon_boss.tres
```

---

### `test/unit/test_bsp_generator.gd` (test — NEW)

**Analog:** `test/unit/test_combat_logic.gd` (headless GUT test for a RefCounted class)

**GUT test file header pattern** (`test/unit/test_combat_logic.gd`, lines 1–8):
```gdscript
extends GutTest

## GUT tests for CombatLogic static helpers (02-02 TDD).
## CombatLogic extends RefCounted — no scene tree required.
## EnemyData extends Resource — instantiated headlessly.
```

**Helper function pattern** (`test/unit/test_combat_logic.gd`, lines 11–22):
```gdscript
func _make_entity(hp: int = 40, block: int = 0, ...) -> Dictionary:
    return { "hp": hp, "max_hp": hp, "status_effects": {...} }
```
BSP test helper:
```gdscript
func _generate(seed_value: int = 42) -> Dictionary:
    var gen := BSPGenerator.new()
    return gen.generate(seed_value, Vector2i(60, 60))
```

**Assertion pattern** (`test/unit/test_combat_logic.gd`, lines 63–66):
```gdscript
func test_calculate_damage_base_only() -> void:
    var attacker := _make_entity()
    var defender := _make_entity()
    var result: int = CombatLogic.calculate_damage(6, attacker, defender)
    assert_eq(result, 6, "No modifiers: damage must equal base")
```

**Tests to implement** (from RESEARCH.md Validation Architecture):
- `test_all_rooms_are_minimum_size()` — assert each room.rect.size >= Vector2i(4, 4)
- `test_room_count_is_in_range()` — assert rooms.size() between 15 and 20 (across multiple seeds)
- `test_different_seeds_produce_different_layouts()` — seed 42 vs seed 999 produce different room arrays
- `test_same_seed_produces_same_layout()` — determinism check
- `test_no_isolated_rooms_by_bsp_structure()` — verify corridor_tiles.size() > 0 (BSP guarantees connectivity structurally)

---

### `test/unit/test_enemy_data_phases.gd` (test — NEW)

**Analog:** `test/unit/test_card_resources.gd` (GUT test loading .tres Resource files)

**Resource load pattern** (`test/unit/test_card_resources.gd`, lines 8–10):
```gdscript
func test_strike_has_correct_id() -> void:
    var strike: CardData = load("res://data/cards/strike.tres")
    assert_eq(strike.id, "strike", "strike.tres must have id='strike'")
```

**EnemyData field test pattern** (`test/unit/test_combat_logic.gd`, lines 28–52):
```gdscript
func test_enemy_data_has_enemy_name_field() -> void:
    var ed := EnemyData.new()
    ed.enemy_name = "Goblin"
    assert_eq(ed.enemy_name, "Goblin", ...)
```

**Tests to implement:**
- `test_enemy_data_has_phases_field()` — `EnemyData.new().phases is Array` → true
- `test_regular_enemy_phases_is_empty()` — load `goblin.tres`; assert `phases.is_empty()`
- `test_boss_has_two_phases()` — load `dungeon_boss.tres`; assert `phases.size() == 2`
- `test_boss_first_phase_threshold_is_50_percent()` — `dungeon_boss.phases[0]["hp_threshold"] == 0.5`
- `test_boss_final_phase_threshold_is_zero()` — `dungeon_boss.phases[1]["hp_threshold"] == 0.0`
- `test_all_five_enemy_files_load_without_error()` — load each .tres, assert non-null
- `test_regular_enemy_intent_cycle_is_not_empty()` — load each non-boss .tres, assert intent_cycle not empty

---

### `test/unit/test_combat_new_intents.gd` (test — NEW)

**Analog:** `test/unit/test_combat_fsm.gd` (GUT headless test isolating logic via Dictionary stubs)

**Dictionary stub helper pattern** (`test/unit/test_combat_fsm.gd`, lines 14–16):
```gdscript
func _make_status(block: int = 0, strength: int = 0, weakness: int = 0, vulnerability: int = 0) -> Dictionary:
    return {"block": block, "strength": strength, "weakness": weakness, "vulnerability": vulnerability}
```

**Isolated logic test pattern** (`test/unit/test_combat_fsm.gd`, lines 20–22):
```gdscript
func _run_status_phase_on(entity: Dictionary) -> void:
    for key in ["weakness", "vulnerability"]:
        entity.status_effects[key] = maxi(0, entity.status_effects.get(key, 0) - 1)
```

**Tests to implement:**
- Test `vulnerability` intent: entity dict + intent → `status_effects["vulnerability"]` incremented
- Test `strength_buff` intent: enemy entity `status_effects["strength"]` incremented
- Test `multi_attack` intent: `calculate_damage()` called N times; player HP reduced by N * per_hit_dmg
- Test `attack_and_block` intent: player HP reduced AND enemy `status_effects["block"]` incremented
- Test `telegraph` intent: no damage, no status change — pass-through
- Test phase transition: EnemyData with 2 phases; hp at threshold → `_phase_transitioning = true` → `_get_current_intent()` returns `telegraph`; second call returns phase 2 cycle[0]
- Test phase transition idempotency: calling `_check_phase_transition()` twice at same HP does NOT set `_phase_transitioning` twice

---

## Shared Patterns

### `extends RefCounted` for Headless Logic Classes
**Source:** `scripts/combat_logic.gd` lines 1–6
**Apply to:** `scripts/dungeon/bsp_generator.gd`
```gdscript
class_name BSPGenerator
extends RefCounted

## Pure dungeon layout logic — no scene tree, no autoload access.
## Instantiate with BSPGenerator.new(); call generate(seed, map_size) -> Dictionary.
```

### Seeded RNG (Never Use Global RNG)
**Source:** `scenes/combat/combat_scene.gd` lines 119–120, 158
**Apply to:** `scripts/dungeon/bsp_generator.gd`
```gdscript
var rng := RandomNumberGenerator.new()
rng.seed = max(1, seed_value)   # Never pass 0 — RESEARCH.md security note
```

### `create_timer().connect()` Instead of `await` (Freed-Node Safety)
**Source:** `scenes/combat/combat_scene.gd` lines 352–353
**Apply to:** `scenes/dungeon/dungeon_scene.gd` (any deferred callbacks)
```gdscript
var timer := get_tree().create_timer(DURATION)
timer.timeout.connect(_on_callback_name, CONNECT_ONE_SHOT)
```

### `is_instance_valid(self)` Guard in Timer Callbacks
**Source:** `scenes/combat/combat_scene.gd` lines 356–358
**Apply to:** Every `_on_*_timer_timeout()` function in `dungeon_scene.gd`
```gdscript
if not is_instance_valid(self):
    return
```

### Dictionary `.get(key, default)` for Intent and Phase Access
**Source:** `scenes/combat/combat_scene.gd` lines 374–382
**Apply to:** All new `match` cases in `_execute_enemy_turn()`, all `enemy_data.phases[i].get(key)` calls
```gdscript
var base_damage: int = intent.get("value", 0)
var hits: int = intent.get("hits", 1)
var shield: int = intent.get("block_value", 0)
```

### `GameState.transition_to()` — Never `change_scene_to_file()` Directly
**Source:** `scripts/autoloads/GameState.gd` lines 11–14
**Apply to:** `scenes/dungeon/dungeon_scene.gd` (combat entry), `scenes/combat/combat_scene.gd` (return to dungeon)
```gdscript
GameState.transition_to(GameState.Phase.COMBAT, "res://scenes/combat/combat_scene.tscn")
GameState.transition_to(GameState.Phase.DUNGEON, "res://scenes/dungeon/dungeon_scene.tscn")
```

### `Events.signal_name.emit(args)` — Autoload Signal Emission
**Source:** `scenes/combat/combat_scene.gd` lines 445–447
**Apply to:** `scenes/dungeon/dungeon_scene.gd` (emit `room_entered`, `combat_ended` reactions)
```gdscript
Events.room_entered.emit(room_id, room.type)
```

### `@onready` Node References with Null Guards in All UI Methods
**Source:** `scenes/combat/combat_scene.gd` lines 82–95, 517–534
**Apply to:** `scenes/dungeon/dungeon_scene.gd`
```gdscript
@onready var floor_layer: TileMapLayer = $FloorLayer
# ...in methods:
if floor_layer == null:
    return
```

### GUT Test File Structure (`extends GutTest`)
**Source:** `test/unit/test_combat_logic.gd` lines 1–8
**Apply to:** All three new test files
```gdscript
extends GutTest

## [Purpose comment referencing requirement IDs]
## [Notes on headless vs scene-tree tests]
```

---

## Confirmed Assumptions from Codebase Inspection

| Assumption in RESEARCH.md | Status | Evidence |
|---------------------------|--------|----------|
| A1: `GameState.pending_enemy` does NOT exist in Phase 2 | CONFIRMED | `GameState.gd` has only `current_phase` and `transition_to()` — no `pending_enemy` field |
| A3: CombatScene restarts itself after combat (`reload_current_scene`) | CONFIRMED | `combat_scene.gd` line 460: `get_tree().reload_current_scene()` — must be changed to `GameState.transition_to(DUNGEON, ...)` |
| A4: `multi_attack` format uses `hits` + `value` per hit | CONFIRMED in RESEARCH.md Pattern 8 | Must apply consistently in new intent cases and tests |

---

## No Analog Found

| File | Role | Data Flow | Reason |
|------|------|-----------|--------|
| `scenes/dungeon/dungeon_scene.tscn` | scene config | — | No .tscn file in the project serves as a structural analog for a TileMapLayer-based spatial scene; combat_scene.tscn is a Control-based UI scene. Node tree must be defined from scratch following RESEARCH.md Pattern 2 and the @onready pattern above. |

---

## Metadata

**Analog search scope:** `scripts/`, `scenes/`, `test/unit/`, `data/cards/`
**Files scanned:** 11 project GDScript files (excluding addons/gut/*)
**Pattern extraction date:** 2026-05-18
