# Phase 6: Meta-Progression and Save/Load - Pattern Map

**Mapped:** 2026-05-19
**Files analyzed:** 21 (8 modified autoloads/scenes + 1 new scene + 13 placeholder data + 6 tests)
**Analogs found:** 21 / 21 (100% — every new/modified file has a close analog in-tree)

---

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `scripts/autoloads/SaveManager.gd` (modify) | service (file I/O) | file-I/O | `scripts/autoloads/SaveManager.gd` (self — extension) | exact |
| `scripts/autoloads/MetaData.gd` (modify) | model (autoload data) | CRUD + populate_from_save | `scripts/autoloads/RunData.gd` (sibling autoload) | exact |
| `scripts/autoloads/RunData.gd` (modify) | model (autoload data) | populate_from_save + reset | self (extension) | exact |
| `scripts/autoloads/GameState.gd` (modify) | service (scene routing) | event-driven (consume-once pending_*) | self + pending_loot_card_id pattern | exact |
| `scripts/autoloads/RunStats.gd` (modify) | model (telemetry) | event-driven (Events.combat_ended) | self (extension; same pattern as `_on_card_played`) | exact |
| `scripts/autoloads/CardRegistry.gd` (modify) | service (registry) | CRUD (registry add + filter) | self + `RelicRegistry._register()` | exact |
| `scripts/autoloads/RelicRegistry.gd` (modify) | service (registry) | CRUD (registry add + filter) | self (extension) | exact |
| `scenes/combat/combat_scene.gd` (modify, `_on_restart_timer_timeout`) | controller (scene FSM) | event-driven + scene transition | self lines 607–641 + `_show_credit_award_popup` (621–622) | exact |
| `scenes/main/main_scene.gd` (modify) | controller (scene root) | request-response (button → transition) | self + `_on_new_game_pressed` (10–12) | exact |
| `scenes/run_summary/run_summary_scene.tscn` (create) | scene (UI presentation) | request-response | `scenes/shop/shop_scene.tscn` + `scenes/reward/reward_scene.tscn` | role-match (programmer-art UI) |
| `scripts/scenes/run_summary_scene.gd` (create) | controller (scene root) | one-shot read of consume-once `pending_run_outcome` | `scenes/reward/reward_scene.gd` (consume-once + leave button) | role-match |
| `data/cards/unlockable_card_01..08.tres` (create) | model (Resource data) | static load | `data/cards/strike.tres` | exact |
| `data/relics/unlockable_relic_01..05.tres` (create) | model (Resource data) | static load | `data/relics/lucky_coin.tres` + `iron_plating.tres` | exact |
| `test/unit/test_meta_data.gd` (create) | test | GUT round-trip | `test/unit/test_save_manager.gd` (meta round-trip section) | exact |
| `test/unit/test_save_manager.gd` (modify/extend) | test | GUT round-trip | self (extension) | exact |
| `test/unit/test_run_data_buffs.gd` (create) | test | GUT reset/state | `test/unit/test_save_manager.gd` populate section | role-match |
| `test/unit/test_run_stats_kills.gd` (create) | test | GUT event-driven | `test/unit/test_run_stats.gd` (test_card_played_increments_per_card) | exact |
| `test/unit/test_permadeath_flow.gd` (create) | test (integration) | event-driven cascade | `test/unit/test_run_stats.gd` test_player_died_triggers_flush_to_disk + test_dungeon_scene_integration | role-match |
| `test/unit/test_unlocked_pool.gd` (create) | test | GUT registry filter | `test/unit/test_relic_registry.gd` (test_all_10_relics_have_unique_ids) | exact |

---

## Pattern Assignments

### `scripts/autoloads/SaveManager.gd` (extend save_run/save_meta schemas, add load_run_with_routing)

**Analog:** self — extend in-place; **do not** introduce a new file. Two existing methods are the reference pattern.

**Existing save_run() pattern** (`scripts/autoloads/SaveManager.gd:9-25`):
```gdscript
func save_run(run_data: RunData) -> void:
    var file := FileAccess.open(RUN_SAVE_PATH, FileAccess.WRITE)
    if file == null:
        push_error("SaveManager: could not open run save for writing: " + str(FileAccess.get_open_error()))
        return
    file.store_var({
        "hp": run_data.hp,
        "max_hp": run_data.max_hp,
        "credits": run_data.credits,
        "floor": run_data.floor,
        "deck": run_data.deck,
        "relics": run_data.relics,
        "dungeon_seed": run_data.dungeon_seed,
        "status_effects": run_data.status_effects
    })
```
**Copy pattern for Phase 6:** add two new keys at the bottom of the same dictionary literal:
```gdscript
        "cleared_rooms": run_data.cleared_rooms,
        "return_room_id": run_data.return_room_id,
        "last_phase": int(GameState.current_phase),         # NEW (D-R-02)
        "last_scene_path": _scene_path_for_phase(GameState.current_phase)  # NEW (D-R-02)
```
Note `cleared_rooms` / `return_room_id` already live on RunData (lines 14, 21) but are missing from the existing save_run literal — Phase 6 must add them too, or `populate_from_save()` already defaults them in (RunData.gd:52, 54). Verify before deciding.

**Existing save_meta() pattern** (`SaveManager.gd:42-52`):
```gdscript
file.store_var({
    "unlocked_cards": meta_data.unlocked_cards,
    "unlocked_relics": meta_data.unlocked_relics,
    "permanent_buffs": meta_data.permanent_buffs,
    "run_count": meta_data.run_count
})
```
**Copy pattern:** append one key:
```gdscript
    "data_fragments": meta_data.data_fragments
```

**load_run_with_routing() new helper** — model after existing `load_run()` (`SaveManager.gd:27-34`):
```gdscript
func load_run() -> Dictionary:
    if not FileAccess.file_exists(RUN_SAVE_PATH):
        return {}
    var file := FileAccess.open(RUN_SAVE_PATH, FileAccess.READ)
    if file == null:
        push_error("SaveManager: could not open run save for reading")
        return {}
    return file.get_var()
```
The new helper returns the same Dictionary but exposes `last_phase` / `last_scene_path` with safe defaults via `.get(key, default)` (matches D-R-04 + RunData populate_from_save pattern).

---

### `scripts/autoloads/MetaData.gd` (data_fragments + BUFF_CATALOG + mutation API)

**Analog:** sibling autoload `RunData.gd` — same shape (typed vars + populate_from_save) and `MetaData.gd` itself for the existing populate.

**Existing pattern** (`MetaData.gd:1-15`):
```gdscript
extends Node

## Meta-progression data container. Pure data — no save/load methods (SaveManager owns I/O per D-04).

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

**Copy pattern for new field:**
```gdscript
var data_fragments: int = 0    # Phase 6 D-C-03

# Inside populate_from_save():
data_fragments = data.get("data_fragments", 0)    # forward-compat default 0
```

**Constants pattern** — model after `CardRegistry.BASE_CARD_IDS` (`CardRegistry.gd:12-15`):
```gdscript
const BASE_CARD_IDS: Array[String] = [
    "strike", "defend", "fireball", "iron_wave",
    "quick_slash", "heavy_blow", "body_slam", "shrug_it_off"
]
```
Translate to Phase 6 catalogs:
```gdscript
const UNLOCK_CARD_COSTS: Dictionary = {
    "unlockable_card_01": 30, ..., "unlockable_card_08": 30
}
const UNLOCK_RELIC_COSTS: Dictionary = {
    "unlockable_relic_01": 60, ..., "unlockable_relic_05": 60
}
const BUFF_CATALOG: Dictionary = {
    "buff_max_hp_1":          {"description": "+2 Max HP",           "cost": 100},
    "buff_starting_credits":  {"description": "+5 starting credits", "cost": 100},
    "buff_starting_card_draw":{"description": "+1 starting draw",    "cost": 100},
    "buff_max_hp_2":          {"description": "+2 Max HP (tier 2)",  "cost": 100},
    "buff_starting_relic":    {"description": "+1 random starting relic", "cost": 100}
}
```

**Mutation API pattern** — model after ShopScene buy guards (`shop_scene.gd:132-150`), then synchronous save (D-C-04):
```gdscript
func award_data_fragments(n: int) -> void:
    data_fragments += n
    SaveManager.save_meta(self)

func can_afford(cost: int) -> bool:
    return data_fragments >= cost

func spend(cost: int) -> bool:
    if not can_afford(cost):
        return false
    data_fragments -= cost
    SaveManager.save_meta(self)
    return true

func unlock_card(id: String) -> bool:
    if unlocked_cards.has(id) or not UNLOCK_CARD_COSTS.has(id):
        return false
    if not spend(UNLOCK_CARD_COSTS[id]):
        return false
    unlocked_cards.append(id)
    SaveManager.save_meta(self)
    return true
```
Mirrors guard → deduct → mutate → persist order from ShopScene `_on_buy_card_pressed` (lines 132–150).

---

### `scripts/autoloads/RunData.gd` (apply permanent buffs in reset_for_new_run; tolerate new save keys)

**Analog:** self — `reset_for_new_run()` (lines 24–36).

**Existing pattern** (`RunData.gd:24-36`):
```gdscript
func reset_for_new_run(starting_hp: int = 80) -> void:
    hp = starting_hp
    max_hp = starting_hp
    credits = 0
    floor = 1
    deck = ["strike", "strike", "strike", "defend", "defend", "defend"]
    relics = []
    dungeon_seed = randi()
    status_effects = {}
    cleared_rooms = []
    dungeon_result = {}
    return_room_id = -1
    RunStats.reset_run_counters()
```

**Copy pattern for Phase 6** (D-B-03) — derive `max_hp` and `credits` from MetaData.permanent_buffs **before** assigning hp:
```gdscript
func reset_for_new_run(starting_hp: int = 80) -> void:
    var hp_bonus: int = 0
    if MetaData.permanent_buffs.get("buff_max_hp_1", false):
        hp_bonus += 2
    if MetaData.permanent_buffs.get("buff_max_hp_2", false):
        hp_bonus += 2
    max_hp = starting_hp + hp_bonus
    hp = max_hp
    credits = 5 if MetaData.permanent_buffs.get("buff_starting_credits", false) else 0
    # ... rest unchanged
```

**Populate pattern** — already forward-compat (`RunData.gd:43-54`):
```gdscript
func populate_from_save(data: Dictionary) -> void:
    hp = data.get("hp", max_hp)
    max_hp = data.get("max_hp", 80)
    credits = data.get("credits", 0)
    ...
```
Phase 6 adds NO new RunData fields per D-R-04 — `last_phase` / `last_scene_path` are routing, not gameplay; they belong in `SaveManager.load_run_with_routing()` return only. Existing `.get(key, default)` already silently ignores them.

---

### `scripts/autoloads/GameState.gd` (inject save_run + pending_run_outcome)

**Analog:** self. Existing `pending_loot_card_id` (lines 26–29) is the textbook consume-once template for `pending_run_outcome`.

**Existing consume-once pattern** (`GameState.gd:26-29`):
```gdscript
## Pending floor loot card ID for DungeonScene → RewardScene handoff (D-CR-03, Phase 4).
## Set by CombatScene._on_restart_timer_timeout() when the cleared room had floor_loot=true.
## Cleared by RewardScene._ready() immediately after reading (consume-once pattern).
var pending_loot_card_id: String = ""
```

**Copy pattern for Phase 6:**
```gdscript
## Pending run-end snapshot for CombatScene → RunSummaryScene handoff (D-S-01, Phase 6).
## Set by CombatScene._finalize_run() BEFORE RunData.reset_for_new_run() wipes gameplay state.
## Cleared by RunSummaryScene._ready() immediately after reading (consume-once pattern).
## Keys: {victory: bool, floor: int, kills: int, df_earned: int, deck: Array[String]}
var pending_run_outcome: Dictionary = {}
```

**Existing transition_to pattern** (`GameState.gd:33-37`):
```gdscript
func transition_to(phase: Phase, scene_path: String = "") -> void:
    current_phase = phase
    if scene_path != "":
        get_tree().change_scene_to_file(scene_path)
```

**Copy pattern for Phase 6** (D-R-01) — insert save BEFORE `change_scene_to_file`, gated to in-run phases:
```gdscript
const _IN_RUN_PHASES: Array = [Phase.DUNGEON, Phase.COMBAT, Phase.SHOP, Phase.REWARD, Phase.REST]

func transition_to(phase: Phase, scene_path: String = "") -> void:
    current_phase = phase
    if phase in _IN_RUN_PHASES:
        SaveManager.save_run(RunData)   # D-R-01: synchronous, before scene change
    if scene_path != "":
        get_tree().change_scene_to_file(scene_path)
```

---

### `scripts/autoloads/RunStats.gd` (add kills_this_run)

**Analog:** self — same shape as `_on_card_played` listener pattern.

**Existing event-listener pattern** (`RunStats.gd:17-36`):
```gdscript
func _ready() -> void:
    Events.card_played.connect(_on_card_played)
    Events.player_died.connect(_on_run_ended)
    Events.run_ended.connect(_on_run_ended_with_result)

func _on_card_played(card_data: CardData) -> void:
    if card_data == null:
        return
    var id: String = card_data.id
    _per_run[id] = _per_run.get(id, 0) + 1

func reset_run_counters() -> void:
    _per_run.clear()
```

**Copy pattern for Phase 6** (D-S-05):
```gdscript
var kills_this_run: int = 0       # new public field; tests read directly

func _ready() -> void:
    Events.card_played.connect(_on_card_played)
    Events.combat_ended.connect(_on_combat_ended)     # NEW
    Events.player_died.connect(_on_run_ended)
    Events.run_ended.connect(_on_run_ended_with_result)

func _on_combat_ended(victory: bool) -> void:
    if victory:
        kills_this_run += 1

func reset_run_counters() -> void:
    _per_run.clear()
    kills_this_run = 0      # NEW
```

---

### `scripts/autoloads/CardRegistry.gd` (8 placeholder unlockable IDs + get_unlocked_pool)

**Analog:** self — `_load_base_cards()` (lines 23–26) for registration; `BASE_CARD_IDS` (lines 12–15) for the ID list constant.

**Existing pattern** (`CardRegistry.gd:12-26`):
```gdscript
const BASE_CARD_IDS: Array[String] = [
    "strike", "defend", "fireball", "iron_wave",
    "quick_slash", "heavy_blow", "body_slam", "shrug_it_off"
]

func _load_base_cards() -> void:
    for base_id in BASE_CARD_IDS:
        var base: CardData = load("res://data/cards/%s.tres" % base_id)
        register_card(base)
```

**Copy pattern for Phase 6:**
```gdscript
const UNLOCKABLE_CARD_IDS: Array[String] = [
    "unlockable_card_01", "unlockable_card_02", "unlockable_card_03", "unlockable_card_04",
    "unlockable_card_05", "unlockable_card_06", "unlockable_card_07", "unlockable_card_08"
]

func _load_unlockable_cards() -> void:
    for uid in UNLOCKABLE_CARD_IDS:
        var c: CardData = load("res://data/cards/%s.tres" % uid)
        register_card(c)

func get_unlocked_pool() -> Array:
    var pool: Array = []
    for base_id in BASE_CARD_IDS:
        if _cards.has(base_id):
            pool.append(_cards[base_id])
    for uid in UNLOCKABLE_CARD_IDS:
        if MetaData.unlocked_cards.has(uid) and _cards.has(uid):
            pool.append(_cards[uid])
    return pool
```

**Downstream call-site update** — RewardScene currently scans `CardRegistry.get_all_ids()` (`reward_scene.gd:24`); shop does the same (`shop_scene.gd:39`). Phase 6 must rewire to `get_unlocked_pool()` per D-U-04.

---

### `scripts/autoloads/RelicRegistry.gd` (5 placeholder unlockable IDs + get_unlocked_pool)

**Analog:** self — `_ready()` block (lines 24–36) for explicit preload list.

**Existing pattern** (`RelicRegistry.gd:24-36`):
```gdscript
func _ready() -> void:
    _register(load("res://data/relics/iron_plating.tres"))
    _register(load("res://data/relics/energy_crystal.tres"))
    ...
    _register(load("res://data/relics/whetstone.tres"))
    _connect_signal_driven_relics()
```

**Copy pattern for Phase 6:**
```gdscript
const UNLOCKABLE_RELIC_IDS: Array[String] = [
    "unlockable_relic_01", "unlockable_relic_02", "unlockable_relic_03",
    "unlockable_relic_04", "unlockable_relic_05"
]

func _ready() -> void:
    # ... existing 10 preloads
    for uid in UNLOCKABLE_RELIC_IDS:
        _register(load("res://data/relics/%s.tres" % uid))
    _connect_signal_driven_relics()

func get_unlocked_pool() -> Array:
    var pool: Array = []
    for id in _relics.keys():
        var is_base: bool = not (id as String).begins_with("unlockable_")
        if is_base or MetaData.unlocked_relics.has(id):
            pool.append(_relics[id])
    return pool
```

---

### `scenes/combat/combat_scene.gd` (fix victory + loss routing through `_finalize_run`)

**Analog:** self — current bug-ridden block at lines 607–641. The pattern for popups/transitions exists in the same function.

**Existing pattern (the bug)** (`combat_scene.gd:607-641`):
```gdscript
func _on_restart_timer_timeout() -> void:
    if not is_instance_valid(self):
        return
    var victory: bool = (enemy_entity != null and enemy_entity.hp <= 0)
    if victory:
        var room_id: int = GameState.pending_room_id
        if room_id != -1 and not RunData.cleared_rooms.has(room_id):
            RunData.cleared_rooms.append(room_id)
        var award_amount: int = rng.randi_range(15, 40)
        RunData.credits += award_amount
        _show_credit_award_popup(award_amount)
        if RunData.floor == 3 and GameState.pending_room_type == "boss":
            GameState.pending_room_id = -1
            GameState.pending_room_type = ""
            GameState.transition_to(GameState.Phase.VICTORY, "res://scenes/dungeon/dungeon_scene.tscn")  # BUG: wrong scene
            return
        # ...non-boss victory routes to RewardScene — keep as-is
    # ...loss currently falls through to DUNGEON transition — BUG (D-P-01)
    GameState.transition_to(GameState.Phase.DUNGEON, "res://scenes/dungeon/dungeon_scene.tscn")
```

**Copy pattern for Phase 6** — extract a new private `_finalize_run(victory: bool)` and call it on:
- victory path when `RunData.floor == 3 and pending_room_type == "boss"` (replace line 627 transition)
- loss path (replace the fall-through transition at line 641)

```gdscript
func _finalize_run(victory: bool) -> void:
    # 1. compute df (D-C-02): 5×floor + 20×boss + 50×victory_bonus
    var df_earned: int = 5 * RunData.floor
    if GameState.pending_room_type == "boss":
        df_earned += 20
    if victory:
        df_earned += 50
    MetaData.award_data_fragments(df_earned)        # persists meta.sav synchronously

    # 2. snapshot for RunSummaryScene BEFORE reset (R-01 order-of-ops)
    GameState.pending_run_outcome = {
        "victory": victory,
        "floor": RunData.floor,
        "kills": RunStats.kills_this_run,
        "df_earned": df_earned,
        "deck": RunData.deck.duplicate()
    }

    # 3. delete run save
    SaveManager.delete_run()

    # 4. reset in-run state
    RunData.reset_for_new_run()

    # 5. consume pending_room_* then transition
    GameState.pending_room_id = -1
    GameState.pending_room_type = ""
    var target_phase = GameState.Phase.VICTORY if victory else GameState.Phase.DEATH
    GameState.transition_to(target_phase, "res://scenes/run_summary/run_summary_scene.tscn")
```

Then in `_on_restart_timer_timeout`:
- replace line 627 (boss floor-3) → `_finalize_run(true); return`
- replace line 641 (loss fall-through) → `_finalize_run(false); return`

---

### `scenes/main/main_scene.gd` (_on_continue_pressed + has_active_run helper)

**Analog:** self — existing `_on_new_game_pressed` (lines 10–12) shape.

**Existing pattern** (`main_scene.gd:1-12`):
```gdscript
extends Node

@onready var _new_game_btn: Button = $UI/VBox/NewGameButton

func _ready() -> void:
    if not _new_game_btn.pressed.is_connected(_on_new_game_pressed):
        _new_game_btn.pressed.connect(_on_new_game_pressed)

func _on_new_game_pressed() -> void:
    RunData.reset_for_new_run()
    GameState.transition_to(GameState.Phase.DUNGEON, "res://scenes/dungeon/dungeon_scene.tscn")
```

**Copy pattern for Phase 6** (D-R-03):
```gdscript
func has_active_run() -> bool:
    return SaveManager.has_active_run()      # Phase 7 UI consumes this to enable Continue button

func _on_continue_pressed() -> void:
    var data: Dictionary = SaveManager.load_run_with_routing()
    if data.is_empty():
        return
    RunData.populate_from_save(data)         # ignores unknown keys via .get(k, default)
    var phase_int: int = data.get("last_phase", int(GameState.Phase.DUNGEON))
    var scene_path: String = data.get("last_scene_path", "res://scenes/dungeon/dungeon_scene.tscn")
    # D-R-05 fallback: COMBAT cannot resume (pending_enemy is in-memory only)
    if phase_int == int(GameState.Phase.COMBAT):
        phase_int = int(GameState.Phase.DUNGEON)
        scene_path = "res://scenes/dungeon/dungeon_scene.tscn"
    GameState.transition_to(phase_int as GameState.Phase, scene_path)
```

---

### `scenes/run_summary/run_summary_scene.tscn` + `scripts/scenes/run_summary_scene.gd` (CREATE)

**Analog (tscn):** `scenes/shop/shop_scene.tscn` + `scenes/reward/reward_scene.tscn` — programmer-art Control-root + Background ColorRect + TitleLabel + content VBox + bottom button.

**Analog (gd):** `scenes/reward/reward_scene.gd` — consume-once pattern in `_ready()` plus a single leave-button → transition_to(MAIN_MENU).

**TSCN structure to copy from** (`shop_scene.tscn:5-17`):
```
[node name="ShopScene" type="Control"]
script = ExtResource("1_shopscene")
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0

[node name="Background" type="ColorRect" parent="."]
color = Color(0.102, 0.102, 0.18, 1)

[node name="TitleLabel" type="Label" parent="."]
text = "The Shop"
horizontal_alignment = 1
theme_override_font_sizes/font_size = 24
```
**Copy for Phase 6:** rename root to `RunSummaryScene`, point script to `res://scripts/scenes/run_summary_scene.gd`, set TitleLabel text dynamically in script from `pending_run_outcome.victory`, add a `StatsGrid` (GridContainer columns=2) for the 2×N layout (CONTEXT §specifics), a `DeckListVBox` (autowrap labels), and a `ReturnButton` mirroring `LeaveButton` (`shop_scene.tscn:124-135`).

**GD consume-once pattern** (`reward_scene.gd:15-19`):
```gdscript
func _ready() -> void:
    var loot_id: String = GameState.pending_loot_card_id
    GameState.pending_loot_card_id = ""   # consume immediately
    ...
```

**Copy for Phase 6:**
```gdscript
extends Control

@onready var title_label: Label = $TitleLabel
@onready var stats_grid: GridContainer = $StatsGrid
@onready var deck_list_vbox: VBoxContainer = $DeckPanel/DeckListVBox
@onready var return_button: Button = $ReturnButton

func _ready() -> void:
    var outcome: Dictionary = GameState.pending_run_outcome
    GameState.pending_run_outcome = {}     # consume-once (mirrors pending_loot_card_id)

    var victory: bool = outcome.get("victory", false)
    var floor_n: int = outcome.get("floor", 1)
    title_label.text = ("Run complete — Victory!" if victory
                       else "You died — Run ended on floor %d" % floor_n)
    title_label.add_theme_color_override("font_color",
        Color(0.298, 0.686, 0.314, 1) if victory else Color(0.898, 0.224, 0.208, 1))

    _populate_stats(outcome)
    _populate_deck(outcome.get("deck", []))
    return_button.pressed.connect(_on_return_pressed)

func _populate_stats(outcome: Dictionary) -> void:
    _add_row("Floor reached:", str(outcome.get("floor", 1)))
    _add_row("Enemies killed:", str(outcome.get("kills", 0)))
    _add_row("Cards in deck:", str((outcome.get("deck", []) as Array).size()))
    _add_row("Data Fragments earned:", "+%d df" % outcome.get("df_earned", 0))
    _add_row("Balance:", "%d df" % MetaData.data_fragments)

func _add_row(label: String, value: String) -> void:
    var l := Label.new(); l.text = label; stats_grid.add_child(l)
    var v := Label.new(); v.text = value; v.add_theme_color_override("font_color", Color(1.0, 0.843, 0.0, 1)); stats_grid.add_child(v)

func _populate_deck(deck_ids: Array) -> void:
    for child in deck_list_vbox.get_children(): child.queue_free()
    for cid in deck_ids:
        var card: CardData = CardRegistry.get_card(cid)
        if card == null: continue
        var row := Label.new()
        row.text = "%s  ·  %d cr  ·  %s" % [card.card_name, card.cost, card.description]
        row.add_theme_font_size_override("font_size", 14)
        deck_list_vbox.add_child(row)

func _on_return_pressed() -> void:
    GameState.transition_to(GameState.Phase.MAIN_MENU, "res://scenes/main/main_scene.tscn")
```
Deck-row formatting (`row.text = "%s  ·  %d cr  ·  %s"`) is copied verbatim from `combat_scene.gd:845` and `shop_scene.gd:199` — keeps visual consistency with existing deck viewer and removal modal.

---

### `data/cards/unlockable_card_01..08.tres` (CREATE — placeholder)

**Analog:** `data/cards/strike.tres` (the minimum-fields card .tres).

**Reference** (`data/cards/strike.tres:1-17`):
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

**Copy pattern for each unlockable card** (placeholder per CONTEXT §specifics):
```
[gd_resource type="Resource" load_steps=4 format=3 uid="uid://unlockcard01ph6"]
[ext_resource type="Script" path="res://scripts/resources/card_data.gd" id="1_carddata"]
[ext_resource type="Script" path="res://scripts/resources/effects/damage_effect.gd" id="2_damage"]

[sub_resource type="Resource" id="DamageEffect_1"]
script = ExtResource("2_damage")
amount = 1

[resource]
script = ExtResource("1_carddata")
id = "unlockable_card_01"
card_name = "???"
cost = 1
description = "Locked — Phase 8 will populate."
effects = Array[Resource]([SubResource("DamageEffect_1")])
```
Repeat 8 times with `id = "unlockable_card_0N"` and unique uid. Phase 8 will re-author.

---

### `data/relics/unlockable_relic_01..05.tres` (CREATE — placeholder)

**Analog:** `data/relics/iron_plating.tres` (minimal RelicData .tres) and `data/relics/lucky_coin.tres`.

**Reference** (`data/relics/iron_plating.tres:1-13`):
```
[gd_resource type="Resource" script_class="RelicData" format=3 uid="uid://relic04ironplating"]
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

**Copy pattern (per CONTEXT specifics: trigger="combat_ended", effect_value=0):**
```
[gd_resource type="Resource" script_class="RelicData" format=3 uid="uid://unlockrelic01ph6"]
[ext_resource type="Script" path="res://scripts/resources/relic_data.gd" id="1_relic"]

[resource]
script = ExtResource("1_relic")
id = "unlockable_relic_01"
relic_name = "???"
description = "Locked — Phase 8 will populate."
trigger_signal = "combat_ended"
effect_type = ""
effect_value = 0
placeholder_color = Color(0.4, 0.4, 0.4, 1)
```
Repeat 5 times with `id = "unlockable_relic_0N"` and unique uid.

---

### Tests — pattern map

All tests under `test/unit/` (existing convention — note path is `test/unit/`, NOT `tests/`; CONTEXT lists `tests/` but real project uses `test/unit/`).

#### `test/unit/test_meta_data.gd` (CREATE)

**Analog:** `test/unit/test_save_manager.gd:95-110` (meta round-trip).

**Pattern to copy:**
```gdscript
func after_each() -> void:
    var meta_path := "user://meta.sav"
    if FileAccess.file_exists(meta_path):
        DirAccess.remove_absolute(ProjectSettings.globalize_path(meta_path))

func test_award_data_fragments_persists_to_disk() -> void:
    MetaData.data_fragments = 0
    MetaData.award_data_fragments(25)
    var loaded := SaveManager.load_meta()
    assert_eq(loaded.get("data_fragments"), 25)

func test_unlock_card_fails_when_insufficient_funds() -> void:
    MetaData.data_fragments = 10
    MetaData.unlocked_cards = []
    var ok: bool = MetaData.unlock_card("unlockable_card_01")
    assert_false(ok)
    assert_eq(MetaData.data_fragments, 10)
    assert_false(MetaData.unlocked_cards.has("unlockable_card_01"))

func test_purchase_buff_deducts_and_sets_flag() -> void:
    MetaData.data_fragments = 200
    MetaData.permanent_buffs = {}
    var ok: bool = MetaData.purchase_buff("buff_max_hp_1")
    assert_true(ok)
    assert_eq(MetaData.data_fragments, 100)
    assert_true(MetaData.permanent_buffs.get("buff_max_hp_1", false))
```

#### `test/unit/test_save_manager.gd` (EXTEND)

**Analog:** existing tests in same file (lines 23–46 round-trip).

**Pattern to copy:** add tests proving `last_phase` / `last_scene_path` round-trip and that missing keys default safely. Reuse `after_each()` cleanup at lines 9–17.

#### `test/unit/test_run_data_buffs.gd` (CREATE)

**Analog:** RunStats reset test (`test_run_stats.gd:69-77`).

**Pattern to copy:**
```gdscript
func test_reset_applies_max_hp_buffs() -> void:
    MetaData.permanent_buffs = {"buff_max_hp_1": true, "buff_max_hp_2": true}
    RunData.reset_for_new_run()
    assert_eq(RunData.max_hp, 84)
    assert_eq(RunData.hp, 84)

func test_reset_applies_starting_credits_buff() -> void:
    MetaData.permanent_buffs = {"buff_starting_credits": true}
    RunData.reset_for_new_run()
    assert_eq(RunData.credits, 5)
```

#### `test/unit/test_run_stats_kills.gd` (CREATE)

**Analog:** `test/unit/test_run_stats.gd:42-77` (`test_card_played_increments_per_card`, `test_reset_clears_counters`).

**Pattern to copy:**
```gdscript
func test_combat_ended_victory_increments_kills() -> void:
    RunStats.reset_run_counters()
    Events.combat_ended.emit(true)
    Events.combat_ended.emit(true)
    assert_eq(RunStats.kills_this_run, 2)

func test_combat_ended_defeat_does_not_increment() -> void:
    RunStats.reset_run_counters()
    Events.combat_ended.emit(false)
    assert_eq(RunStats.kills_this_run, 0)

func test_reset_for_new_run_clears_kills() -> void:
    Events.combat_ended.emit(true)
    RunData.reset_for_new_run()
    assert_eq(RunStats.kills_this_run, 0)
```

#### `test/unit/test_permadeath_flow.gd` (CREATE — integration)

**Analog:** `test_run_stats.gd:184-196` (player_died side-effect test) + `test_save_manager.gd:125-135` (delete_run lifecycle).

**Pattern to copy:**
```gdscript
func test_player_death_deletes_run_save_and_awards_fragments() -> void:
    RunData.reset_for_new_run()
    RunData.floor = 2
    SaveManager.save_run(RunData)
    assert_true(SaveManager.has_active_run())
    var df_before: int = MetaData.data_fragments

    # Simulate the _finalize_run(false) sequence
    var df_earned: int = 5 * RunData.floor          # 10 df for floor 2 cleared
    MetaData.award_data_fragments(df_earned)
    GameState.pending_run_outcome = {"victory": false, "floor": 2, "kills": 0, "df_earned": df_earned, "deck": RunData.deck.duplicate()}
    SaveManager.delete_run()
    RunData.reset_for_new_run()

    assert_false(SaveManager.has_active_run())
    assert_eq(MetaData.data_fragments, df_before + df_earned)
    assert_eq(GameState.pending_run_outcome.get("floor"), 2)
```

#### `test/unit/test_unlocked_pool.gd` (CREATE)

**Analog:** `test_relic_registry.gd:41-43` (registry size + get_all_ids), `test_relic_registry.gd:19-30` (id uniqueness).

**Pattern to copy:**
```gdscript
func test_card_pool_includes_only_base_when_no_unlocks() -> void:
    MetaData.unlocked_cards = []
    var pool: Array = CardRegistry.get_unlocked_pool()
    var ids: Array = []
    for c in pool: ids.append((c as CardData).id)
    assert_eq(pool.size(), 8)
    for base_id in CardRegistry.BASE_CARD_IDS:
        assert_true(ids.has(base_id))
    for uid in CardRegistry.UNLOCKABLE_CARD_IDS:
        assert_false(ids.has(uid))

func test_card_pool_includes_unlocked_after_unlock() -> void:
    MetaData.unlocked_cards = ["unlockable_card_01"]
    var pool: Array = CardRegistry.get_unlocked_pool()
    var ids: Array = []
    for c in pool: ids.append((c as CardData).id)
    assert_eq(pool.size(), 9)
    assert_true(ids.has("unlockable_card_01"))
```

---

## Shared Patterns

### Consume-once GameState handoff
**Source:** `scripts/autoloads/GameState.gd:26-29` (`pending_loot_card_id`) and consumer in `scenes/reward/reward_scene.gd:17-19`.
**Apply to:** new `GameState.pending_run_outcome` (set by `combat_scene._finalize_run`, consumed by `run_summary_scene._ready`).
```gdscript
# Producer
GameState.pending_run_outcome = { ... }
# Consumer (one line, immediately on read)
var outcome: Dictionary = GameState.pending_run_outcome
GameState.pending_run_outcome = {}
```

### Forward-compatible save load
**Source:** `scripts/autoloads/RunData.gd:43-54` and `scripts/autoloads/MetaData.gd:11-15`.
**Apply to:** new keys `data_fragments`, `last_phase`, `last_scene_path`, `kills_this_run` (not saved in RunData, but if extended in future).
```gdscript
data_fragments = data.get("data_fragments", 0)
last_phase = data.get("last_phase", int(GameState.Phase.DUNGEON))
last_scene_path = data.get("last_scene_path", "res://scenes/dungeon/dungeon_scene.tscn")
```

### Synchronous persist on mutation
**Source:** ShopScene buy guards (`scenes/shop/shop_scene.gd:132-150`) — guard → mutate → no-await persist.
**Apply to:** all MetaData mutation methods (`award_data_fragments`, `spend`, `unlock_card`, `unlock_relic`, `purchase_buff`). Each calls `SaveManager.save_meta(self)` synchronously after state change (D-C-04).
```gdscript
if not can_afford(cost): return false
data_fragments -= cost
SaveManager.save_meta(self)
return true
```

### Scene transition via GameState
**Source:** every scene `_on_*_pressed` handler. Examples: `reward_scene.gd:63`, `shop_scene.gd:243`, `main_scene.gd:12`, `combat_scene.gd:635`.
**Apply to:** RunSummaryScene `_on_return_pressed`. Always go through `GameState.transition_to(Phase, scene_path)`. Never call `get_tree().change_scene_to_file()` directly.

### Programmer-art Control scene skeleton
**Source:** `scenes/shop/shop_scene.tscn:5-43` — Control root + Background ColorRect (`Color(0.102, 0.102, 0.18, 1)`) + centered TitleLabel (`font_size=24`) + bottom Button anchored bottom-center.
**Apply to:** `scenes/run_summary/run_summary_scene.tscn`. Use the same color palette for visual consistency, swap content section for 2-column GridContainer + scrolling deck VBox.

### GUT test cleanup boilerplate
**Source:** `test/unit/test_save_manager.gd:9-17` (`after_each` deletes both save files).
**Apply to:** every new test file that touches `user://run.sav` or `user://meta.sav`. Copy this `after_each` verbatim to guarantee isolation.

---

## No Analog Found

None. Every Phase 6 file has at least a role-match analog in the existing codebase. The most novel file (`run_summary_scene.gd`) still mirrors `reward_scene.gd`'s consume-once + single-button-transition structure exactly.

---

## Metadata

**Analog search scope:**
- `scripts/autoloads/` (all 8 autoloads)
- `scenes/main/`, `scenes/combat/`, `scenes/shop/`, `scenes/reward/`
- `data/cards/strike.tres`, `data/cards/heavy_blow.tres`
- `data/relics/iron_plating.tres`, `data/relics/lucky_coin.tres`
- `test/unit/test_save_manager.gd`, `test_run_stats.gd`, `test_relic_registry.gd`

**Files scanned:** 17

**Pattern extraction date:** 2026-05-19

**Path correction note:** CONTEXT.md mentions `tests/` for GUT files; the actual project directory is `test/unit/` (confirmed via `find`). Planner should write Phase 6 tests to `test/unit/test_*.gd` to stay consistent with the 19 existing GUT test files.
