# Phase 7: UI Shell - Pattern Map

**Mapped:** 2026-05-20
**Files analyzed:** 4 (2 new, 2 modified)
**Analogs found:** 4 / 4

---

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|---|---|---|---|---|
| `scenes/main/main_scene.tscn` | scene/layout | request-response | `scenes/main/main_scene.tscn` (self — extend) | self (extend) |
| `scenes/main/main_scene.gd` | controller | request-response | `scenes/main/main_scene.gd` (self — extend) + `scripts/scenes/run_summary_scene.gd` | self (extend) |
| `scenes/progression/progression_scene.tscn` | scene/layout | request-response | `scenes/run_summary/run_summary_scene.tscn` | role-match |
| `scenes/progression/progression_scene.gd` | controller | CRUD (read catalog, purchase) | `scenes/shop/shop_scene.gd` | exact (same guard→deduct→persist purchase pattern) |

---

## Pattern Assignments

### `scenes/main/main_scene.tscn` (extend existing)

**Analog:** `scenes/main/main_scene.tscn` (lines 1–52)

**Existing VBox layout to extend** (lines 20–52):
```gdscript
[node name="VBox" type="VBoxContainer" parent="UI"]
layout_mode = 1
anchors_preset = 8
anchor_left = 0.5
anchor_top = 0.5
anchor_right = 0.5
anchor_bottom = 0.5
offset_left = -120.0
offset_top = -60.0
offset_right = 120.0
offset_bottom = 60.0
grow_horizontal = 2
grow_vertical = 2
alignment = 1

[node name="TitleLabel" type="Label" parent="UI/VBox"]
layout_mode = 2
text = "Dream Quest"
theme_override_font_sizes/font_size = 32
theme_override_colors/font_color = Color(0.918, 0.918, 0.918, 1)
horizontal_alignment = 1

[node name="Spacer" type="Control" parent="UI/VBox"]
layout_mode = 2
custom_minimum_size = Vector2(0, 24)

[node name="NewGameButton" type="Button" parent="UI/VBox"]
layout_mode = 2
custom_minimum_size = Vector2(240, 40)
text = "New Game"
theme_override_font_sizes/font_size = 18
```

**What Phase 7 adds inside this VBox — copy NewGameButton sizing for the two new buttons:**
- `ContinueButton` — same `custom_minimum_size = Vector2(240, 40)`, `theme_override_font_sizes/font_size = 18`, `text = "Continue"`
- `ProgressionButton` — same sizing, `text = "Progression"`
- `ConfirmationDialog` as direct child of `UI` (or root `MainScene` node), NOT inside VBox (dialogs must be at scene root level to avoid layout distortion)

**Connection block pattern** (line 52 — copy for new buttons):
```
[connection signal="pressed" from="UI/VBox/NewGameButton" to="." method="_on_new_game_pressed"]
[connection signal="pressed" from="UI/VBox/ContinueButton" to="." method="_on_continue_pressed"]
[connection signal="pressed" from="UI/VBox/ProgressionButton" to="." method="_on_progression_pressed"]
```
Note: `.tscn` connections are supplemented by defensive `_ready()` re-connections in `.gd` (see below).

---

### `scenes/main/main_scene.gd` (extend existing)

**Analog (primary):** `scenes/main/main_scene.gd` (all 46 lines — read above)
**Analog (secondary):** `scripts/scenes/run_summary_scene.gd` lines 37–38 (defensive signal guard pattern)

**Existing `@onready` pattern to extend** (line 3):
```gdscript
@onready var _new_game_btn: Button = $UI/VBox/NewGameButton
```
Add two more lines using identical path convention:
```gdscript
@onready var _continue_btn: Button = $UI/VBox/ContinueButton
@onready var _progression_btn: Button = $UI/VBox/ProgressionButton
@onready var _confirm_dialog: ConfirmationDialog = $UI/ConfirmationDialog
```

**Defensive signal wiring pattern** (lines 6–8 — copy for all new connections):
```gdscript
func _ready() -> void:
    ## WR-06: defensive code connection in case .tscn editor wiring is lost during refactor.
    if not _new_game_btn.pressed.is_connected(_on_new_game_pressed):
        _new_game_btn.pressed.connect(_on_new_game_pressed)
```
Apply the same guard to every new button and to `_confirm_dialog.confirmed`:
```gdscript
    if not _continue_btn.pressed.is_connected(_on_continue_pressed):
        _continue_btn.pressed.connect(_on_continue_pressed)
    if not _progression_btn.pressed.is_connected(_on_progression_pressed):
        _progression_btn.pressed.connect(_on_progression_pressed)
    if not _confirm_dialog.confirmed.is_connected(_on_new_run_confirmed):
        _confirm_dialog.confirmed.connect(_on_new_run_confirmed)
    _continue_btn.disabled = not has_active_run()
    _confirm_dialog.title = "Active Run Exists"
    _confirm_dialog.dialog_text = "Starting a new run will permanently lose your current progress. Continue?"
    _confirm_dialog.get_ok_button().text = "Start New Run"
```

**Existing `_on_new_game_pressed()` to wrap** (lines 10–12):
```gdscript
func _on_new_game_pressed() -> void:
    RunData.reset_for_new_run()
    GameState.transition_to(GameState.Phase.DUNGEON, "res://scenes/dungeon/dungeon_scene.tscn")
```
Phase 7 wraps this with a ConfirmationDialog guard:
```gdscript
func _on_new_game_pressed() -> void:
    if has_active_run():
        _confirm_dialog.popup_centered()
    else:
        _start_new_run()

func _on_new_run_confirmed() -> void:
    _start_new_run()

func _start_new_run() -> void:
    RunData.reset_for_new_run()
    GameState.transition_to(GameState.Phase.DUNGEON, "res://scenes/dungeon/dungeon_scene.tscn")
```

**New `_on_progression_pressed()` — copy transition pattern from `run_summary_scene.gd` line 76:**
```gdscript
## run_summary_scene.gd line 76 (source pattern):
func _on_return_pressed() -> void:
    GameState.transition_to(GameState.Phase.MAIN_MENU, "res://scenes/main/main_scene.tscn")

## Phase 7 equivalent (MAIN_MENU phase — verified safe, not in _IN_RUN_PHASES):
func _on_progression_pressed() -> void:
    GameState.transition_to(GameState.Phase.MAIN_MENU, "res://scenes/progression/progression_scene.tscn")
```

**Existing helpers — do not modify** (lines 14–45):
`has_active_run()`, `_resolve_continue_routing()`, `_on_continue_pressed()` — wire button to existing handler only.

---

### `scenes/progression/progression_scene.tscn` (new file)

**Analog:** `scenes/run_summary/run_summary_scene.tscn` (lines 1–75)

**Full-screen root pattern** (lines 6–16):
```
[node name="RunSummaryScene" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0

[node name="Background" type="ColorRect" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
color = Color(0.102, 0.102, 0.18, 1)
```
Copy this verbatim — change root node `name` to `"ProgressionScene"` and `script` to `res://scenes/progression/progression_scene.gd`.

**Header HBox — add after Background:**
```
[node name="HeaderHBox" type="HBoxContainer" parent="."]
layout_mode = 1
anchors_preset = 1
anchor_right = 1.0
offset_top = 8.0
offset_bottom = 48.0

[node name="BackButton" type="Button" parent="HeaderHBox"]
layout_mode = 2
custom_minimum_size = Vector2(80, 32)
text = "Back"

[node name="Spacer" type="Control" parent="HeaderHBox"]
layout_mode = 2
size_flags_horizontal = 3

[node name="DfBalanceLabel" type="Label" parent="HeaderHBox"]
layout_mode = 2
theme_override_font_sizes/font_size = 16
theme_override_colors/font_color = Color(1.0, 0.843, 0.0, 1)
```

**TabContainer — add below header (tab labels come from child node names automatically):**
```
[node name="TabContainer" type="TabContainer" parent="."]
layout_mode = 1
anchor_top = 0.1
anchor_right = 1.0
anchor_bottom = 1.0
```
Note: `TabContainer` child `ScrollContainer` nodes named `"Cards"`, `"Relics"`, `"Buffs"` — Godot derives tab titles from node `.name` automatically (no `set_tab_title()` needed).

---

### `scenes/progression/progression_scene.gd` (new file)

**Analog:** `scenes/shop/shop_scene.gd` (all 248 lines — primary), `scripts/scenes/run_summary_scene.gd` (secondary)

**Script co-location convention** — all other scenes co-locate `.gd` with `.tscn` (shop, main, combat, reward, rest). Use `scenes/progression/progression_scene.gd`, NOT `scripts/scenes/`.

**Header and `@onready` pattern** — copy from `shop_scene.gd` lines 1–23:
```gdscript
extends Control

@onready var _back_btn: Button = $HeaderHBox/BackButton
@onready var _df_label: Label = $HeaderHBox/DfBalanceLabel
@onready var _tab_container: TabContainer = $TabContainer
@onready var _cards_vbox: VBoxContainer = $TabContainer/Cards/CardsVBox
@onready var _relics_vbox: VBoxContainer = $TabContainer/Relics/RelicsVBox
@onready var _buffs_vbox: VBoxContainer = $TabContainer/Buffs/BuffsVBox

var _item_rows: Array = []   ## [{btn: Button, cost: int, vbox: VBoxContainer}]
```

**`_ready()` wiring pattern** — copy structure from `shop_scene.gd` lines 29–36:
```gdscript
func _ready() -> void:
    _build_cards_tab()
    _build_relics_tab()
    _build_buffs_tab()
    _update_df_label()
    if not _back_btn.pressed.is_connected(_on_back_pressed):
        _back_btn.pressed.connect(_on_back_pressed)
```

**Dynamic row-building pattern** — copy `_build_card_slots()` structure from `shop_scene.gd` lines 68–94, adapted for HBox row layout (one row per item, not VBox slot per card):
```gdscript
## Source analog: shop_scene.gd _build_card_slots() lines 68-94
## Adaptation: one HBox row per item (name · cost · Buy), no CardUI scene instantiation

func _add_item_row(vbox: VBoxContainer, id: String, display_name: String, cost: int) -> void:
    var row := HBoxContainer.new()
    row.add_theme_constant_override("separation", 12)

    var name_lbl := Label.new()
    name_lbl.text = display_name
    name_lbl.add_theme_font_size_override("font_size", 14)
    name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    row.add_child(name_lbl)

    var cost_lbl := Label.new()
    cost_lbl.text = "%d df" % cost
    ## Gold colour — copy from shop_scene.gd line 84:
    cost_lbl.add_theme_color_override("font_color", Color(1.0, 0.843, 0.0, 1))
    cost_lbl.add_theme_font_size_override("font_size", 14)
    row.add_child(cost_lbl)

    var buy_btn := Button.new()
    buy_btn.text = "Buy"
    buy_btn.custom_minimum_size = Vector2(64, 32)
    buy_btn.disabled = not MetaData.can_afford(cost)
    ## bind pattern — copy from shop_scene.gd lines 91/131:
    buy_btn.pressed.connect(_on_buy_pressed.bind(id, cost, row, vbox))
    row.add_child(buy_btn)

    vbox.add_child(row)
    _item_rows.append({"btn": buy_btn, "cost": cost, "vbox": vbox})
```

**Buy-handler guard→deduct→persist pattern** — copy from `shop_scene.gd` lines 136–154 (card) and 156–169 (relic):
```gdscript
## Source: shop_scene.gd lines 136-154
## Pattern: guard (sold/credits) → mutate (RunData) → _update_credits_label()
## Phase 7 adaptation: MetaData.unlock_card/unlock_relic/purchase_buff returns bool (includes guard)

func _on_buy_pressed(id: String, cost: int, row: HBoxContainer, vbox: VBoxContainer) -> void:
    ## MetaData mutator is the guard + deduct + persist in one call (Phase 6 D-C-04).
    ## Returns false if already owned, unknown id, or insufficient df.
    var success: bool = false
    if id.begins_with("unlockable_card_"):
        success = MetaData.unlock_card(id)
    elif id.begins_with("unlockable_relic_"):
        success = MetaData.unlock_relic(id)
    else:
        success = MetaData.purchase_buff(id)

    if not success:
        return

    ## Remove from _item_rows BEFORE queue_free so empty-state check uses array length (R-02/Pitfall 3).
    _item_rows = _item_rows.filter(func(e): return e["btn"] != row.get_node("Buy") )
    row.queue_free()
    _update_df_label()
    _refresh_affordability()
    ## Empty-state check: count remaining entries for this vbox in _item_rows (deferred-safe).
    var remaining := _item_rows.filter(func(e): return e["vbox"] == vbox)
    if remaining.is_empty():
        _add_empty_label(vbox)
```

**Affordability refresh** — mirrors `_update_credits_label()` from `shop_scene.gd` line 241 but iterates all rows (R-02 fix):
```gdscript
## Source pattern: shop_scene.gd line 241 (_update_credits_label — single label update)
## Adaptation: iterate ALL stored buy-button entries across all three tabs.
func _refresh_affordability() -> void:
    for entry in _item_rows:
        entry["btn"].disabled = not MetaData.can_afford(entry["cost"])

func _update_df_label() -> void:
    _df_label.text = "Data Fragments: %d df" % MetaData.data_fragments
```

**Back button transition** — copy from `run_summary_scene.gd` line 76:
```gdscript
## Source: scripts/scenes/run_summary_scene.gd line 76
func _on_return_pressed() -> void:
    GameState.transition_to(GameState.Phase.MAIN_MENU, "res://scenes/main/main_scene.tscn")

## Phase 7 equivalent:
func _on_back_pressed() -> void:
    GameState.transition_to(GameState.Phase.MAIN_MENU, "res://scenes/main/main_scene.tscn")
```

**Empty-tab label** — copy colour/alignment convention from `run_summary_scene.gd` lines 27–29 (title colour) and `shop_scene.gd` label patterns:
```gdscript
func _add_empty_label(vbox: VBoxContainer) -> void:
    var lbl := Label.new()
    lbl.text = "Всё разблокировано!"
    lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    lbl.add_theme_font_size_override("font_size", 14)
    ## Grey colour — copy from shop_scene.gd line 118:
    lbl.add_theme_color_override("font_color", Color(0.533, 0.533, 0.533, 1))
    vbox.add_child(lbl)
```

**Tab-filter patterns** (synthesised names per D-D-01):
```gdscript
const _CARD_IDS: Array[String] = [
    "unlockable_card_01", "unlockable_card_02", "unlockable_card_03", "unlockable_card_04",
    "unlockable_card_05", "unlockable_card_06", "unlockable_card_07", "unlockable_card_08"
]

func _build_cards_tab() -> void:
    for i in _CARD_IDS.size():
        var id: String = _CARD_IDS[i]
        if MetaData.unlocked_cards.has(id):
            continue
        _add_item_row(_cards_vbox, id, "Unlockable Card %d" % (i + 1), MetaData.UNLOCK_CARD_COSTS[id])
    if _cards_vbox.get_child_count() == 0:
        _add_empty_label(_cards_vbox)
```
Apply same filter-and-build pattern for `_build_relics_tab()` (iterate `UNLOCK_RELIC_COSTS` keys, synthesize "Unlockable Relic N") and `_build_buffs_tab()` (iterate `BUFF_CATALOG` keys, use `BUFF_CATALOG[id]["description"]` as display name, `BUFF_CATALOG[id]["cost"]` as cost, skip if `MetaData.permanent_buffs.has(id)`).

---

## Shared Patterns

### Scene Transition
**Source:** `scripts/scenes/run_summary_scene.gd` line 76 and `scenes/shop/shop_scene.gd` line 247
**Apply to:** Both `main_scene.gd` (Progression button) and `progression_scene.gd` (Back button)
```gdscript
## All scene transitions go through GameState.transition_to().
## MAIN_MENU is the correct phase for both the main menu and the progression screen —
## it is NOT in _IN_RUN_PHASES so save_run() is never triggered.
GameState.transition_to(GameState.Phase.MAIN_MENU, "res://scenes/main/main_scene.tscn")
```

### Defensive Signal Connection
**Source:** `scenes/main/main_scene.gd` lines 6–8; `scripts/scenes/run_summary_scene.gd` lines 37–38
**Apply to:** Every new signal connection in both modified and new `.gd` files
```gdscript
## WR-06 pattern: guard with is_connected() before every connect() call.
if not _btn.pressed.is_connected(_on_handler):
    _btn.pressed.connect(_on_handler)
```

### Gold-coloured Currency Label
**Source:** `scenes/shop/shop_scene.gd` lines 84, 124
**Apply to:** `progression_scene.gd` cost labels and df balance label
```gdscript
label.add_theme_color_override("font_color", Color(1.0, 0.843, 0.0, 1))
```

### Grey "Unavailable" Label
**Source:** `scenes/shop/shop_scene.gd` lines 118, 228
**Apply to:** `progression_scene.gd` empty-tab label and disabled-description text
```gdscript
label.add_theme_color_override("font_color", Color(0.533, 0.533, 0.533, 1))
```

### `Button.disabled` State (no manual modulate)
**Source:** `scenes/rest/rest_scene.gd` line 40; project-wide convention confirmed in RESEARCH.md
**Apply to:** `ContinueButton` in `main_scene.gd`; all Buy buttons in `progression_scene.gd`
```gdscript
## Correct pattern — Godot applies disabled theme state automatically.
button.disabled = true          ## greyed by engine theme
## Do NOT use: button.modulate = Color(0.5, 0.5, 0.5, 1)
```

### MetaData Self-Persisting API
**Source:** `scripts/autoloads/MetaData.gd` lines 54–111
**Apply to:** `progression_scene.gd` buy handler only
```gdscript
## MetaData mutators call SaveManager.save_meta(self) internally.
## The progression scene NEVER calls SaveManager directly — double-save is wasteful.
MetaData.unlock_card(id)     # → bool; deducts df + saves
MetaData.unlock_relic(id)    # → bool; deducts df + saves
MetaData.purchase_buff(id)   # → bool; deducts df + saves
```

---

## No Analog Found

All four files have strong analogs. No "no analog" entries.

---

## Key Risk Reminders for Planner

| Risk | Pattern to Enforce |
|---|---|
| R-01: Progression transition must not trigger save_run | Use `GameState.Phase.MAIN_MENU` for `_on_progression_pressed()` and `_on_back_pressed()`. Never add `Phase.PROGRESSION`. |
| R-02: Affordability refresh must cover ALL tabs | `_refresh_affordability()` iterates the flat `_item_rows` array — all three tabs in one pass. |
| R-03: Continue routing regression | Do NOT modify `_on_continue_pressed()` or `_resolve_continue_routing()`. Wire button to existing handler. |
| R-04: Placeholder "???" names | Never read `.tres` `card_name` for progression rows. Always synthesize "Unlockable Card N" from array index. |
| Pitfall 3: queue_free + get_child_count | Check empty state via `_item_rows.filter(...)` count, not `vbox.get_child_count()` (deferred removal). |

---

## Metadata

**Analog search scope:** `scenes/` (all subdirectories), `scripts/autoloads/`, `scripts/scenes/`
**Files scanned:** 10 (`main_scene.gd`, `main_scene.tscn`, `shop_scene.gd`, `run_summary_scene.gd`, `run_summary_scene.tscn`, `reward_scene.gd`, `rest_scene.gd`, `MetaData.gd`, `GameState.gd` path confirmed, `combat_scene.gd` skipped — not relevant)
**Pattern extraction date:** 2026-05-20
