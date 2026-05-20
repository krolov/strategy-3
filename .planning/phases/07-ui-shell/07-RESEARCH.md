# Phase 7: UI Shell - Research

**Researched:** 2026-05-20
**Domain:** Godot 4 built-in Control nodes — ConfirmationDialog, TabContainer, ScrollContainer, VBoxContainer, Button.disabled; wiring to existing Phase 6 autoload API
**Confidence:** HIGH

---

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

**Layout (D-L-01..04):**
- `TabContainer` with 3 tabs (Cards / Relics / Buffs); each tab = `ScrollContainer` → `VBox` with rows.
- Each tab shows ONLY unlockable items not yet purchased. Base pool (8 cards / 10 relics) is never rendered.
- Header HBox: `[Back]` left, `Data Fragments: N df` label right.
- Item row = single HBox: name · cost · [Buy]. Buffs show BUFF_CATALOG description; unlockable cards/relics show synthesized name only (no description).

**Display (D-D-01..03):**
- Locked unlockable card/relic shown as "Unlockable Card N" / "Unlockable Relic N" — never reads placeholder "???" from `.tres`.
- After purchase, row `queue_free`d; if VBox empty → centered Label "Всё разблокировано!".
- Purchased items disappear; no "✓ Unlocked" grey variant.

**Main menu UX (D-M-01..03):**
- New Run when active run.sav exists → `ConfirmationDialog.popup_centered()`; `confirmed` signal → reset + DUNGEON transition.
- Continue: `disabled = not has_active_run()`. Always visible, greyed when no run.
- Main menu: Title + New Run + Continue + Progression only. No df balance or run_count on main menu.

**Purchase flow (D-B-01..02):**
- Buy = instant, no confirm dialog. Mirrors ShopScene.
- `Buy.disabled = not MetaData.can_afford(cost)`. Recalculate ALL rows after each purchase.

### Claude's Discretion
- Exact pixel sizes / offsets / colours — programmer art matching ShopScene/RewardScene/RunSummaryScene.
- New scene file name and path (suggested: `scenes/progression/progression_scene.tscn` + `scripts/scenes/progression_scene.gd`).
- VBox rebuild strategy after purchase (queue_free row vs. full rebuild) — simplest correct approach.
- ConfirmationDialog text.
- Menu button order and Title text.
- Whether a new `GameState.Phase.PROGRESSION` enum value is added or `MAIN_MENU` phase is reused for the progression screen transition — see R-01.

### Deferred Ideas (OUT OF SCOPE)
- Real names / descriptions / art for 8 unlockable cards and 5 relics — Phase 8.
- Confirm dialog before purchase.
- "✓ Unlocked" grey view after purchase.
- df balance / run_count on main menu.
- Run statistics / pick-rate.
- Audio / animations / transitions.
- Three-column or single-scroll layout alternatives.
</user_constraints>

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| UI-01 | Main menu: "New Run", "Continue" (greyed when no active run), "Progression" | Phase 6 already provides `has_active_run()`, `_on_continue_pressed()`, `_on_new_game_pressed()`; Phase 7 adds two buttons to existing VBox + ConfirmationDialog + Progression routing. Confirmed patterns in verified codebase. |
| UI-05 | Meta-progression screen: what is unlocked, what is available for unlocking | MetaData API (`UNLOCK_CARD_COSTS`, `UNLOCK_RELIC_COSTS`, `BUFF_CATALOG`, `can_afford()`, `unlock_card()`, `unlock_relic()`, `purchase_buff()`) fully in place from Phase 6. New scene: ProgressionScene with TabContainer. |
</phase_requirements>

---

## Summary

Phase 7 is a pure UI/wiring phase. All gameplay logic (MetaData mutations, save triggers, run routing) was implemented in Phase 6. The two deliverables are: (1) extending `main_scene.tscn` with two buttons and a `ConfirmationDialog`, and (2) creating a new `progression_scene.tscn` that renders `MetaData` catalogs in a `TabContainer`.

The Godot 4 built-in nodes required — `ConfirmationDialog`, `TabContainer`, `ScrollContainer`, `VBoxContainer` — are all documented and behave exactly as the UI-SPEC describes. `ConfirmationDialog.popup_centered()` + `confirmed` signal is the standard pattern (verified in Godot 4.6 docs). Tab labels derive from the child node's `name` property automatically — no `set_tab_title()` call needed at runtime.

The key risk (R-01) is confirmed resolved: `GameState.Phase.MAIN_MENU` should be used for the Progression screen transition. `_IN_RUN_PHASES` contains `[DUNGEON, COMBAT, SHOP, REWARD, REST]` — MAIN_MENU is explicitly absent, so using it for the Progression screen transition will NOT trigger `save_run()`. No new Phase enum value is needed or beneficial.

**Primary recommendation:** Extend existing `main_scene.tscn` by adding `ContinueButton`, `ProgressionButton`, and `ConfirmationDialog` nodes, then create `scenes/progression/progression_scene.tscn` with a full-screen `TabContainer` built dynamically from MetaData catalogs at `_ready()`. Follow the `_item_rows` array pattern from the UI-SPEC to enable efficient affordability recalculation after each purchase.

---

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Main menu button rendering | Scene (main_scene.tscn) | — | Pure presentation; data (has_active_run) read from SaveManager via existing helper |
| Continue routing | Scene (main_scene.gd) | Autoload (SaveManager) | `_on_continue_pressed()` already implemented in Phase 6 |
| New Run confirmation | Scene (main_scene.gd) | Autoload (RunData, GameState) | ConfirmationDialog node in scene; `_on_new_run_confirmed()` calls `RunData.reset_for_new_run()` + `GameState.transition_to()` |
| Progression screen rendering | Scene (progression_scene.tscn) | Autoload (MetaData) | Pure UI; reads MetaData constants and state; no new autoloads |
| Purchase execution | Scene (progression_scene.gd) → MetaData | Autoload (MetaData, SaveManager) | Scene calls `MetaData.unlock_card/unlock_relic/purchase_buff`; MetaData handles deduction + `save_meta()` internally |
| Scene transitions | Autoload (GameState) | — | All transitions go through `GameState.transition_to()` per established contract |

---

## Standard Stack

### Core

| Node / API | Version | Purpose | Why Standard |
|------------|---------|---------|--------------|
| `ConfirmationDialog` | Godot 4.6 built-in | "Active run exists" confirm popup | Godot built-in modal dialog; avoids custom Panel overlay (D-M-01) |
| `TabContainer` | Godot 4.6 built-in | Cards / Relics / Buffs tabs in progression screen | Built-in multi-tab UI container (D-L-01) |
| `ScrollContainer` | Godot 4.6 built-in | Scrollable list per tab | Required when item count may exceed viewport height |
| `VBoxContainer` | Godot 4.6 built-in | Vertical item rows inside ScrollContainer | Standard Godot vertical layout container |
| `HBoxContainer` | Godot 4.6 built-in | Individual item rows (name · cost · Buy) | Standard Godot horizontal layout container |
| `Button.disabled` | Godot 4.6 built-in | Greyed-out Continue; affordability gating | `BaseButton.disabled: bool` — built-in, no manual colour change needed |
| `GameState.transition_to(MAIN_MENU, path)` | Phase 6 | Navigate to/from Progression screen | Existing contract; MAIN_MENU phase avoids save_run trigger (R-01 confirmed) |
| `MetaData.unlock_card/unlock_relic/purchase_buff` | Phase 6 | Purchase execution | Returns bool; handles deduction + SaveManager.save_meta() internally |

### No new dependencies needed

Phase 7 uses zero new packages or addons. Everything is Godot built-in Control nodes + the Phase 6 autoload API.

---

## Architecture Patterns

### System Architecture Diagram

```
[main_scene.gd _ready()]
    └─► ContinueButton.disabled = not has_active_run()
    └─► _confirm_dialog.confirmed.connect(_on_new_run_confirmed)

[User clicks New Run]
    ├─ has_active_run() == false ──► RunData.reset_for_new_run()
    │                                └─► GameState.transition_to(DUNGEON, dungeon_scene.tscn)
    └─ has_active_run() == true  ──► _confirm_dialog.popup_centered()
                                     [User confirms]
                                         └─► RunData.reset_for_new_run()
                                             └─► GameState.transition_to(DUNGEON, dungeon_scene.tscn)

[User clicks Continue]
    └─► _on_continue_pressed() ──► SaveManager.load_run_with_routing()
                                   └─► _resolve_continue_routing(data)
                                       └─► GameState.transition_to(phase, scene_path)

[User clicks Progression]
    └─► GameState.transition_to(MAIN_MENU, progression_scene.tscn)
        (MAIN_MENU not in _IN_RUN_PHASES → no save_run triggered)

[progression_scene.gd _ready()]
    ├─► _build_cards_tab()   ← iterates UNLOCK_CARD_COSTS, skips unlocked_cards
    ├─► _build_relics_tab()  ← iterates UNLOCK_RELIC_COSTS, skips unlocked_relics
    ├─► _build_buffs_tab()   ← iterates BUFF_CATALOG, skips permanent_buffs keys
    └─► _update_df_label()   ← DfBalanceLabel.text = "Data Fragments: %d df" % MetaData.data_fragments

[User clicks Buy]
    ├─► MetaData.unlock_card(id) / unlock_relic(id) / purchase_buff(id)  → bool
    ├─► if true: row.queue_free(); _update_df_label(); _refresh_affordability()
    └─► if vbox.get_child_count() == 0: vbox.add_child(EmptyLabel)
```

### Recommended Project Structure

New files for Phase 7:

```
scenes/
└── progression/
    ├── progression_scene.tscn   ← new (full-screen ProgressionScene)
    └── progression_scene.gd     ← new (or co-located in scripts/scenes/)
```

Script location convention: existing pattern in this project is scripts co-located in the `scenes/` subfolder (`scenes/shop/shop_scene.gd`, `scenes/main/main_scene.gd`). Use `scenes/progression/progression_scene.gd` to match.

### Pattern 1: ConfirmationDialog Node-in-Scene

**What:** Add `ConfirmationDialog` as child node in `.tscn`; connect `confirmed` signal in `_ready()`.
**When to use:** Whenever a modal confirmation is needed before a destructive action.

```gdscript
# Source: Godot 4.6 docs https://docs.godotengine.org/en/4.6/classes/class_confirmationdialog.html
# In main_scene.gd _ready():
@onready var _confirm_dialog: ConfirmationDialog = $UI/ConfirmationDialog

func _ready() -> void:
    # ... existing button wiring ...
    _confirm_dialog.dialog_text = "Starting a new run will permanently lose your current progress. Continue?"
    _confirm_dialog.get_ok_button().text = "Start New Run"
    _confirm_dialog.confirmed.connect(_on_new_run_confirmed)
    _continue_btn.disabled = not has_active_run()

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

**Key detail — OK button text:** `dialog_text` sets the body text; `get_ok_button().text` (not a property, a method return) sets the OK label. [VERIFIED: Godot 4.6 docs]

### Pattern 2: TabContainer — Tab Title via Node Name

**What:** Tab labels are derived automatically from the child node's `name` property. No `set_tab_title()` call needed in GDScript.
**When to use:** Always when building a TabContainer programmatically or in the editor.

```gdscript
# Source: Godot 4.6 docs (TabContainer behaviour confirmed)
# In progression_scene.tscn:
#   TabContainer child nodes are named "Cards", "Relics", "Buffs"
# Tab bar automatically shows those names.

# If building programmatically:
var scroll := ScrollContainer.new()
scroll.name = "Cards"   # ← this becomes the tab label
tab_container.add_child(scroll)
```

[VERIFIED: Godot 4.6 docs — "The node's name is used as the tab title"]

### Pattern 3: Dynamic Row Building + Affordability Refresh

**What:** Build item rows as HBoxContainers at `_ready()`, store `{"btn": buy_btn, "cost": cost}` in `_item_rows` array for batch affordability refresh after each purchase.
**When to use:** Any list where purchase changes the affordable set.

```gdscript
# Source: 07-UI-SPEC.md (verified against MetaData API from codebase)
var _item_rows: Array = []   ## [{btn: Button, cost: int}]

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
    cost_lbl.add_theme_font_size_override("font_size", 14)
    cost_lbl.add_theme_color_override("font_color", Color(1.0, 0.843, 0.0, 1))
    row.add_child(cost_lbl)

    var buy_btn := Button.new()
    buy_btn.text = "Buy"
    buy_btn.custom_minimum_size = Vector2(64, 32)
    buy_btn.disabled = not MetaData.can_afford(cost)
    buy_btn.pressed.connect(_on_buy_pressed.bind(id, cost, row, vbox))
    row.add_child(buy_btn)

    vbox.add_child(row)
    _item_rows.append({"btn": buy_btn, "cost": cost})

func _refresh_affordability() -> void:
    for entry in _item_rows:
        entry["btn"].disabled = not MetaData.can_afford(entry["cost"])
```

**R-02 enforcement:** `_refresh_affordability()` iterates ALL stored row entries — not just the tab currently visible — ensuring a purchase in one tab that lowers the balance correctly disables buttons in other tabs.

### Pattern 4: Synthesizing "Unlockable Card N" Names

**What:** Never read the `.tres` `card_name` field (it contains "???" in Phase 6 placeholders). Synthesize display names from the ordered keys of `UNLOCK_CARD_COSTS`.
**When to use:** Cards tab row building in ProgressionScene.

```gdscript
# Source: 07-CONTEXT.md D-D-01 + MetaData.gd verified from codebase
const _CARD_IDS: Array[String] = [
    "unlockable_card_01", "unlockable_card_02", "unlockable_card_03", "unlockable_card_04",
    "unlockable_card_05", "unlockable_card_06", "unlockable_card_07", "unlockable_card_08"
]

func _build_cards_tab() -> void:
    for i in _CARD_IDS.size():
        var id: String = _CARD_IDS[i]
        if MetaData.unlocked_cards.has(id):
            continue
        var display_name := "Unlockable Card %d" % (i + 1)
        var cost: int = MetaData.UNLOCK_CARD_COSTS[id]  # 30
        _add_item_row(_cards_vbox, id, display_name, cost)
    if _cards_vbox.get_child_count() == 0:
        _add_empty_label(_cards_vbox)
```

### Pattern 5: Empty-Tab Label

```gdscript
func _add_empty_label(vbox: VBoxContainer) -> void:
    var lbl := Label.new()
    lbl.text = "Всё разблокировано!"
    lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    lbl.add_theme_font_size_override("font_size", 14)
    lbl.add_theme_color_override("font_color", Color(0.918, 0.918, 0.918, 1))
    vbox.add_child(lbl)
```

### Anti-Patterns to Avoid

- **Reading card `.tres` `card_name` for progression rows:** Phase 6 placeholder `.tres` files have `card_name = "???"`. Always synthesize "Unlockable Card N" from index position. [VERIFIED: codebase inspection]
- **Adding a new `GameState.Phase.PROGRESSION` enum:** Unnecessary and risky. `MAIN_MENU` is correct for the progression screen. Adding PROGRESSION without adding it to `_IN_RUN_PHASES` achieves the same result but adds dead enum value. Sticking with MAIN_MENU is cleaner. [VERIFIED: GameState.gd codebase]
- **Recalculating only the clicked row's button:** After any purchase, `MetaData.data_fragments` drops. ALL remaining Buy buttons need re-evaluation (R-02). Use `_refresh_affordability()` on all rows.
- **Wiring Continue button signal in .tscn editor only:** Existing pattern uses defensive re-connection in `_ready()` (see main_scene.gd line 7). Add same defensive guard for new buttons.
- **Calling `queue_free()` on VBox children while iterating:** Clear with a loop checking `get_child_count()`, or rebuild after `queue_free()` completes by deferring. For Phase 7 the simpler approach is `row.queue_free()` on the specific purchased row, then check `_item_rows` filtered count for empty state.

---

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Modal confirmation | Custom Panel overlay with manual show/hide | `ConfirmationDialog` node | Built-in signals, focus management, keyboard Escape; D-M-01 |
| Button dimming on disabled | Manual `modulate` or `add_theme_color_override` | `Button.disabled = true` | Godot automatically applies disabled theme state visual; consistent with ShopScene pattern |
| Save on progression transition | Manual `SaveManager.save_meta()` call in scene | `MetaData.unlock_*/purchase_buff()` already persist internally | MetaData mutators call `SaveManager.save_meta(self)` — double-save would be harmless but wasteful |
| Tab label text | `set_tab_title()` call or manual TabBar manipulation | Child `node.name` property | Godot derives tab label from node name automatically |

**Key insight:** MetaData is a self-persisting API — calling `unlock_card()`, `unlock_relic()`, or `purchase_buff()` handles both state mutation and disk persistence. The progression scene never calls `SaveManager` directly.

---

## Runtime State Inventory

> Omitted — Phase 7 is a greenfield UI phase with no rename/refactor/migration. No runtime state categories apply.

---

## Common Pitfalls

### Pitfall 1: `_IN_RUN_PHASES` and the Progression Transition

**What goes wrong:** If a new `GameState.Phase.PROGRESSION` enum value is added but not explicitly excluded from `_IN_RUN_PHASES`, calling `GameState.transition_to(PROGRESSION, path)` would trigger `save_run()` on mid-run data at a non-run moment. If PROGRESSION is added but not listed in `_IN_RUN_PHASES`, it would be safe, but the enum addition is unnecessary.

**Why it happens:** `_IN_RUN_PHASES` uses an explicit allowlist, so any new Phase not in it is safe by default. The risk is developer confusion.

**How to avoid:** Use `GameState.Phase.MAIN_MENU` for both the main menu and progression screen transitions. The UI-SPEC Interaction Contract already codifies this (Note R-01). [VERIFIED: GameState.gd codebase]

**Warning signs:** `save_run` being called with `RunData` in a reset/empty state (hp=0, deck=[]).

### Pitfall 2: R-02 Partial Affordability Refresh

**What goes wrong:** After buying a 30 df card, only that row's Buy button is removed. Other card rows (also 30 df) still show enabled Buy buttons even if remaining balance is 0 df.

**Why it happens:** Natural temptation to operate only on the affected row. The balance change is global.

**How to avoid:** After every successful purchase: call `_refresh_affordability()` which iterates all `_item_rows` entries across all three tabs and sets `btn.disabled = not MetaData.can_afford(cost)`. [VERIFIED: MetaData.can_afford() codebase]

**Warning signs:** Player can click an enabled Buy button that returns `false` from MetaData API.

### Pitfall 3: VBox get_child_count() After queue_free()

**What goes wrong:** `row.queue_free()` defers the removal to end of frame. Checking `vbox.get_child_count() == 0` immediately after `queue_free()` returns the pre-removal count and the EmptyLabel is never added.

**Why it happens:** Godot `queue_free()` is deferred; the node is not immediately removed.

**How to avoid:** Two options: (a) Track remaining items via `_item_rows` array — after removing the entry from `_item_rows`, check `_item_rows.is_empty()` instead of `get_child_count()`; or (b) use `call_deferred("_check_empty", vbox)`. Option (a) is simpler and consistent with the existing `_item_rows` bookkeeping pattern.

**Warning signs:** Empty tab never shows "Всё разблокировано!" label.

### Pitfall 4: ConfirmationDialog OK Button Text

**What goes wrong:** Setting `dialog_text` changes the body but the OK button still reads "OK". `get_ok_button().text = "Start New Run"` is the correct setter.

**Why it happens:** There is also a `ok_button_text` property on AcceptDialog/ConfirmationDialog — both approaches work, but the property path differs by Godot version. In Godot 4.6 the property is `get_ok_button().text`.

**How to avoid:** Set in `_ready()` after the node is initialized. [VERIFIED: Godot 4.6 docs — `get_ok_button()` method confirmed]

### Pitfall 5: Continue Button Signal Wiring in .tscn vs _ready()

**What goes wrong:** Wiring ContinueButton signal only in `.tscn` editor connections. Existing code has a defensive re-connection guard in `_ready()` (see main_scene.gd comment `## WR-06`).

**Why it happens:** Project convention uses defensive connections because `.tscn` editor wiring can be lost during refactor/merge.

**How to avoid:** Follow existing pattern — connect ContinueButton and ProgressionButton signals defensively in `_ready()` using `if not signal.is_connected(handler)` guard, same as NewGameButton. [VERIFIED: main_scene.gd codebase]

---

## Code Examples

### Verified Existing API Calls

```gdscript
# Source: scripts/autoloads/MetaData.gd (codebase verified)

# Check affordability (used for Buy button disabled state):
MetaData.can_afford(30)   # → bool

# Purchase operations (all return bool; all call SaveManager.save_meta() internally):
MetaData.unlock_card("unlockable_card_01")    # → bool; deducts 30 df
MetaData.unlock_relic("unlockable_relic_01")  # → bool; deducts 60 df
MetaData.purchase_buff("buff_max_hp_1")        # → bool; deducts 100 df

# Cost constants (iterate for tab building):
MetaData.UNLOCK_CARD_COSTS   # Dictionary: "unlockable_card_01"..08 → 30
MetaData.UNLOCK_RELIC_COSTS  # Dictionary: "unlockable_relic_01"..05 → 60
MetaData.BUFF_CATALOG        # Dictionary: buff_id → {"description": String, "cost": int}

# Already-owned state (filter for rows to skip):
MetaData.unlocked_cards    # Array[String]
MetaData.unlocked_relics   # Array[String]
MetaData.permanent_buffs   # Dictionary{buff_id: true}

# Current balance (for header label):
MetaData.data_fragments    # int
```

```gdscript
# Source: scripts/autoloads/GameState.gd (codebase verified)

# Transition to progression screen — use MAIN_MENU to avoid save_run trigger:
GameState.transition_to(GameState.Phase.MAIN_MENU, "res://scenes/progression/progression_scene.tscn")

# Return from progression to main menu:
GameState.transition_to(GameState.Phase.MAIN_MENU, "res://scenes/main/main_scene.tscn")
```

```gdscript
# Source: scenes/main/main_scene.gd (codebase verified)

# Check for active run (used by Continue button disabled state + New Run confirmation):
has_active_run()   # → bool (calls SaveManager.has_active_run())

# Existing Continue handler — wire button to this, do not rewrite:
_on_continue_pressed()   # loads save, resolves routing, calls GameState.transition_to()
```

### ConfirmationDialog — Minimal Wiring

```gdscript
# Source: Godot 4.6 docs https://docs.godotengine.org/en/4.6/classes/class_confirmationdialog.html

@onready var _confirm_dialog: ConfirmationDialog = $UI/ConfirmationDialog

func _ready() -> void:
    _confirm_dialog.title = "Active Run Exists"
    _confirm_dialog.dialog_text = "Starting a new run will permanently lose your current progress. Continue?"
    _confirm_dialog.get_ok_button().text = "Start New Run"
    if not _confirm_dialog.confirmed.is_connected(_on_new_run_confirmed):
        _confirm_dialog.confirmed.connect(_on_new_run_confirmed)
```

### Button.disabled — Correct Pattern

```gdscript
# Source: Godot 4.6 docs BaseButton.disabled property
# [VERIFIED: docs.godotengine.org/en/4.6/classes/class_basebutton.html]

@onready var _continue_btn: Button = $UI/VBox/ContinueButton

func _ready() -> void:
    _continue_btn.disabled = not has_active_run()
    # Godot applies disabled theme state automatically — no modulate override needed.
```

---

## R-01 Resolution (Critical)

**Question (from CONTEXT.md):** Does the Progression screen need a new `GameState.Phase` enum, or can `transition_to` use `MAIN_MENU` with a different scene path?

**Answer: Use MAIN_MENU. No new enum needed.**

Evidence from codebase inspection [VERIFIED]:
```gdscript
# GameState.gd line 39-41:
const _IN_RUN_PHASES: Array = [
    Phase.DUNGEON, Phase.COMBAT, Phase.SHOP, Phase.REWARD, Phase.REST
]
```

`Phase.MAIN_MENU` is **not in `_IN_RUN_PHASES`**. `transition_to(MAIN_MENU, path)` does NOT call `SaveManager.save_run()`. The progression screen can be reached via `transition_to(Phase.MAIN_MENU, "res://scenes/progression/progression_scene.tscn")` with zero risk of triggering run persistence.

`SaveManager._scene_path_for_phase()` maps phases to scene paths for save purposes — MAIN_MENU falls through to the `_: return dungeon_scene.tscn` default, but this function is only called inside `save_run()`, which is only triggered for `_IN_RUN_PHASES`. No conflict.

---

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| `TileMap` | `TileMapLayer` | Godot 4.3 | Not relevant to Phase 7 UI |
| `popup()` for dialogs | `popup_centered()` | Godot 4.x | `popup_centered()` is the standard; avoids off-screen positioning |
| `ok_button_text` property (Godot 3) | `get_ok_button().text` (Godot 4) | Godot 4.0 | Property access pattern changed |

---

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| — | All claims are VERIFIED from codebase or Godot 4.6 official docs | — | — |

**This table is empty of ASSUMED entries.** All critical facts were verified:
- Phase 6 API surface: verified by reading MetaData.gd, GameState.gd, SaveManager.gd, main_scene.gd
- R-01 (MAIN_MENU safe for Progression): verified by reading `_IN_RUN_PHASES` in GameState.gd
- ConfirmationDialog API: verified via Context7 / Godot 4.6 docs
- TabContainer tab naming: verified via Context7 / Godot 4.6 docs
- Button.disabled: verified via Context7 / Godot 4.6 docs

---

## Open Questions

1. **`_item_rows` scope across tabs**
   - What we know: the affordability refresh after purchase must cover all tabs (R-02 from CONTEXT.md).
   - What's unclear: whether `_item_rows` should be a single flat array (all three tabs) or three separate arrays (one per tab). Both work for affordability. A flat array is simpler. Separate arrays would allow tab-targeted empty-state checks without queue_free timing issues.
   - Recommendation: Use a single `_item_rows: Array` flat across all tabs. Track VBox reference per entry to handle empty-state check: `{"btn": buy_btn, "cost": cost, "vbox": vbox, "row": row}`. After each purchase: iterate all, refresh disabled; check vbox children count via the removed entry's vbox reference using `get_child_count() - 1` accounting (since queue_free is deferred). Simplest: count remaining un-freed entries per vbox using the flat array filtered by vbox ref.

2. **`progression_scene.gd` script placement**
   - What we know: `shop_scene.gd` lives co-located with its `.tscn`. `run_summary_scene.gd` lives in `scripts/scenes/`. Both patterns exist in this codebase.
   - What's unclear: Which convention should Phase 7 follow?
   - Recommendation: Co-locate at `scenes/progression/progression_scene.gd` to match the majority pattern (shop, main, combat, reward all co-locate script with scene).

---

## Environment Availability

> Phase 7 is a pure code/config/scene change with no external service dependencies. GUT addon is already installed (`addons/gut/`). No new tools required.

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| Godot 4.x engine | All | ✓ | project.godot confirmed 4.x | — |
| GUT addon | Unit tests | ✓ | `addons/gut/` present | — |
| MetaData autoload | Progression screen | ✓ | Phase 6 complete | — |
| GameState autoload | All scene transitions | ✓ | Phase 6 complete | — |
| SaveManager autoload | has_active_run() | ✓ | Phase 6 complete | — |
| RunData autoload | reset_for_new_run() | ✓ | Phase 6 complete | — |

---

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | GUT v9.x (Godot 4) |
| Config file | `.gutconfig.json` (present, points to `res://test/unit/`) |
| Quick run command | Open GUT scene in Godot editor and run, or `godot --headless -s addons/gut/gut_cmdln.gd` |
| Full suite command | `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://test/unit/` |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| UI-01 | `has_active_run()` gates Continue button disabled state | unit | `test_main_scene_continue.gd` | ✅ (partial — routing tests exist; disabled-state test is new) |
| UI-01 | New Run when no active run → immediate start (no dialog) | unit | `test_main_scene_new_run_flow.gd` | ❌ Wave 0 |
| UI-01 | New Run when active run exists → ConfirmationDialog shown (not transition) | smoke/manual | manual — requires Godot editor | manual only |
| UI-01 | Progression button → transitions to MAIN_MENU phase (not an _IN_RUN_PHASE) | unit | `test_main_scene_progression_transition.gd` | ❌ Wave 0 |
| UI-05 | Unlocked cards are excluded from Cards tab rows | unit | `test_progression_scene_filter.gd` | ❌ Wave 0 |
| UI-05 | Buy card succeeds → MetaData.unlock_card returns true, df deducted | unit | extends existing `test_meta_data.gd` | ✅ (MetaData unit tests already cover unlock logic) |
| UI-05 | All tabs purchased → empty-state label logic | unit | `test_progression_scene_filter.gd` | ❌ Wave 0 |
| UI-05 | Affordability refresh: all Buy buttons disabled when df = 0 | unit | `test_progression_scene_filter.gd` | ❌ Wave 0 |

### Sampling Rate

- **Per task commit:** Run `test_meta_data.gd` + `test_main_scene_continue.gd` (existing, fast)
- **Per wave merge:** Full suite `res://test/unit/`
- **Phase gate:** Full suite green before `/gsd-verify-work`

### Wave 0 Gaps

- [ ] `test/unit/test_main_scene_new_run_flow.gd` — covers UI-01 new-run path (no active run case + active run ConfirmationDialog trigger)
- [ ] `test/unit/test_progression_scene_filter.gd` — covers UI-05 tab filtering, empty-state logic, affordability refresh (pure logic; instantiates scene script without full Godot scene tree)

*(Existing `test_meta_data.gd` already covers the MetaData purchase API. The new tests cover the UI-layer filtering and state logic above MetaData.)*

---

## Security Domain

> No new authentication, session management, cryptography, or input from external sources in Phase 7. All data flows are read-only from MetaData autoload (already persisted by Phase 6) or button press events with no user text input.

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | no | n/a |
| V3 Session Management | no | n/a |
| V4 Access Control | no | n/a |
| V5 Input Validation | minimal | Buy button is `disabled` before press; MetaData mutators have internal guards (`can_afford` + id validation) — no raw user text input |
| V6 Cryptography | no | n/a |

No new threat surface introduced. The Phase 6 guard pattern (`can_afford` check inside MetaData mutators) provides defense-in-depth even if the UI disabled state is bypassed.

---

## Sources

### Primary (HIGH confidence)

- `/websites/godotengine_en_4_6` (Context7) — ConfirmationDialog API (popup_centered, confirmed signal, get_ok_button, dialog_text), TabContainer (child name → tab title), Button.disabled (BaseButton.disabled property), ScrollContainer/VBoxContainer patterns
- `scenes/main/main_scene.gd` (codebase) — has_active_run(), _on_continue_pressed(), _on_new_game_pressed(), existing button wiring pattern
- `scripts/autoloads/GameState.gd` (codebase) — Phase enum, _IN_RUN_PHASES, transition_to() implementation; confirms R-01 resolution
- `scripts/autoloads/MetaData.gd` (codebase) — full mutation API, UNLOCK_CARD_COSTS, UNLOCK_RELIC_COSTS, BUFF_CATALOG constants
- `scripts/autoloads/SaveManager.gd` (codebase) — has_active_run(), save_run() trigger chain
- `scenes/shop/shop_scene.gd` (codebase) — purchase row pattern, disabled state, _update_credits_label equivalent
- `.planning/phases/07-ui-shell/07-CONTEXT.md` — all locked decisions
- `.planning/phases/07-ui-shell/07-UI-SPEC.md` — scene structure contract, interaction contract, code examples

### Secondary (MEDIUM confidence)

- `scenes/run_summary/run_summary_scene.gd` (codebase) — Back → MAIN_MENU transition pattern
- `scenes/main/main_scene.tscn` (codebase) — existing VBox offsets and anchor configuration for extension

---

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — all nodes are Godot 4.6 built-ins verified via Context7
- Architecture: HIGH — R-01 resolved by direct codebase inspection of `_IN_RUN_PHASES`
- Pitfalls: HIGH — all pitfalls derive from verified codebase facts (queue_free deferral is Godot-documented behavior; signal patterns verified in existing code)

**Research date:** 2026-05-20
**Valid until:** 2026-06-20 (Godot built-in APIs are stable; Phase 6 API surface is frozen)
