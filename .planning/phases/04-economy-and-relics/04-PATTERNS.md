# Phase 4: Economy and Relics — Pattern Map

**Mapped:** 2026-05-18
**Files analyzed:** 18 new/modified files
**Analogs found:** 17 / 18

---

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|---|---|---|---|---|
| `scripts/resources/relic_data.gd` | resource | CRUD | `scripts/resources/card_data.gd` | exact |
| `scripts/autoloads/RelicRegistry.gd` | provider/autoload | CRUD | `scripts/autoloads/CardRegistry.gd` | exact |
| `scenes/reward/reward_scene.gd` | controller/scene | request-response | `scenes/main/main_scene.gd` + `scenes/combat/combat_scene.gd` | role-match |
| `scenes/reward/reward_scene.tscn` | config | request-response | `scenes/combat/combat_scene.tscn` | role-match |
| `scenes/shop/shop_scene.gd` | controller/scene | CRUD | `scenes/combat/combat_scene.gd` | role-match |
| `scenes/shop/shop_scene.tscn` | config | CRUD | `scenes/combat/combat_scene.tscn` | role-match |
| `data/relics/*.tres` (×10) | config/data | CRUD | `data/enemies/goblin.tres` | exact |
| `data/cards/*.tres` (×6+) | config/data | CRUD | `data/cards/strike.tres` | exact |
| `test/unit/test_relic_registry.gd` | test | CRUD | `test/unit/test_card_resources.gd` | exact |
| `test/unit/test_economy.gd` | test | CRUD | `test/unit/test_save_manager.gd` | role-match |
| `scripts/autoloads/RunData.gd` (modified) | provider/autoload | CRUD | `scripts/autoloads/RunData.gd` | self |
| `scripts/autoloads/CardRegistry.gd` (modified) | provider/autoload | CRUD | `scripts/autoloads/CardRegistry.gd` | self |
| `scripts/autoloads/GameState.gd` (modified) | provider/autoload | request-response | `scripts/autoloads/GameState.gd` | self |
| `project.godot` (modified) | config | — | `project.godot` | self |
| `scenes/combat/combat_scene.gd` (modified) | controller/scene | event-driven | `scenes/combat/combat_scene.gd` | self |
| `scenes/dungeon/dungeon_scene.gd` (modified) | controller/scene | event-driven | `scenes/dungeon/dungeon_scene.gd` | self |
| DeckViewerLayer (inline in combat + dungeon .tscn) | component/UI | request-response | `scenes/dungeon/dungeon_scene.gd:_show_victory_overlay()` | role-match |
| RelicRow HBoxContainer (inline in HUDs) | component/UI | request-response | `scenes/dungeon/dungeon_scene.gd:_update_hud()` | role-match |

---

## Pattern Assignments

### `scripts/resources/relic_data.gd` (resource, CRUD)

**Analog:** `scripts/resources/card_data.gd`

**Imports / class declaration pattern** (lines 1–5):
```gdscript
class_name CardData
extends Resource

## Card definition — loaded from .tres files in data/cards/.
## NEVER add a card directly to a deck. Always call .deep_duplicate() first (see below).
```
Copy verbatim, change `CardData` → `RelicData`, update comment.

**Export fields pattern** (lines 7–12):
```gdscript
@export var id: String = ""
@export var card_name: String = ""
@export var cost: int = 1
@export var description: String = ""
@export var effects: Array[CardEffect] = []
@export var art: Texture2D
```
For `RelicData`, replace with:
```gdscript
@export var id: String = ""
@export var relic_name: String = ""
@export var description: String = ""
@export var art: Texture2D           ## null in Phase 4 (programmer art)
@export var trigger_signal: String = ""  ## Matches Events signal name or "none"
@export var effect_type: String = ""     ## e.g. "add_block", "add_strength", "add_credits"
@export var effect_value: int = 0
@export var placeholder_color: Color = Color(0.533, 0.533, 0.533, 1)  ## ColorRect icon tint
```
No `deep_duplicate()` method needed — relics are never added to a mutable combat structure.

---

### `scripts/autoloads/RelicRegistry.gd` (autoload, CRUD)

**Analog:** `scripts/autoloads/CardRegistry.gd`

**Full analog** (lines 1–23 — entire file):
```gdscript
extends Node

## Card lookup by ID. Callers must null-check the return value.
var _cards: Dictionary = {}  # id -> CardData

func _ready() -> void:
    var strike: CardData = load("res://data/cards/strike.tres")
    register_card(strike)
    var defend: CardData = load("res://data/cards/defend.tres")
    register_card(defend)

func register_card(card: CardData) -> void:
    _cards[card.id] = card

func get_card(id: String) -> CardData:
    return _cards.get(id, null)
```

Copy this structure for `RelicRegistry.gd`, substituting:
- `_cards` → `_relics`
- `CardData` → `RelicData`
- `register_card()` → `register_relic()`
- `get_card()` → `get_relic()`
- Add `get_all_ids() -> Array: return _relics.keys()`
- Add `_connect_active_relics()` call at end of `_ready()`
- Add `apply_combat_start_effects(player_entity)` method (see Pattern below)
- Store all 10 explicit `load("res://data/relics/X.tres")` calls (no DirAccess — matches CardRegistry convention; see RESEARCH.md A2)

**Additional method pattern** — `apply_combat_start_effects()`:
```gdscript
func apply_combat_start_effects(player_entity) -> void:
    for relic_id in RunData.relics:
        var relic: RelicData = get_relic(relic_id)
        if relic == null or relic.trigger_signal != "combat_started":
            continue
        match relic.effect_type:
            "add_block":
                player_entity.status_effects["block"] = (
                    player_entity.status_effects.get("block", 0) + relic.effect_value
                )
            "add_strength":
                player_entity.status_effects["strength"] = (
                    player_entity.status_effects.get("strength", 0) + relic.effect_value
                )
            "heal_hp":
                player_entity.hp = mini(
                    player_entity.hp + relic.effect_value, player_entity.max_hp
                )
```
Pattern for `add_block` application matches `combat_scene.gd` lines 469–471 (enemy block intent):
```gdscript
enemy_entity.status_effects["block"] = (
    enemy_entity.status_effects.get("block", 0) + intent.get("value", 0)
)
```

**`lucky_coin` room_entered connection pattern** — mirrors `Events.room_entered` usage in `dungeon_scene.gd` line 344:
```gdscript
Events.room_entered.emit(room_id, room.get("type", ""))
```
RelicRegistry connects a lambda that filters on signal args:
```gdscript
var cb := func(room_id: int, room_type: String): _on_room_entered(room_id, room_type)
Events.room_entered.connect(cb)
_relic_connections.append(cb)
```

**`get_all_ids()` helper — also add to `CardRegistry.gd`:**
```gdscript
func get_all_ids() -> Array:
    return _cards.keys()
```

---

### `scenes/reward/reward_scene.gd` (controller/scene, request-response)

**Primary analog:** `scenes/main/main_scene.gd` (scene-to-scene transition pattern)
**Secondary analog:** `scenes/combat/combat_scene.gd` (CardUI instantiation + deep_duplicate)

**Scene controller class declaration pattern** (main_scene.gd lines 1–3):
```gdscript
extends Node

@onready var _new_game_btn: Button = $UI/VBox/NewGameButton
```
RewardScene uses `extends Control` (it is a UI scene, not Node2D).

**GameState.transition_to() call pattern** (main_scene.gd lines 11–12):
```gdscript
RunData.reset_for_new_run()
GameState.transition_to(GameState.Phase.DUNGEON, "res://scenes/dungeon/dungeon_scene.tscn")
```
RewardScene calls this at the end of `_on_card_selected()` and `_on_skip_pressed()`:
```gdscript
GameState.transition_to(GameState.Phase.DUNGEON, "res://scenes/dungeon/dungeon_scene.tscn")
```

**CardUI instantiation pattern** (combat_scene.gd lines 668–679):
```gdscript
func _spawn_card_ui(card_data: CardData) -> void:
    var card_ui_scene: PackedScene = preload("res://scenes/combat/card_ui.tscn")
    var card_ui: CardUI = card_ui_scene.instantiate() as CardUI
    if card_ui == null:
        push_error("CombatScene._spawn_card_ui: card_ui.tscn did not produce a CardUI node")
        return
    card_ui.setup(card_data)
    card_ui.card_clicked.connect(_on_card_clicked)
    if hand_area != null:
        hand_area.add_child(card_ui)
    card_ui.set_playable(current_energy >= card_data.cost)
```
RewardScene reuses `card_ui.tscn`. Connect `card_clicked` to `_on_card_selected()`. Set `set_playable(true)` for all reward cards (no energy gate in reward).

**deep_duplicate() + ID-only storage pattern** (RESEARCH.md Pattern 3):
```gdscript
func _on_card_selected(card_data: CardData) -> void:
    var new_copy: CardData = card_data.deep_duplicate()  # safety — don't mutate registry resource
    RunData.deck.append(new_copy.id)                     # store ID only, not the Resource
    GameState.transition_to(GameState.Phase.DUNGEON,
        "res://scenes/dungeon/dungeon_scene.tscn")
```

**Seeded RNG for card pool selection** (mirrors combat_scene.gd line 168):
```gdscript
rng.seed = max(1, RunData.dungeon_seed + RunData.floor * 1000)
```
RewardScene uses a different offset to avoid collision with combat seed:
```gdscript
rng.seed = max(1, RunData.dungeon_seed + RunData.floor * 1000 + 100)
```

**Consume-once pending field pattern** (combat_scene.gd lines 133–135):
```gdscript
if enemy_data == null and GameState.pending_enemy != null:
    enemy_data = GameState.pending_enemy
    GameState.pending_enemy = null
```
RewardScene reads `GameState.pending_loot_card_id` and clears it in `_ready()`:
```gdscript
var loot_id: String = GameState.pending_loot_card_id
GameState.pending_loot_card_id = ""  # consume-once
```

---

### `scenes/shop/shop_scene.gd` (controller/scene, CRUD)

**Primary analog:** `scenes/combat/combat_scene.gd` (seeded RNG, UI state, scene transition)
**Secondary analog:** `scenes/dungeon/dungeon_scene.gd` (_update_hud, Label update pattern)

**Seeded RNG initialization pattern** (combat_scene.gd line 168; dungeon_scene.gd line 461):
```gdscript
## combat_scene.gd
rng.seed = max(1, RunData.dungeon_seed + RunData.floor * 1000)

## dungeon_scene.gd _assign_enemy_ids()
rng.seed = max(1, RunData.dungeon_seed + RunData.floor * 1000 + 999)
```
ShopScene uses offset 500 (per RESEARCH.md Pattern 4) to avoid collision:
```gdscript
rng.seed = max(1, RunData.dungeon_seed + RunData.floor * 1000 + 500)
```

**Credits deduction guard** (RESEARCH.md Security section):
```gdscript
if RunData.credits < price:
    _show_error("Not enough credits.")
    return
RunData.credits -= price
```
Pattern mirrors the energy guard in combat_scene.gd lines 253–258:
```gdscript
if current_energy < card_data.cost:
    _flash_card_ui(card_data)
    return
```

**HUD label update pattern** (dungeon_scene.gd lines 445–453):
```gdscript
func _update_hud() -> void:
    if floor_label != null:
        floor_label.text = "Floor %d / 3" % RunData.floor
    if player_hp_bar != null:
        player_hp_bar.max_value = RunData.max_hp
        player_hp_bar.value = RunData.hp
    if player_hp_label != null:
        player_hp_label.text = "%d / %d HP" % [RunData.hp, RunData.max_hp]
```
ShopScene updates a credits label using the same null-guarded pattern:
```gdscript
func _update_credits_label() -> void:
    if credits_label != null:
        credits_label.text = "Credits: %d cr" % RunData.credits
```

**Tween animation pattern** (combat_scene.gd lines 729–734):
```gdscript
func _flash_damage_on_hp_bar(bar: ProgressBar) -> void:
    if bar == null:
        return
    var tween := create_tween().bind_node(bar)
    tween.tween_property(bar, "modulate", Color("#FF4444"), 0.1)
    tween.tween_property(bar, "modulate", Color.WHITE, 0.1)
```
Credit award popup in CombatScene uses `create_tween().bind_node(self)` — same pattern.

**Scene exit transition pattern** (main_scene.gd line 12):
```gdscript
GameState.transition_to(GameState.Phase.DUNGEON, "res://scenes/dungeon/dungeon_scene.tscn")
```
ShopScene "Leave" button calls exactly this.

**Deck removal minimum guard**:
```gdscript
if RunData.deck.size() <= 2:
    _show_error("Deck too small to remove a card.")
    return
```
Pattern follows the energy guard structure (fail-fast with early return).

---

### `data/relics/*.tres` (×10) (config/data, CRUD)

**Analog:** `data/enemies/goblin.tres`

**Full .tres format** (goblin.tres lines 1–10):
```
[gd_resource type="Resource" script_class="EnemyData" format=3 uid="uid://enemy03goblin01"]

[ext_resource type="Script" path="res://scripts/resources/enemy_data.gd" id="1_enemy"]

[resource]
script = ExtResource("1_enemy")
enemy_name = "Goblin"
max_hp = 20
intent_cycle = [{"type": "attack", "value": 6}, {"type": "attack", "value": 6}, {"type": "weakness", "value": 1}]
phases = []
```
Relic .tres follow the same format. Example for `iron_plating.tres`:
```
[gd_resource type="Resource" script_class="RelicData" format=3 uid="uid://relic01ironplating"]

[ext_resource type="Script" path="res://scripts/resources/relic_data.gd" id="1_relic"]

[resource]
script = ExtResource("1_relic")
id = "iron_plating"
relic_name = "Iron Plating"
description = "Start each combat with 4 Block."
trigger_signal = "combat_started"
effect_type = "add_block"
effect_value = 4
placeholder_color = Color(0.576, 0.647, 0.675, 1)
```
UIDs must be unique per file. Generate with pattern `uid://relic01<name>` etc.

---

### `data/cards/*.tres` (×6+) (config/data, CRUD)

**Analog:** `data/cards/strike.tres`

**Full .tres format** (strike.tres lines 1–17):
```
[gd_resource type="Resource" load_steps=4 format=3 uid="uid://comb02strike1"]

[ext_resource type="Script" path="res://scripts/resources/card_data.gd" id="1_carddata"]
[ext_resource type="Script" path="res://scripts/resources/effects/damage_effect.gd" id="2_damage"]

[sub_resource type="Resource" id="DamageEffect_1"]
script = ExtResource("2_damage")
amount = 6

[resource]
script = ExtResource("1_carddata")
id = "strike"
card_name = "Strike"
cost = 1
description = "Deal 6 damage."
effects = Array[Resource]([SubResource("DamageEffect_1")])
```
New cards follow the same structure. Use `block_effect.gd`, `strength_effect.gd`, `weakness_effect.gd`, or `vulnerability_effect.gd` from `scripts/resources/effects/` as needed.

---

### `test/unit/test_relic_registry.gd` (test, CRUD)

**Analog:** `test/unit/test_card_resources.gd` (for .tres load tests) + `test/unit/test_card_data.gd` (for deep_duplicate/structural tests)

**GUT test class declaration pattern** (test_card_resources.gd line 1):
```gdscript
extends GutTest
```

**Load-from-.tres test pattern** (test_card_resources.gd lines 8–10):
```gdscript
func test_strike_has_correct_id() -> void:
    var strike: CardData = load("res://data/cards/strike.tres")
    assert_eq(strike.id, "strike", "strike.tres must have id='strike'")
```
Apply same pattern for each relic:
```gdscript
func test_iron_plating_loads_correctly() -> void:
    var relic: RelicData = load("res://data/relics/iron_plating.tres")
    assert_not_null(relic, "iron_plating.tres must load without error")
    assert_eq(relic.id, "iron_plating", "id must be 'iron_plating'")
    assert_eq(relic.trigger_signal, "combat_started", "trigger_signal must be 'combat_started'")
    assert_eq(relic.effect_type, "add_block", "effect_type must be 'add_block'")
    assert_eq(relic.effect_value, 4, "effect_value must be 4")
```

**Registry lookup test pattern** (test_card_resources.gd pattern + CardRegistry structure):
```gdscript
func test_relic_registry_get_relic_returns_correct_data() -> void:
    var relic: RelicData = RelicRegistry.get_relic("iron_plating")
    assert_not_null(relic, "RelicRegistry.get_relic('iron_plating') must not return null")
    assert_eq(relic.relic_name, "Iron Plating")
```

**apply_combat_start_effects test pattern** (mirrors test_card_data.gd structural isolation test):
```gdscript
func test_apply_combat_start_effects_adds_block() -> void:
    ## Arrange
    RunData.relics = ["iron_plating"]
    var fake_entity = {"status_effects": {"block": 0, "strength": 0}}  ## dict mock
    ## Act
    RelicRegistry.apply_combat_start_effects(fake_entity)
    ## Assert
    assert_eq(fake_entity.status_effects["block"], 4,
        "iron_plating must add 4 block at combat start")
```
Note: `apply_combat_start_effects()` takes a CombatEntity-like object. In unit tests, pass a Dictionary with the same shape (same pattern as `combat_scene.gd:CombatEntity.as_dict()`).

---

### `test/unit/test_economy.gd` (test, CRUD)

**Analog:** `test/unit/test_save_manager.gd` (RunData field mutation tests)

**Setup/teardown pattern** (test_save_manager.gd lines 9–17):
```gdscript
func after_each() -> void:
    ## Clean up save files after every test to prevent cross-test contamination.
    if SaveManager.has_active_run():
        SaveManager.delete_run()
```
test_economy.gd resets RunData fields in `before_each()`:
```gdscript
func before_each() -> void:
    RunData.credits = 0
    RunData.deck = ["strike", "defend", "strike"]  ## 3-card test deck
```

**RunData field mutation test pattern** (test_save_manager.gd lines 23–29):
```gdscript
func test_save_run_and_load_run_preserves_all_fields() -> void:
    RunData.hp = 45
    RunData.gold = 150
    ...
    assert_eq(loaded.get("gold"), 150, "gold must survive round-trip")
```
Economy tests mutate `RunData.credits` directly:
```gdscript
func test_credit_award_increments_credits() -> void:
    RunData.credits = 0
    RunData.credits += 25  ## simulated enemy drop
    assert_eq(RunData.credits, 25, "credit award must increment RunData.credits")
```

---

### `scripts/autoloads/RunData.gd` — credits rename (modified)

**Self-analog:** `scripts/autoloads/RunData.gd` (lines 1–48)

**Fields to rename** (lines 8, 23, 40):
- Line 8: `var gold: int = 0` → `var credits: int = 0`
- Line 23: `gold = 0` → `credits = 0`
- Line 40: `gold = data.get("gold", 0)` → `credits = data.get("credits", 0)`

**populate_from_save() forward-compatibility pattern** (lines 37–47):
```gdscript
func populate_from_save(data: Dictionary) -> void:
    hp = data.get("hp", max_hp)
    max_hp = data.get("max_hp", 80)
    gold = data.get("gold", 0)          ## <-- rename key to "credits"
    floor = data.get("floor", 1)
    deck.assign(data.get("deck", []))
    ...
```
The `.get(key, default)` pattern is already established — just change the key string.

---

### `scenes/combat/combat_scene.gd` — HUD + credit award + REWARD routing (modified)

**Self-analog:** existing file (reviewed above)

**Key modification points:**

**Credit award in `_on_restart_timer_timeout()`** (lines 572–594 — add after line 579):
```gdscript
if victory:
    ## Phase 4: award credits before routing (15-40 cr per enemy)
    RunData.credits += rng.randi_range(15, 40)
    ## TODO: show credit popup Tween here (bind_node pattern)
```
RNG is already available as `rng` (line 124). The seeded RNG is reset in `_start_combat()` — the extra call here uses the same RNG object, which is acceptable for non-seeded award amounts. For seeded amounts, use `rng.randi_range()` directly.

**REWARD routing in `_on_restart_timer_timeout()`** (lines 584–594 — add before final transition):
```gdscript
## Phase 4: non-boss victory → RewardScene
if not (RunData.floor == 3 and GameState.pending_room_type == "boss"):
    GameState.pending_loot_card_id = _pending_loot_card_id  ## set from room data
    GameState.pending_room_id = -1
    GameState.pending_room_type = ""
    GameState.transition_to(GameState.Phase.REWARD, "res://scenes/reward/reward_scene.tscn")
    return
```

**DeckViewerLayer toggle — `_input()` guard pattern** (from RESEARCH.md Pattern 6):
```gdscript
func _input(event: InputEvent) -> void:
    if deck_viewer_layer.visible and event.is_action_pressed("ui_cancel"):
        deck_viewer_layer.visible = false
        get_viewport().set_input_as_handled()
```
Uses `get_viewport().set_input_as_handled()` — same pattern as all input-consuming nodes.

**RelicRegistry hook in `_start_combat()`** (after line 190, before `_set_state`):
```gdscript
## Phase 4: apply relic effects that fire at combat start
RelicRegistry.apply_combat_start_effects(player_entity)
```

---

### `scenes/dungeon/dungeon_scene.gd` — shop case + floor loot (modified)

**Self-analog:** existing file (reviewed above)

**Shop room case in `_handle_room_entry()`** (line 378 — replace `"shop", "rest": pass`):
```gdscript
"shop":
    _can_move = false
    GameState.transition_to(GameState.Phase.SHOP, "res://scenes/shop/shop_scene.tscn")
"rest":
    pass   ## Phase 5 stub
```
Pattern mirrors the combat case (lines 349–362): set `_can_move = false` before transition.

**Floor loot extension in `_assign_enemy_ids()`** (after line 465):
```gdscript
if room.get("type", "") == "combat":
    var idx: int = rng.randi_range(0, ENEMY_IDS.size() - 1)
    room["enemy_id"] = ENEMY_IDS[idx]
    ## Phase 4: 30% floor loot chance
    room["floor_loot"] = (rng.randf() < 0.30)
    if room["floor_loot"]:
        var all_ids: Array = CardRegistry.get_all_ids()
        room["loot_card_id"] = all_ids[rng.randi_range(0, all_ids.size() - 1)]
```
The seeded `rng` is already initialized at line 461. `randf()` is called after `randi_range()` on the same RNG — ordering must be deterministic (always same calls, same order per room).

**Set pending_loot_card_id before REWARD transition** (in `_handle_room_entry()` combat case, or in CombatScene per RESEARCH.md Pitfall 3):
```gdscript
## In CombatScene._on_restart_timer_timeout() — read room loot flag from RunData:
var room_data: Dictionary = RunData.room_data_for_id(pending_room_id)  ## or stored locally
GameState.pending_loot_card_id = room_data.get("loot_card_id", "")
```
Alternative: store loot card ID in a dedicated `GameState.pending_loot_card_id: String = ""` field (add to GameState), set by DungeonScene before combat transition (same pattern as `pending_enemy`).

---

### DeckViewerLayer — CanvasLayer overlay (inline in .tscn files)

**Analog:** `scenes/dungeon/dungeon_scene.gd:_show_victory_overlay()` (lines 421–438)

**CanvasLayer overlay creation pattern** (dungeon_scene.gd lines 427–437):
```gdscript
var overlay := ColorRect.new()
overlay.color = Color(0, 0, 0, 0.7)
overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
var label := Label.new()
label.text = "Victory! Run Complete."
label.add_theme_font_size_override("font_size", 24)
label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
overlay.add_child(label)
$HUD.add_child(overlay)
_can_move = false
```
DeckViewerLayer is a persistent node (added in .tscn, not created at runtime). Its Backdrop ColorRect must have `mouse_filter = Control.MOUSE_FILTER_STOP` (RESEARCH.md Pitfall 5). Node path: `$DeckViewerLayer/DeckPanel/PanelVBox/CardList/CardListVBox`.

**CardList row creation pattern** (RESEARCH.md Pattern 6):
```gdscript
func _populate_deck_viewer() -> void:
    for child in card_list_vbox.get_children():
        child.queue_free()
    for card_id in RunData.deck:
        var card: CardData = CardRegistry.get_card(card_id)
        if card == null:
            continue
        var row := Label.new()
        row.text = "%s  %d cr  · %s" % [card.card_name, card.cost, card.description]
        row.add_theme_font_size_override("font_size", 14)
        card_list_vbox.add_child(row)
```

---

### RelicRow HBoxContainer (inline in HUD .tscn files)

**Analog:** `scenes/dungeon/dungeon_scene.gd:_update_hud()` (lines 445–453)

**HUD update pattern** (dungeon_scene.gd lines 445–453):
```gdscript
func _update_hud() -> void:
    if floor_label != null:
        floor_label.text = "Floor %d / 3" % RunData.floor
    if player_hp_bar != null:
        player_hp_bar.max_value = RunData.max_hp
        player_hp_bar.value = RunData.hp
```
RelicRow populates from `RunData.relics` using the same null-guarded iteration:
```gdscript
func _update_relic_row() -> void:
    if relic_row == null:
        return
    for child in relic_row.get_children():
        child.queue_free()
    for relic_id in RunData.relics:
        var relic: RelicData = RelicRegistry.get_relic(relic_id)
        if relic == null:
            continue
        var icon := ColorRect.new()
        icon.color = relic.placeholder_color
        icon.custom_minimum_size = Vector2(24, 24)
        icon.tooltip_text = "%s — %s" % [relic.relic_name, relic.description]
        relic_row.add_child(icon)
```

---

## Shared Patterns

### Scene Transition (all new scenes)
**Source:** `scenes/main/main_scene.gd` line 12; `scenes/combat/combat_scene.gd` lines 585–594
**Apply to:** `reward_scene.gd`, `shop_scene.gd`, `combat_scene.gd` (modified)
```gdscript
GameState.transition_to(GameState.Phase.DUNGEON, "res://scenes/dungeon/dungeon_scene.tscn")
```
All scene transitions go through `GameState.transition_to()` — never call `get_tree().change_scene_to_file()` directly.

### Null-safe `@onready` guards (all new scenes)
**Source:** `scenes/combat/combat_scene.gd` lines 700–718; `scenes/dungeon/dungeon_scene.gd` lines 445–453
**Apply to:** `reward_scene.gd`, `shop_scene.gd`, all HUD update methods
```gdscript
if my_label != null:
    my_label.text = "..."
```
Every `@onready` node reference must have a null guard in methods that access it.

### Seeded RNG initialization (shop + reward)
**Source:** `scenes/combat/combat_scene.gd` line 168; `scenes/dungeon/dungeon_scene.gd` line 461
**Apply to:** `shop_scene.gd`, `reward_scene.gd`, `dungeon_scene.gd` (floor loot extension)
```gdscript
var rng := RandomNumberGenerator.new()
rng.seed = max(1, RunData.dungeon_seed + RunData.floor * 1000 + <unique_offset>)
```
Offsets in use: 0 (combat), 999 (enemy assign), 500 (shop), 100 (reward).

### Tween with `bind_node()` (no `await`)
**Source:** `scenes/combat/combat_scene.gd` lines 729–734; line 415
**Apply to:** Credit award popup in `combat_scene.gd`, any ShopScene purchase animation
```gdscript
var tween := create_tween().bind_node(self)
tween.tween_property(node, "property", target_value, duration)
tween.tween_callback(node.queue_free)  # cleanup callback
```
Never use `await` with timers or tweens — use `connect(callback, CONNECT_ONE_SHOT)` or `bind_node()`.

### Consume-once `GameState.pending_*` pattern
**Source:** `scenes/combat/combat_scene.gd` lines 133–136
**Apply to:** `reward_scene.gd` reading `GameState.pending_loot_card_id`
```gdscript
if GameState.pending_enemy != null:
    enemy_data = GameState.pending_enemy
    GameState.pending_enemy = null   ## consume immediately in _ready()
```

### `RunData.relics` — IDs only, never Resources
**Source:** `scripts/autoloads/RunData.gd` line 11 (comment); `scripts/resources/card_data.gd` lines 14–20
**Apply to:** `relay_scene.gd`, `shop_scene.gd`, `RelicRegistry.gd`
```gdscript
## NEVER store RelicData objects in RunData.relics.
## Always store the .id string. Look up via RelicRegistry.get_relic(id).
RunData.relics.append(relic.id)
```

---

## No Analog Found

| File | Role | Data Flow | Reason |
|------|------|-----------|--------|
| `scenes/reward/reward_scene.tscn` (node structure) | config | request-response | No existing full-screen UI Control scene in the project; `combat_scene.tscn` is the closest but its node structure is battle-specific. Planner should define layout from scratch following RESEARCH.md §UI-SPEC.md references and CardUI reuse. |

---

## Metadata

**Analog search scope:** `scripts/`, `scenes/`, `test/unit/`, `data/`
**Files scanned:** 14 project GDScript files + 4 .tres data files
**Pattern extraction date:** 2026-05-18
