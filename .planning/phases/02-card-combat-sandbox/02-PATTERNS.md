# Phase 2: Card Combat Sandbox - Pattern Map

**Mapped:** 2026-05-17
**Files analyzed:** 12 new/modified files
**Analogs found:** 12 / 12

---

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `scripts/resources/effects/block_effect.gd` | resource/effect | transform | `scripts/resources/effects/damage_effect.gd` | exact |
| `scripts/resources/effects/strength_effect.gd` | resource/effect | transform | `scripts/resources/effects/damage_effect.gd` | exact |
| `scripts/resources/effects/weakness_effect.gd` | resource/effect | transform | `scripts/resources/effects/damage_effect.gd` | exact |
| `scripts/resources/effects/vulnerability_effect.gd` | resource/effect | transform | `scripts/resources/effects/damage_effect.gd` | exact |
| `scripts/resources/enemy_data.gd` | resource/model | request-response | `scripts/resources/card_data.gd` | role-match |
| `scripts/autoloads/CardRegistry.gd` | service | CRUD | `scripts/autoloads/CardRegistry.gd` (modify) | exact |
| `scenes/combat/combat_scene.tscn` | scene | event-driven | `scenes/test_tilemap.tscn` (structural only) | partial |
| `scenes/combat/combat_scene.gd` | controller | event-driven | `scripts/autoloads/GameState.gd` (FSM pattern) | role-match |
| `scenes/combat/card_ui.gd` | component | request-response | `scripts/autoloads/RunData.gd` (data binding) | partial |
| `scripts/combat_logic.gd` | utility | transform | `scripts/resources/effects/damage_effect.gd` | role-match |
| `data/cards/strike.tres` | config | — | `data/tilesets/test_tileset.tres` (tres format) | partial |
| `data/cards/defend.tres` | config | — | `data/tilesets/test_tileset.tres` (tres format) | partial |
| `test/unit/test_combat_logic.gd` | test | — | `test/unit/test_damage_effect.gd` | exact |
| `test/unit/test_combat_fsm.gd` | test | — | `test/unit/test_damage_effect.gd` | role-match |
| `test/unit/test_card_resources.gd` | test | — | `test/unit/test_card_data.gd` | exact |

---

## Pattern Assignments

### `scripts/resources/effects/block_effect.gd` (resource/effect, transform)

**Analog:** `scripts/resources/effects/damage_effect.gd`

**Imports / class declaration pattern** (lines 1-4):
```gdscript
class_name DamageEffect
extends CardEffect

@export var amount: int = 0
```

**Core pattern — apply() with null-guard** (lines 9-13):
```gdscript
func apply(context: Dictionary) -> void:
    if context.get("target") == null:
        push_error("DamageEffect.apply: context.target is null")
        return
    context.target.take_damage(amount)
```

**Key difference for BlockEffect:** Block applies to `context.caster` (self-defense), NOT `context.target`. Copy the null-guard pattern but swap `"target"` for `"caster"` and key. The body adds to `status_effects["block"]` instead of calling `take_damage()`:

```gdscript
class_name BlockEffect
extends CardEffect

@export var amount: int = 0

func apply(context: Dictionary) -> void:
    if context.get("caster") == null:
        push_error("BlockEffect.apply: context.caster is null")
        return
    var caster = context.caster
    caster.status_effects["block"] = caster.status_effects.get("block", 0) + amount
```

---

### `scripts/resources/effects/strength_effect.gd` (resource/effect, transform)

**Analog:** `scripts/resources/effects/damage_effect.gd`

**Pattern:** Same class declaration and `@export var amount: int = 0` as DamageEffect. Apply to `context.caster` (Strength buffs the attacker). Body: `caster.status_effects["strength"] = caster.status_effects.get("strength", 0) + amount`.

**Null-guard template** (from damage_effect.gd lines 9-12):
```gdscript
func apply(context: Dictionary) -> void:
    if context.get("caster") == null:
        push_error("StrengthEffect.apply: context.caster is null")
        return
    var caster = context.caster
    caster.status_effects["strength"] = caster.status_effects.get("strength", 0) + amount
```

---

### `scripts/resources/effects/weakness_effect.gd` (resource/effect, transform)

**Analog:** `scripts/resources/effects/damage_effect.gd`

**Pattern:** Same structure. Apply to `context.target` (Weakness debuffs the target/enemy). Body: `target.status_effects["weakness"] = target.status_effects.get("weakness", 0) + amount`.

**Null-guard template** (from damage_effect.gd lines 9-12):
```gdscript
func apply(context: Dictionary) -> void:
    if context.get("target") == null:
        push_error("WeaknessEffect.apply: context.target is null")
        return
    var target = context.target
    target.status_effects["weakness"] = target.status_effects.get("weakness", 0) + amount
```

---

### `scripts/resources/effects/vulnerability_effect.gd` (resource/effect, transform)

**Analog:** `scripts/resources/effects/damage_effect.gd`

**Pattern:** Same structure. Apply to `context.target` (Vulnerability debuffs the target). Body: `target.status_effects["vulnerability"] = target.status_effects.get("vulnerability", 0) + amount`.

---

### `scripts/resources/enemy_data.gd` (resource/model, request-response)

**Analog:** `scripts/resources/card_data.gd`

**Class declaration + @export fields pattern** (card_data.gd lines 1-12):
```gdscript
class_name CardData
extends Resource

## Card definition — loaded from .tres files in data/cards/.
## NEVER add a card directly to a deck. Always call .deep_duplicate() first (see below).

@export var id: String = ""
@export var card_name: String = ""
@export var cost: int = 1
@export var description: String = ""
@export var effects: Array[CardEffect] = []
@export var art: Texture2D
```

**EnemyData follows the same pattern** — pure `extends Resource` with `@export` fields, no logic:
```gdscript
class_name EnemyData
extends Resource

@export var enemy_name: String = ""
@export var max_hp: int = 40
@export var intent_cycle: Array[Dictionary] = []
# Intent dict format: {"type": "attack"|"block", "value": int}
# Phase 2 stub: [{"type":"attack","value":6}, {"type":"block","value":5}]
```

No methods needed on EnemyData — CombatScene reads `intent_cycle` directly.

---

### `scripts/autoloads/CardRegistry.gd` (service, CRUD) — MODIFY EXISTING

**Analog:** `scripts/autoloads/CardRegistry.gd` (existing file — lines 1-14)

**Existing interface to preserve** (lines 1-14):
```gdscript
extends Node

var _cards: Dictionary = {}  # id -> CardData

func register_card(card: CardData) -> void:
    _cards[card.id] = card

func get_card(id: String) -> CardData:
    return _cards.get(id, null)
```

**Phase 2 addition:** Add `_ready()` that preloads and registers strike.tres and defend.tres. Pattern for preload comes from RESEARCH.md §Standard Stack:
```gdscript
func _ready() -> void:
    var strike: CardData = preload("res://data/cards/strike.tres")
    register_card(strike)
    var defend: CardData = preload("res://data/cards/defend.tres")
    register_card(defend)
```

Do NOT change `register_card()` or `get_card()` signatures — they are the permanent API.

---

### `scenes/combat/combat_scene.gd` (controller, event-driven)

**Analog:** `scripts/autoloads/GameState.gd` for FSM structure; `scripts/autoloads/Events.gd` for signal emit pattern.

**GameState FSM pattern** (GameState.gd lines 5-14):
```gdscript
enum Phase { MAIN_MENU, DUNGEON, COMBAT, SHOP, REWARD, DEATH, VICTORY }

var current_phase: Phase = Phase.MAIN_MENU

func transition_to(phase: Phase, scene_path: String = "") -> void:
    current_phase = phase
    if scene_path != "":
        get_tree().change_scene_to_file(scene_path)
```

**CombatScene mirrors this pattern** with a `State` enum and `_set_state()` dispatcher. The 6 state names are locked in ROADMAP.md and CONTEXT.md §Specifics:
```gdscript
extends Control

enum State {
    PLAYER_TURN,
    CARD_RESOLVE,
    ENEMY_INTENT,
    ENEMY_TURN,
    STATUS_PHASE,
    COMBAT_END
}

var state: State = State.PLAYER_TURN

func _set_state(new_state: State) -> void:
    state = new_state
    match state:
        State.PLAYER_TURN:   _start_player_turn()
        State.CARD_RESOLVE:  pass
        State.ENEMY_INTENT:  _show_enemy_intent()
        State.ENEMY_TURN:    _execute_enemy_turn()
        State.STATUS_PHASE:  _run_status_phase()
        State.COMBAT_END:    _end_combat()
```

**Events signal emit pattern** (Events.gd line 8, used across autoloads):
```gdscript
Events.card_played.emit(card_data)
Events.combat_ended.emit(victory)
Events.deck_reshuffled.emit()
```

**Scene transition pattern** (GameState.gd lines 11-14):
```gdscript
GameState.transition_to(GameState.Phase.DUNGEON, "res://scenes/dungeon.tscn")
```

**Error guard pattern** (damage_effect.gd lines 10-12):
```gdscript
if context.get("target") == null:
    push_error("DamageEffect.apply: context.target is null")
    return
```

**RunData read pattern** (RunData.gd lines 6-10):
```gdscript
var hp: int = 0
var max_hp: int = 80
var deck: Array[String] = []
# CombatScene reads: draw_pile.assign(RunData.deck)
# CombatScene writes at combat end: RunData.hp = player_entity.hp
```

---

### `scenes/combat/card_ui.gd` (component, request-response)

**No existing CardUI in codebase** — this is Phase 2's first UI component. Pattern is derived from RESEARCH.md Pattern 5 and Godot `_gui_input()` convention.

**Closest structural analog:** `scripts/autoloads/RunData.gd` for the `populate_from_save` data-binding pattern — CardUI has a `setup(data: CardData)` equivalent.

**Data-binding setup pattern** (RunData.gd lines 31-39):
```gdscript
func populate_from_save(data: Dictionary) -> void:
    hp = data.get("hp", max_hp)
    # ...
```

**CardUI setup equivalent** — bind Resource fields to UI nodes:
```gdscript
class_name CardUI
extends Panel

signal card_clicked(card_data: CardData)

var card_data: CardData

func setup(data: CardData) -> void:
    card_data = data
    $NameLabel.text = data.card_name
    $CostLabel.text = str(data.cost)
    $DescLabel.text = data.description
```

**Click handling** — use `_gui_input()` (Godot Control pattern, no codebase analog):
```gdscript
func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton \
            and event.button_index == MOUSE_BUTTON_LEFT \
            and event.pressed:
        card_clicked.emit(card_data)
```

**Flash animation** — use `create_tween().bind_node(self)` (RESEARCH.md §Code Examples):
```gdscript
func flash_unplayable() -> void:
    var tween := create_tween().bind_node(self)
    tween.tween_property(self, "modulate", Color("#FFC107"), 0.15)
    tween.tween_property(self, "modulate", Color.WHITE, 0.15)
```

---

### `scripts/combat_logic.gd` (utility, transform)

**Analog:** `scripts/resources/effects/damage_effect.gd` for the pattern of pure logic with no Node dependency.

**RefCounted (no Node) pattern:** DamageEffect extends Resource (not Node) — CombatLogic similarly must not extend Node. Use `extends RefCounted`:
```gdscript
class_name CombatLogic
extends RefCounted

## Pure combat math — no scene tree, no autoload access.
## Extracted from CombatScene so GUT tests run without a scene tree.
```

**Damage calculation** (from RESEARCH.md Pattern 3):
```gdscript
static func calculate_damage(base: int, attacker: Dictionary, defender: Dictionary) -> int:
    var dmg: float = float(base)
    dmg += float(attacker.status_effects.get("strength", 0))
    if attacker.status_effects.get("weakness", 0) > 0:
        dmg = floor(dmg * 0.75)
    if defender.status_effects.get("vulnerability", 0) > 0:
        dmg = ceil(dmg * 1.5)
    return int(dmg)

static func apply_damage_to(target: Dictionary, amount: int) -> void:
    var block: int = target.status_effects.get("block", 0)
    var absorbed: int = mini(block, amount)
    target.status_effects["block"] = block - absorbed
    target["hp"] = maxi(0, target["hp"] - (amount - absorbed))
```

---

### `data/cards/strike.tres` and `data/cards/defend.tres` (config)

**Analog:** `data/tilesets/test_tileset.tres` — demonstrates that `.tres` files are Godot Resource files saved by the editor, not hand-written. They reference the class by `class_name`.

**How to create:** In Godot editor: File > New Resource > CardData. Set fields in Inspector. Save as `data/cards/strike.tres`. The file references `scripts/resources/card_data.gd` via its `class_name CardData`.

**strike.tres field values:**
- `id = "strike"`
- `card_name = "Strike"`
- `cost = 1`
- `description = "Deal 6 damage."`
- `effects = [DamageEffect with amount=6]`

**defend.tres field values:**
- `id = "defend"`
- `card_name = "Defend"`
- `cost = 1`
- `description = "Gain 5 Block."`
- `effects = [BlockEffect with amount=5]`

---

### `test/unit/test_combat_logic.gd` (test)

**Analog:** `test/unit/test_damage_effect.gd` — exact match on structure.

**GUT test file header pattern** (test_damage_effect.gd lines 1-3):
```gdscript
extends GutTest

## GUT tests for DamageEffect.apply(context) (FOUN-03).
## Uses a StubTarget inner class — no scene tree required.
```

**Inner stub class pattern** (test_damage_effect.gd lines 7-11):
```gdscript
class StubTarget:
    var last_damage: int = 0
    func take_damage(amount: int) -> void:
        last_damage = amount
```

**Arrange/Act/Assert layout** (test_damage_effect.gd lines 13-28):
```gdscript
func test_apply_calls_take_damage_on_target() -> void:
    ## Arrange
    var effect := DamageEffect.new()
    effect.amount = 7
    var target := StubTarget.new()
    var context := { "caster": null, "target": target }

    ## Act
    effect.apply(context)

    ## Assert
    assert_eq(target.last_damage, 7, "apply() must call target.take_damage(amount) with the correct amount")
```

**push_error assertion pattern** (test_damage_effect.gd lines 41-54):
```gdscript
effect.apply(context)
assert_push_error_count(1, "apply() with null target must push_error exactly once")
```

**test_combat_logic.gd** tests pure static functions on CombatLogic — no inner stub needed for damage math, but entity Dictionary stubs replace scene nodes:
```gdscript
func test_vulnerability_increases_damage_by_50_percent_ceil() -> void:
    var defender := {"hp": 40, "max_hp": 40,
        "status_effects": {"block": 0, "strength": 0, "weakness": 0, "vulnerability": 1}}
    var attacker := {"status_effects": {"weakness": 0, "strength": 0}}
    var result: int = CombatLogic.calculate_damage(6, attacker, defender)
    assert_eq(result, 9, "6 * 1.5 = 9.0, ceiled = 9")
```

---

### `test/unit/test_card_resources.gd` (test)

**Analog:** `test/unit/test_card_data.gd` — exact match on GUT structure.

**Resource loading test pattern** (test_card_data.gd lines 8-25):
```gdscript
func test_deep_duplicate_returns_different_instance() -> void:
    ## Arrange
    var original := CardData.new()
    original.id = "strike"
    original.cost = 1

    ## Act
    var copy := original.deep_duplicate()

    ## Assert
    assert_not_null(copy, "deep_duplicate should not return null")
    assert_eq(copy.id, "strike", "id field must be copied to the duplicate")
```

**test_card_resources.gd** loads .tres files directly via `preload()`:
```gdscript
func test_strike_tres_has_correct_fields() -> void:
    var strike: CardData = preload("res://data/cards/strike.tres")
    assert_eq(strike.id, "strike", "strike.tres must have id='strike'")
    assert_eq(strike.cost, 1, "strike.tres must have cost=1")
    assert_false(strike.card_name.is_empty(), "strike.tres must have a non-empty card_name")
```

---

### `test/unit/test_combat_fsm.gd` (test)

**Analog:** `test/unit/test_damage_effect.gd` for GUT structure; `test/unit/test_save_manager.gd` for autoload access pattern.

**Autoload access in tests** (test_save_manager.gd lines 23-30):
```gdscript
func test_save_run_and_load_run_preserves_all_fields() -> void:
    ## Arrange — set non-default values for all 8 fields
    RunData.hp = 45
    RunData.deck = ["strike", "defend", "bash"]
    ## Act
    SaveManager.save_run(RunData)
    var loaded := SaveManager.load_run()
    ## Assert
    assert_eq(loaded.get("hp"), 45, "hp must survive round-trip")
```

**after_each cleanup pattern** (test_save_manager.gd lines 9-17):
```gdscript
func after_each() -> void:
    if SaveManager.has_active_run():
        SaveManager.delete_run()
```

**test_combat_fsm.gd** will either test CombatLogic (headless) or instantiate CombatScene and use `add_child_autoqfree()` (GUT pattern). Use CombatLogic for pure logic, avoid scene instantiation where possible.

---

## Shared Patterns

### Null-guard in apply() / any public method
**Source:** `scripts/resources/effects/damage_effect.gd` lines 9-12
**Apply to:** All four new CardEffect subclasses, CombatLogic public methods

```gdscript
if context.get("target") == null:
    push_error("ClassName.method: context.target is null")
    return
```

### Events signal emit
**Source:** `scripts/autoloads/Events.gd` lines 5-10
**Apply to:** `combat_scene.gd` (emit `card_played`, `combat_ended`, `deck_reshuffled`, `player_died`)

```gdscript
# Declared signals (permanent API — do not rename):
signal card_played(card_data: CardData)
signal combat_ended(victory: bool)
signal deck_reshuffled()
signal player_died()

# Emit pattern:
Events.card_played.emit(card_data)
Events.combat_ended.emit(true)
```

### Scene transition via GameState
**Source:** `scripts/autoloads/GameState.gd` lines 11-14
**Apply to:** `combat_scene.gd` `_end_combat()` method

```gdscript
GameState.transition_to(GameState.Phase.DUNGEON, "res://scenes/dungeon.tscn")
# Phase 2: no dungeon scene yet — transition_to(Phase.COMBAT, path) to restart, or show result screen
```

### Dictionary data with .get() defaults
**Source:** `scripts/autoloads/RunData.gd` lines 31-39; `scripts/autoloads/MetaData.gd` lines 11-15
**Apply to:** Entity dictionaries in `combat_scene.gd`, `combat_logic.gd`

```gdscript
# Always use .get(key, default) — never bare dict[key] on potentially-missing keys
target.status_effects.get("block", 0)
target.status_effects.get("weakness", 0)
```

### Resource @export fields (no logic)
**Source:** `scripts/resources/card_data.gd` lines 1-12; `scripts/resources/card_effect.gd` lines 1-12
**Apply to:** `enemy_data.gd`, all new effect Resources

```gdscript
class_name MyData
extends Resource

@export var field_name: Type = default_value
# NO methods except simple accessors — logic belongs in scripts, not Resources
```

### GUT test Arrange/Act/Assert
**Source:** `test/unit/test_damage_effect.gd` lines 13-28; `test/unit/test_card_data.gd` lines 8-25
**Apply to:** All three new test files

```gdscript
extends GutTest

func test_description_of_behavior() -> void:
    ## Arrange
    # ... setup
    ## Act
    # ... call
    ## Assert
    assert_eq(actual, expected, "human-readable failure message")
```

### Tween with bind_node (cleanup safety)
**Source:** RESEARCH.md Pattern 5 (no codebase analog yet — this is the first UI component)
**Apply to:** `card_ui.gd` flash animation, `combat_scene.gd` card play animation

```gdscript
var tween := create_tween().bind_node(self)
tween.tween_property(self, "modulate", Color("#FFC107"), 0.15)
tween.tween_property(self, "modulate", Color.WHITE, 0.15)
```

---

## No Analog Found

| File | Role | Data Flow | Reason |
|------|------|-----------|--------|
| `scenes/combat/combat_scene.tscn` | scene | event-driven | No existing game scene with UI nodes in codebase; `scenes/test_tilemap.tscn` is structural only. Build in Godot editor with Control node root. |
| `scenes/combat/card_ui.gd` (click handler) | component | request-response | No existing `_gui_input()` handler in codebase; pattern sourced from Godot docs and RESEARCH.md Pattern 5 |

---

## Metadata

**Analog search scope:** `scripts/`, `scenes/`, `test/`, `addons/gut/test.gd` (GUT base class)
**Files scanned:** 10 project source files + GUT addon reference
**Key constraint verified:** All new `.gd` files use GDScript only (no C#); all data types use `extends Resource`; no new autoloads added; `deep_duplicate()` called on all card draws from registry.
**Pattern extraction date:** 2026-05-17
