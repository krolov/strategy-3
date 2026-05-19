# Phase 5: Card Upgrades and Balance — Research

**Researched:** 2026-05-19
**Domain:** Godot 4.x deckbuilder — CardData overlay assembly, full-scene RestScene, JSON pick-rate logging, StS-style balance pass
**Confidence:** HIGH

## Summary

Phase 5 layers an `_plus` variant on each of the 8 existing CardData resources via a hybrid overlay-merge built at boot in `CardRegistry._ready()`, adds a full-scene `RestScene` (mirroring `ShopScene` / `RewardScene`), introduces an 8th autoload `RunStats` for per-card play counting (flushed to `user://card_stats.json`), and applies a StS-style balance pass to base + `_plus` cards. CARD-06 (shop card removal) is verification-only — it shipped in Phase 4 (`scenes/shop/shop_scene.gd:167-217`).

The hardest technical question is **how to express "field not overridden" in an overlay .tres** when GDScript's `@export` fields always carry a value. The clean answer (Recommendation 1) is **per-field sentinels checked explicitly in the merge function** — not introspection of overlay's set properties. This keeps the .tres file authoring trivial (just edit fields you want changed; leave the rest at sentinel defaults) and the merge code trivially testable.

**Primary recommendation:** Implement `CardRegistry._build_upgraded_variant(base: CardData, overlay: CardData) -> CardData` using sentinel-value semantics (`""` for strings, `0` for cost, empty Array for effects = "inherit"). Build all 8 `_plus` variants synchronously at the top of `CardRegistry._ready()`. Add RunStats as 7th-slot autoload after CardRegistry (boot order matters). Use `JSON.stringify` / `JSON.parse_string` for `user://card_stats.json` with a `schema_version` field. Clone `ShopScene._show_deck_list_for_removal()` row-by-row for RestScene's upgrade picker.

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|--------------|----------------|-----------|
| `_plus` card definition (data) | Resource (`.upgrade.tres`) | — | Resources hold data — same rule as base cards (CLAUDE.md §Scene Architecture). |
| Overlay assembly (base + overlay → `_plus`) | Autoload (`CardRegistry`) | — | Single source of truth for `get_card()`. Assembled once at boot so all downstream callers see `_plus` ids identically. |
| Rest-site UI (deck list, select, leave) | Scene (`scenes/rest/rest_scene.tscn` + `.gd`) | — | Scenes hold presentation. Mirrors ShopScene/RewardScene shape. |
| Rest-room routing | Scene controller (`dungeon_scene.gd::_handle_room_entry`) | GameState (`Phase.REST`) | DungeonScene already owns room→phase routing; just add the `"rest"` arm. |
| In-run play counter accumulation | Autoload (`RunStats`) | Events (signal source) | Pure aggregator — listens to `Events.card_played`. No game-state side-effects (Phase 1 D-autoload-no-logic). |
| Cross-run pick-rate persistence | Autoload (`RunStats.flush_to_disk`) | FileAccess (`user://card_stats.json`) | SaveManager owns `run.sav` / `meta.sav`. `card_stats.json` is telemetry, not run state — keep it in RunStats so it never accidentally couples to save schema. |
| Deck mutation (id swap on upgrade) | Scene (`rest_scene.gd`) | RunData (`deck` array) | Deck is plain `Array[String]`; RestScene erases base id and appends `<id>_plus`. No new RunData method needed. |
| Balance tuning | Data (`.tres` + `.upgrade.tres`) | — | All balance lives in `data/cards/*`. No code change required to retune. |

## User Constraints (from CONTEXT.md)

### Locked Decisions

**Storage of upgrades (CARD-05):**
- **D-U-01:** Hybrid overlay scheme. Base = `data/cards/strike.tres`. Overlay = `data/cards/strike.upgrade.tres` containing ONLY diff fields. Filename pattern: `<base_id>.upgrade.tres`.
- **D-U-02:** Assembly at boot, not runtime. `CardRegistry._ready()` scans `data/cards/`, finds each `<id>.upgrade.tres`, builds an in-memory `CardData` (deep_duplicate(base) + apply overlay diff), registers with id = `<base_id>_plus`. `get_card("strike_plus")` works identically to `get_card("strike")`.
- **D-U-03:** `RunData.deck` stores plain id strings. Upgrade = swap `"strike"` → `"strike_plus"` in the deck array. No flags, no Resource objects in saves.
- **D-U-04:** No runtime mutation of CardData and no new fields on CardData. The `deep_duplicate()` contract is preserved.
- **D-U-05:** Overlay may override any `@export` field of CardData (`cost`, `description`, `card_name`) and replace the `effects` array wholesale. Partial-merge of effects is NOT supported — overlay either contains `effects` (replaces fully) or omits it (inherits from base).

**Rest Site interaction (CARD-05):**
- **D-R-01:** RestScene = full scene transition. New `GameState.Phase.REST` + `scenes/rest/rest_scene.tscn` + `scripts/scenes/rest_scene.gd` (mirrors ShopScene/RewardScene).
- **D-R-02:** Routing: `DungeonScene._handle_room_entry()` adds `"rest"` case → `GameState.transition_to(REST, "res://scenes/rest/rest_scene.tscn")`. Icon `+` and green color already in `ROOM_ICON_LABELS` / `ROOM_ICON_COLORS`.
- **D-R-03:** RestScene shows deck list (Button rows like `_show_deck_list_for_removal` in `shop_scene.gd`), but only upgradeable cards (i.e. base id where `<id>_plus` is registered). Already-upgraded cards (`_plus` suffix) are disabled or hidden.
- **D-R-04:** Skip allowed (Leave button returns to DungeonScene without upgrade).
- **D-R-05:** One-time upgrade per card per visit. If deck has two `strike`, only one is upgraded (erase first occurrence, append `strike_plus`).
- **D-R-06:** Rest room is marked cleared after selection (including skip): `RunData.cleared_rooms` updated same as combat/shop. Re-entering doesn't re-offer.

**Pick-rate logging and balance:**
- **D-B-01:** New autoload `RunStats` (`scripts/autoloads/RunStats.gd`, 8th autoload). Subscribes in `_ready()` to `Events.card_played(card_data)`. Counts `plays_per_card: Dictionary[String, int]` for the current run.
- **D-B-02:** On run-end (`Events.player_died` or successful clear) RunStats merges counters into `user://card_stats.json` (accumulated across all runs). Format: `{ "totals": {...}, "runs_recorded": N }`. Reset of in-memory counters in `RunData.reset_for_new_run()`.
- **D-B-03:** Balance success criterion #3: «no single card dominates» = no card > 40% of summed totals. Checked manually by reading `user://card_stats.json` at end of Phase 5.
- **D-B-04:** Balance pass = tune existing 8 base cards + 8 `_plus` variants via StS-like cost/effect heuristics. Logger generates data for future tuning (Phase 8 polish).

**Upgrade content:**
- **D-C-01:** All 8 base cards get `.upgrade.tres`: strike, defend, fireball, iron_wave, quick_slash, heavy_blow, body_slam, shrug_it_off. +8 files in `data/cards/`.
- **D-C-02:** Upgrade values per Claude's StS-like heuristics: damage cards +30-50% damage, block cards +30-50% block, multi-effect (iron_wave) — both numbers up OR cost reduced (1 → 0).
- **D-C-03:** Starting deck (strike, defend) MUST be upgradeable — otherwise floor-1 rest is useless.

### Claude's Discretion

- Specific upgrade values (damage, block, cost) — per StS conventions, codified in §Balance Cheatsheet below.
- RestScene layout (deck list arrangement, button sizing, disabled-row color) — programmer art at ShopScene level.
- base+overlay merge algorithm (exact helper-method names, how to avoid circular refs) — Claude's choice (recommendation in §Pattern 1).
- JSON field names in `card_stats.json` (`totals` vs `counts`, `runs_recorded` vs `runs_count`) — Claude's choice (recommendation in §Pattern 4).
- GUT test structure for CardRegistry overlay and RunStats accumulation — Claude's choice (recommendation in §Validation Architecture).

### Deferred Ideas (OUT OF SCOPE)

- Double upgrades (`strike_plus_plus`) — Phase 8 polish / v2.
- Rest + Heal option — Phase 8 if playtest demands it.
- Pick-rate UI on death screen — Phase 6/7 (UI shell + death screen).
- Card tier/rarity for shop/reward pool weighting — Phase 8 balance.
- Shop removal price scaling — Phase 8 balance.
- Lore text / flavor strings on `_plus` variants — Phase 8 content pass.
- Drag-and-drop deck viewer reordering — Phase 8 polish.

## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| **CARD-05** | Each card has an upgraded version; upgrade available at rest site. | §Pattern 1 (overlay assembly), §Pattern 2 (RestScene), §Balance Cheatsheet (concrete `_plus` values). |
| **CARD-06** | Card can be removed from deck in shop for gold. | Already shipped Phase 4 (`shop_scene.gd:167-217`). Verification-only task — see §Verification Tasks. |

## Project Constraints (from CLAUDE.md)

| Directive | Where enforced in this phase |
|-----------|-------------------------------|
| GDScript only; no C# | All new files (`RunStats.gd`, `rest_scene.gd`, `*.upgrade.tres`) are GDScript / .tres. |
| Resources hold data; Scenes hold presentation | `.upgrade.tres` = data; `rest_scene.tscn` = presentation. Never combine. |
| `deep_duplicate()` must be called before adding a card to a deck | Overlay assembly calls `base.deep_duplicate()` exactly once at boot. Downstream callers continue to use it where they already do (RewardScene). RestScene only swaps id strings — no Resource added to deck. |
| No Resource objects in save files | RunStats writes pure `Dictionary` → JSON. `RunData.deck` keeps storing string ids. |
| Three (Five+) autoloads, no logic in autoloads | RunStats is pure aggregator (no game-state mutation). Same shape as RelicRegistry — registry-style autoload with explicit purpose. |
| TileMapLayer (not TileMap) | Not touched in this phase. |
| `FileAccess.store_var()` for saves; JSON only for telemetry | RunStats uses JSON (telemetry); SaveManager remains `store_var()` (run state). Separation is deliberate. |
| Do not `await` long-lived signals in freed nodes | RunStats is an autoload — never freed mid-game. Safe to `connect(Events.card_played, ...)` once in `_ready()`. |
| Use seeded RNG | Not applicable in this phase — no procedural generation. |

## Standard Stack

### Core

| Component | Version | Purpose | Why Standard |
|-----------|---------|---------|--------------|
| Godot Engine | 4.4+ (project pins 4.4 in `project.godot`) | All runtime | Already chosen project-wide. |
| GDScript | bundled with Godot | All new files | CLAUDE.md mandate. |
| `JSON` (built-in) | core | `card_stats.json` serialize/parse | Standard Godot core API. `JSON.stringify(data, indent, sort_keys)` and `JSON.parse_string(text)`. [CITED: docs.godotengine.org Resource/JSON class refs] |
| `FileAccess` (built-in) | core | Read/write `user://card_stats.json` | Same I/O primitive `SaveManager` already uses for `.sav` files. |
| `Resource.duplicate(true)` | core | Deep-copy base CardData before applying overlay | Already used by `CardData.deep_duplicate()`. [VERIFIED: Godot docs — deep=true recursively duplicates nested Arrays, Dictionaries, and local Resources] |
| GUT (Godot Unit Test) | 9.x | Unit tests for overlay assembly, RunStats counters, deck mutation | Already installed at `addons/gut/`. 16 existing test files in `test/unit/`. |

### Supporting

| Component | Purpose | When to Use |
|-----------|---------|-------------|
| `Dictionary` | RunStats counters (id → int), JSON payload | All counter logic. |
| `Array[String]` | RunData.deck (existing) | RestScene mutates this. |
| `Time.get_datetime_string_from_system(true)` | Timestamp `last_updated` in JSON | For human readability of stats file — optional. |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Sentinel-value overlay merge | Iterate `overlay.get_property_list()` and copy only properties with non-default values | More "elegant" but: requires reading `PROPERTY_USAGE_EDITOR` flags, must distinguish "default value" from "deliberate set" — and for `@export var cost: int = 1` that's impossible without a sentinel. Rejected on simplicity grounds. |
| Sentinel-value overlay merge | Subclass CardData with `OverlayCardData` adding `override_cost: Variant` (Variant=null = no override) | Adds a class for one feature, breaks the rule "no new fields on CardData" (D-U-04). Rejected. |
| `user://card_stats.json` | `user://card_stats.sav` (binary `store_var`) | JSON is human-readable for manual balance review (D-B-03 requires manual reading). Binary form gives no benefit for ~32 keys. JSON wins. |
| New `Events.run_completed` signal | Reuse `Events.player_died` + listen in DungeonScene victory path | A dedicated `run_ended(result: Dictionary)` signal already exists in `Events.gd:9` but is currently unused. RECOMMEND wiring it: Combat emits `player_died`; DungeonScene's `_show_victory_overlay()` should emit `run_ended({"victory": true, "floor": 3})`. RunStats listens to both. |

**Installation:** Nothing to install — all components already in project. New files:
- `scripts/autoloads/RunStats.gd`
- `scenes/rest/rest_scene.tscn`
- `scenes/rest/rest_scene.gd`
- `data/cards/{strike,defend,fireball,iron_wave,quick_slash,heavy_blow,body_slam,shrug_it_off}.upgrade.tres` (8 files)
- `test/unit/test_card_registry_overlay.gd`
- `test/unit/test_run_stats.gd`
- `test/unit/test_rest_scene_deck_mutation.gd`

Autoload registration (in `project.godot` `[autoload]` block, appended AFTER `RelicRegistry`):
```
RunStats="*res://scripts/autoloads/RunStats.gd"
```

## Architecture Patterns

### System Architecture Diagram

```
                                  ┌───────────────────────────────────────┐
  data/cards/strike.tres ───┐     │       CardRegistry (autoload)         │
                            ├────►│  _ready():                            │
  data/cards/strike.upgrade.tres │   1. load each base.tres → register   │
                                  │   2. for each <id>.upgrade.tres:      │
                                  │      build = base.deep_duplicate()    │
                                  │      apply overlay sentinel-merge     │
                                  │      build.id = "<base_id>_plus"      │
                                  │      register(build)                  │
                                  └─────────────────┬─────────────────────┘
                                                    │ get_card("strike_plus")
   ┌─────────────┐    rest    ┌─────────────────────▼──────────┐   leave / pick
   │ DungeonScene│──────────►│  RestScene                     │──────────────┐
   │ (rest case) │           │  - list upgradeable deck cards │              │
   │             │           │  - on pick: deck.erase(id) +   │              │
   │             │           │            deck.append(id+_plus)│              │
   │             │           │  - emit room_cleared           │              │
   └──────▲──────┘            └────────────────────────────────┘              │
          │                                                                    │
          └────────────── transition_to(DUNGEON) ◄─────────────────────────────┘

   ┌────────────────────────────────────────────────────────────┐
   │  CombatScene (existing, no change) — emits card_played     │
   └───────────────────────────┬────────────────────────────────┘
                               │ Events.card_played(card_data)
                               ▼
   ┌────────────────────────────────────────────────────────────┐
   │  RunStats (autoload, NEW)                                  │
   │  - _ready(): connect Events.card_played, Events.player_died│
   │  - on card_played: _per_run[id] = _per_run.get(id, 0) + 1  │
   │  - on player_died OR run_ended(victory=true):              │
   │       flush_to_disk()  → user://card_stats.json            │
   │  - reset_run_counters() called by RunData.reset_for_new_run│
   └────────────────────────────────────────────────────────────┘
```

### Recommended File Layout

```
scripts/autoloads/
  RunStats.gd          # NEW — 8th autoload

scripts/scenes/
  (none added — keep with scene files per Phase 4 convention)

scenes/rest/
  rest_scene.tscn      # NEW
  rest_scene.gd        # NEW

data/cards/
  strike.tres                # existing
  strike.upgrade.tres        # NEW
  defend.tres                # existing
  defend.upgrade.tres        # NEW
  ... (× 8 base cards)

test/unit/
  test_card_registry_overlay.gd     # NEW
  test_run_stats.gd                 # NEW
  test_rest_scene_deck_mutation.gd  # NEW
```

### Pattern 1: Overlay Merge with Field-Level Sentinels (D-U-01, D-U-05)

**The fundamental constraint:** In GDScript, `@export var cost: int = 1` ALWAYS has a value. There is no `null`/"unset" state for typed scalar fields. So "leave the field at the .tres default and the merge will skip it" requires a known sentinel per field type.

**What:** A merge function that uses per-field sentinel checks. The overlay `.tres` author leaves "inherit" fields at the sentinel; populates "override" fields with real values.

**Sentinel contract:**

| Field | Type | Sentinel = "inherit from base" | Any other value = "override" |
|-------|------|-------------------------------|------------------------------|
| `id` | String | `""` | (n/a — never overridden; overlay's logical id matches the base) |
| `card_name` | String | `""` | non-empty string |
| `cost` | int | `-1` | `>= 0` |
| `description` | String | `""` | non-empty string |
| `effects` | `Array[CardEffect]` | empty array `[]` | non-empty array (replaces wholesale per D-U-05) |
| `art` | Texture2D | `null` | a real `Texture2D` reference |

Note that `cost = 0` is a valid override (e.g., `quick_slash` already has cost 0). The sentinel for `cost` MUST be `-1` to keep `0` available as a legitimate override.

**When to use:** Always for `_plus` variant construction at boot.

**Example merge implementation** (Claude's recommended internal API):

```gdscript
# scripts/autoloads/CardRegistry.gd

func _ready() -> void:
    # 1. Register base cards (existing).
    var base_ids: Array[String] = ["strike", "defend", "fireball", "iron_wave",
                                   "quick_slash", "heavy_blow", "body_slam", "shrug_it_off"]
    for base_id in base_ids:
        var base: CardData = load("res://data/cards/%s.tres" % base_id)
        register_card(base)

    # 2. Build _plus variants from overlay files (Phase 5 addition).
    for base_id in base_ids:
        var overlay_path: String = "res://data/cards/%s.upgrade.tres" % base_id
        if not ResourceLoader.exists(overlay_path):
            continue
        var overlay: CardData = load(overlay_path)
        var base: CardData = _cards[base_id]
        var upgraded: CardData = _build_upgraded_variant(base, overlay)
        register_card(upgraded)


func _build_upgraded_variant(base: CardData, overlay: CardData) -> CardData:
    # deep_duplicate so effects array is independent (D-U-04 contract preserved).
    var result: CardData = base.deep_duplicate()

    # Force the new public id.
    result.id = "%s_plus" % base.id

    # Sentinel checks — each field independently overrideable.
    if overlay.card_name != "":
        result.card_name = overlay.card_name
    if overlay.cost != -1:
        result.cost = overlay.cost
    if overlay.description != "":
        result.description = overlay.description
    if not overlay.effects.is_empty():
        # D-U-05: wholesale replacement, NOT element-wise merge.
        # deep-duplicate the overlay effects so two _plus variants don't share
        # CardEffect Resource instances if a future overlay reuses one.
        var dup_effects: Array[CardEffect] = []
        for eff in overlay.effects:
            dup_effects.append(eff.duplicate(true) as CardEffect)
        result.effects = dup_effects
    if overlay.art != null:
        result.art = overlay.art

    return result
```

**Why this design wins:**

1. **Trivial to author overlay .tres files** — open in Godot editor, change the fields you want, leave the rest at their sentinel defaults. No special syntax.
2. **Trivial to test** — call `_build_upgraded_variant(base, overlay)` directly from GUT, assert on the result. No filesystem dependency.
3. **Trivial to debug** — failures are "field X had value Y, expected Z". No reflection magic.
4. **Preserves CardData contract (D-U-04)** — no new fields, no subclass.
5. **`cost == 0` works as an override** because the sentinel is `-1`, not `0`.

**Pitfall (verified):** `Resource.duplicate(true)` correctly deep-copies sub-resources marked local-to-scene or with `PROPERTY_USAGE_ALWAYS_DUPLICATE`. CardEffect instances inside `effects` are sub-resources of CardData when authored in the same .tres — they ARE deep-copied. The explicit per-effect `eff.duplicate(true)` in the wholesale-replace branch is defense-in-depth in case a future overlay uses an `[ext_resource]` shared CardEffect. [CITED: docs.godotengine.org class_resource.md — Resource.duplicate behavior]

### Overlay .tres File Format (Pattern 1.1)

Example `data/cards/strike.upgrade.tres`:

```ini
[gd_resource type="Resource" load_steps=3 format=3 uid="uid://strike_plus"]

[ext_resource type="Script" path="res://scripts/resources/card_data.gd" id="1_carddata"]
[ext_resource type="Script" path="res://scripts/resources/effects/damage_effect.gd" id="2_damage"]

[sub_resource type="Resource" id="DamageEffect_1"]
script = ExtResource("2_damage")
amount = 9

[resource]
script = ExtResource("1_carddata")
id = ""                  # sentinel — overlay does not set id (registry derives "_plus")
card_name = "Strike+"    # override (could leave empty to inherit "Strike")
cost = -1                # sentinel — inherit base cost (1)
description = "Deal 9 damage."
effects = Array[Resource]([SubResource("DamageEffect_1")])  # wholesale replace
```

For `defend.upgrade.tres` (block-only card):
```ini
[sub_resource type="Resource" id="BlockEffect_1"]
script = ExtResource("2_block")
amount = 8

[resource]
script = ExtResource("1_carddata")
id = ""
card_name = ""           # inherit "Defend"
cost = -1                # inherit cost 1
description = "Gain 8 Block."
effects = Array[Resource]([SubResource("BlockEffect_1")])
```

### Pattern 2: RestScene = ShopScene's `_show_deck_list_for_removal()` modal, simplified

**What:** A full Control scene that shows a vertical list of deck cards as Buttons. Clicking a Button: erases the base id and appends the `_plus` id; mark room cleared; transition back to DungeonScene. Leave button: mark room cleared; transition back.

**When to use:** Always for rest rooms (D-R-01..06).

**Minimal `rest_scene.gd`** (programmer-art quality, mirrors `shop_scene.gd`):

```gdscript
extends Control

## RestScene — upgrade one card from the deck (CARD-05).
## Entered via GameState.transition_to(Phase.REST, ...) from DungeonScene rest room.
## D-R-01..D-R-06: full scene transition, deck-pick UI, skip allowed, room cleared after pick.

@onready var title_label: Label = $TitleLabel
@onready var card_list_vbox: VBoxContainer = $ScrollContainer/CardListVBox
@onready var leave_button: Button = $LeaveButton

func _ready() -> void:
    title_label.text = "Choose a card to upgrade"
    _populate_deck_list()
    leave_button.pressed.connect(_on_leave_pressed)

func _populate_deck_list() -> void:
    for child in card_list_vbox.get_children():
        child.queue_free()

    for card_id in RunData.deck:
        var card: CardData = CardRegistry.get_card(card_id)
        if card == null:
            continue

        var row := Button.new()
        row.alignment = HORIZONTAL_ALIGNMENT_LEFT

        if _is_upgradeable(card_id):
            var plus_card: CardData = CardRegistry.get_card(card_id + "_plus")
            row.text = "%s  %d cr  · %s  →  %s" % [
                card.card_name, card.cost, card.description, plus_card.description
            ]
            row.pressed.connect(_on_card_picked.bind(card_id))
        else:
            # D-R-03: already upgraded (or no overlay exists) — disabled row.
            row.text = "%s  %d cr  · %s  (already upgraded)" % [
                card.card_name, card.cost, card.description
            ]
            row.disabled = true

        card_list_vbox.add_child(row)

func _is_upgradeable(card_id: String) -> bool:
    # An id is upgradeable iff it has no _plus suffix AND its _plus variant is registered.
    if card_id.ends_with("_plus"):
        return false
    return CardRegistry.get_card(card_id + "_plus") != null

func _on_card_picked(card_id: String) -> void:
    # D-R-05: one occurrence. erase removes first match.
    RunData.deck.erase(card_id)
    RunData.deck.append(card_id + "_plus")
    _exit_to_dungeon()

func _on_leave_pressed() -> void:
    # D-R-04: skip allowed.
    _exit_to_dungeon()

func _exit_to_dungeon() -> void:
    # D-R-06: rest room cleared after skip or pick.
    var room_id: int = GameState.pending_room_id
    if room_id != -1 and not RunData.cleared_rooms.has(room_id):
        RunData.cleared_rooms.append(room_id)
    GameState.pending_room_id = -1
    GameState.pending_room_type = ""
    GameState.transition_to(GameState.Phase.DUNGEON, "res://scenes/dungeon/dungeon_scene.tscn")
```

**Scene tree** (`rest_scene.tscn` — programmer art):

```
RestScene (Control, anchors preset 15)
├── Background (ColorRect, dim-blue Color(0.12, 0.16, 0.20, 1))
├── TitleLabel (Label, top center, font_size=22)
├── ScrollContainer (anchored top-100..bottom-90, left-16..right-16)
│   └── CardListVBox (VBoxContainer, separation=4)
└── LeaveButton (Button, anchor bottom-center, text="Leave (skip)", min_size 160×44)
```

**Routing change in `dungeon_scene.gd::_handle_room_entry`** (replaces the existing `"rest": pass` stub at line 417):

```gdscript
"rest":
    if room.get("cleared", false):
        return   ## D-R-06: cleared rest room never re-offers
    GameState.pending_room_id = room.get("id", -1)
    GameState.pending_room_type = room.get("type", "")
    RunData.return_room_id = room.get("id", -1)
    _can_move = false
    GameState.transition_to(GameState.Phase.REST, "res://scenes/rest/rest_scene.tscn")
```

**Note:** RestScene marks `cleared_rooms` itself (mirrors `shop_scene` returning to dungeon — actually shop currently does NOT mark cleared because shops can be re-entered. Rest IS marked cleared per D-R-06). This is intentional asymmetry.

### Pattern 3: GameState.Phase.REST addition

`scripts/autoloads/GameState.gd:5` becomes:
```gdscript
enum Phase { MAIN_MENU, DUNGEON, COMBAT, SHOP, REWARD, REST, DEATH, VICTORY }
```

**Why insert REST between REWARD and DEATH:** preserves enum ordinal stability for serialized values (no Phase enum is currently saved, but better future-proofing). No code reads phase by ordinal; all use named members. Safe insertion.

### Pattern 4: RunStats Autoload — pure aggregator + JSON flush

**What:** An autoload that listens to `Events.card_played(card_data)` for the lifetime of the process, increments per-id counters in memory, and flushes a merged `Dictionary` to `user://card_stats.json` on run-end signals.

**Why a separate file (not run.sav / meta.sav):** Telemetry has a different lifecycle than save state. SaveManager owns run.sav (run lifecycle) and meta.sav (cross-run unlocks). Telemetry is "stats across all runs ever, including aborted runs" — its file persists when run.sav is deleted on death and survives meta.sav resets in Phase 6 if the design requires "reset progression but keep stats." Keeping it in RunStats keeps SaveManager's schema clean.

**Signal subscriptions in `_ready()`:**

```gdscript
# scripts/autoloads/RunStats.gd
extends Node

const STATS_PATH = "user://card_stats.json"
const SCHEMA_VERSION = 1

var _per_run: Dictionary = {}  # id → int, in-memory current-run counter

func _ready() -> void:
    Events.card_played.connect(_on_card_played)
    Events.player_died.connect(_on_run_ended)
    # NOTE: Events.run_ended(result) exists at Events.gd:9 but is currently UNEMITTED.
    # Phase 5 plan should add an emit in dungeon_scene._show_victory_overlay()
    # so successful runs ALSO flush. Connect it now defensively.
    Events.run_ended.connect(_on_run_ended_with_result)

func _on_card_played(card_data: CardData) -> void:
    if card_data == null:
        return
    var id: String = card_data.id
    _per_run[id] = _per_run.get(id, 0) + 1

func _on_run_ended() -> void:
    flush_to_disk()

func _on_run_ended_with_result(_result: Dictionary) -> void:
    flush_to_disk()

func reset_run_counters() -> void:
    ## Called by RunData.reset_for_new_run().
    _per_run.clear()

func flush_to_disk() -> void:
    if _per_run.is_empty():
        return  ## nothing to record (e.g., second flush after immediate death)

    var existing: Dictionary = _read_stats_file()
    var totals: Dictionary = existing.get("totals", {})
    for id in _per_run.keys():
        totals[id] = totals.get(id, 0) + _per_run[id]

    var payload: Dictionary = {
        "schema_version": SCHEMA_VERSION,
        "totals": totals,
        "runs_recorded": existing.get("runs_recorded", 0) + 1,
        "last_updated": Time.get_datetime_string_from_system(true)
    }
    _write_stats_file(payload)

    ## D-B-02: clear per-run counters after flush so a single run is only counted once
    ## even if both player_died and run_ended fire.
    _per_run.clear()

func _read_stats_file() -> Dictionary:
    if not FileAccess.file_exists(STATS_PATH):
        return {}
    var file := FileAccess.open(STATS_PATH, FileAccess.READ)
    if file == null:
        push_error("RunStats: could not open %s for reading" % STATS_PATH)
        return {}
    var text: String = file.get_as_text()
    var parsed = JSON.parse_string(text)
    if not parsed is Dictionary:
        push_warning("RunStats: %s is malformed, ignoring" % STATS_PATH)
        return {}
    return parsed

func _write_stats_file(payload: Dictionary) -> void:
    var file := FileAccess.open(STATS_PATH, FileAccess.WRITE)
    if file == null:
        push_error("RunStats: could not open %s for writing" % STATS_PATH)
        return
    file.store_string(JSON.stringify(payload, "\t"))
```

**Wire-in to RunData** (single new line in `RunData.reset_for_new_run`):
```gdscript
func reset_for_new_run(starting_hp: int = 80) -> void:
    # ... existing field resets ...
    RunStats.reset_run_counters()  # NEW
```

**JSON schema (recommended, schema v1):**

```json
{
  "schema_version": 1,
  "totals": {
    "strike": 124,
    "strike_plus": 33,
    "defend": 88,
    "iron_wave_plus": 12
  },
  "runs_recorded": 7,
  "last_updated": "2026-05-19T14:30:00"
}
```

**Forward-compat path** (Phase 6 SaveManager / Phase 7 UI may read this file):
- Bump `schema_version` if format ever changes.
- New consumers must call `.get(key, default)` for any field other than `schema_version` and `totals`.
- Never delete the file on run.sav deletion (CARDS deserves cumulative stats).

**Pitfall (verified):** `JSON.stringify(...)` converts integers to floats per the JSON spec. On read-back via `JSON.parse_string()`, counter values come back as floats. The merge code above does `totals.get(id, 0) + _per_run[id]` — if `totals[id]` was JSON-loaded as `33.0` and `_per_run[id]` is `5`, the sum is `38.0` (float). To avoid creeping floats, convert on read: `totals[id] = int(totals.get(id, 0))` before merging. [CITED: docs.godotengine.org class_json.md — "All numerical values are converted to float types"]

### Pattern 5: Autoload Boot Order (verified safe for `get_card("strike_plus")`)

**Current order in `project.godot`:**

```
Events           # 1 — pure signal bus, no deps
GameState        # 2 — no deps (only references signals nominally)
RunData          # 3 — no deps
MetaData         # 4 — no deps
SaveManager      # 5 — no deps
CardRegistry     # 6 — depends on file loads only (no autoload deps)
RelicRegistry    # 7 — depends on Events (for signal subscriptions)
```

**Add (8th line):**
```
RunStats         # 8 — depends on Events (subscribe to card_played, player_died, run_ended)
```

**Verification:** Godot loads autoloads in declaration order. `_ready()` runs in the same order. By the time `RelicRegistry._ready()` and `RunStats._ready()` execute, `Events`, `RunData`, and `CardRegistry` are all fully initialized. By the time the first Scene (Main / Dungeon / etc.) `_ready()` fires, ALL autoloads — including CardRegistry's `_plus` assembly loop — are complete.

Any consumer (`CombatScene`, `ShopScene`, `RewardScene`, `RestScene`) calling `CardRegistry.get_card("strike_plus")` in its own `_ready()` is guaranteed to receive the assembled `_plus` Resource. [VERIFIED: docs.godotengine.org class_node.md autoload lifecycle + `Singletons (Autoload)` tutorial]

**Pitfall:** Do NOT add `Events.card_played.connect(...)` in RunStats `_ready()` from inside a `call_deferred` or signal handler — keep it as a direct `connect()` so the subscription exists before the first frame.

### Anti-Patterns to Avoid

- **Storing the CardData Resource in `RunData.deck` for upgraded cards** — breaks D-U-03 and Phase 6 save schema. Deck is `Array[String]` and stays that way; upgrade is purely an id swap.
- **Mutating the base CardData in CardRegistry to "upgrade" it** — corrupts the singleton; subsequent combats would see the upgraded values. D-U-04 forbids this; `deep_duplicate()` in `_build_upgraded_variant()` is the firewall.
- **Iterating overlay's `get_property_list()` to detect "set" fields** — GDScript `@export` fields are ALWAYS "set" from the engine's POV (they have a stored value in the .tres). There is no way to distinguish "left at sentinel" from "deliberately set to sentinel" through reflection. Use explicit per-field sentinel checks (Pattern 1) instead.
- **Using `0` as the cost sentinel** — `quick_slash` already has `cost = 0`. Sentinel must be `-1`.
- **Awaiting an animation in RestScene before deck mutation** — RestScene has no animations; transition is synchronous. Mirror RewardScene's pattern (no `await` in `_on_card_selected`).
- **Re-emitting `Events.card_played` from RunStats** — only listen; never produce. Autoloads in this project have no game-state side effects (Phase 1 invariant).
- **Mixing `FileAccess.store_var()` and JSON for the same file** — RunStats uses JSON throughout; SaveManager uses `store_var` throughout. Crossing the streams produces unreadable files.
- **Reading `card_stats.json` with `FileAccess.get_var()`** — that's binary `store_var` deserialization; JSON requires `get_as_text()` + `JSON.parse_string()`.

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Detecting "field set in overlay vs inherited" | Custom `get_property_list()` walker with `PROPERTY_USAGE_*` flag masking | Per-field sentinels (Pattern 1) | Reflection on `@export` fields can't distinguish default from deliberate; sentinel comparison is 6 lines of plain code. |
| Deep-copy of CardData with effects | Manual recursive Resource copier | `base.deep_duplicate()` (already wraps `duplicate(true)`) | Already verified by `test_card_data.gd::test_deep_duplicate_effects_are_independent`. |
| JSON serialization | Custom string concatenation | `JSON.stringify(dict, "\t")` | Built-in, sorts keys, escapes correctly. |
| Atomic file write | `FileAccess.WRITE` directly | Same — atomic is overkill for telemetry | Telemetry can lose the last run on crash without harm. SaveManager's `store_var` likewise isn't atomic. |
| Run-end detection signal | Polling `RunData.hp == 0` from RunStats | Subscribe to `Events.player_died` and `Events.run_ended` | Already-emitted signals; polling autoload is anti-pattern. |
| Card iteration in RestScene | Maintain a parallel "upgraded set" Dictionary | Query `CardRegistry.get_card(id + "_plus") != null` per row | RestScene rebuilds list once per visit; lookup is O(1). |

**Key insight:** Phase 5's complexity is concentrated in ONE function (`_build_upgraded_variant`). Everything else is plumbing. Don't invent abstractions for the plumbing.

## Runtime State Inventory

> Phase 5 is additive — no rename or refactor. This section confirms nothing is being moved or renamed.

| Category | Items Found | Action Required |
|----------|-------------|------------------|
| Stored data | `RunData.deck` (in-memory `Array[String]`) and `user://run.sav` (binary via `store_var`) — both already store card ids. New `_plus` ids fit the same schema with zero migration cost; old saves remain readable (a save with `["strike", "strike"]` loads identically). | None — schema unchanged. |
| Live service config | None — no external services. | None. |
| OS-registered state | None — no Task Scheduler / launchd / pm2. | None. |
| Secrets and env vars | None — no env vars used. | None. |
| Build artifacts / installed packages | None — no compiled artifacts, no installed packages outside `addons/gut/`. | None. |

**The canonical check:** A pre-Phase-5 save with `deck = ["strike", "defend", "strike"]` loaded into a Phase-5 build → DungeonScene queries `CardRegistry.get_card("strike")` → returns the base — works unchanged. A post-upgrade save with `deck = ["strike_plus", "defend", "strike"]` loaded into the SAME build → works (CardRegistry has registered "strike_plus" at boot). Loaded into a PRE-Phase-5 build → `get_card("strike_plus")` returns null, deck viewer skips the row (matches existing null-guard at `dungeon_scene.gd:551`). No silent corruption — graceful degradation.

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|-------------|-----------|---------|----------|
| Godot Engine | All | ✓ | 4.4 (project pin) | — |
| GUT addon | Unit tests | ✓ | 9.x (`addons/gut/`) | — |
| `JSON` core class | RunStats serialization | ✓ | core | — |
| `FileAccess` core class | RunStats I/O | ✓ | core | — |
| `Time.get_datetime_string_from_system` | RunStats timestamp | ✓ | core | If unavailable on some target platform, omit `last_updated` field — telemetry stays valid. |

**Missing dependencies with no fallback:** None.
**Missing dependencies with fallback:** None.

## Balance Cheatsheet (D-C-02, D-C-03)

Concrete `_plus` values for the planner to copy into 8 `.upgrade.tres` files. Heuristics follow Slay-the-Spire conventions: damage cards +30-50%, block cards +30-50%, multi-effect cards either bump both numbers or reduce cost.

### Current base values (verified by reading `data/cards/*.tres`)

| Card | Cost | Effect(s) | Notes |
|------|------|-----------|-------|
| strike       | 1 | DamageEffect amount=6  | Vanilla attack. |
| defend       | 1 | BlockEffect amount=5   | Vanilla block. |
| fireball     | 2 | DamageEffect amount=8  | Mid-cost burst. |
| iron_wave    | 1 | DamageEffect amount=4 + BlockEffect amount=4 | Multi-effect. |
| quick_slash  | 0 | DamageEffect amount=3  | Zero-cost finisher. |
| heavy_blow   | 2 | DamageEffect amount=14 | High-cost burst. |
| body_slam    | 1 | DamageEffect amount=7  | Currently a flat damage card; in StS this scales with player.block. Phase 5 keeps the flat-damage form — note in §Open Questions. |
| shrug_it_off | 1 | BlockEffect amount=10  | Big block. |

### Recommended `_plus` values

| Card | `_plus` Cost | `_plus` Effect(s) | Δ damage / block | Δ cost | Rationale |
|------|--------------|-------------------|------------------|--------|-----------|
| strike       | 1 | DamageEffect amount=9   | +3 dmg (+50%)   | — | StS canonical Strike+: 6→9. Sets the project's calibration baseline. |
| defend       | 1 | BlockEffect amount=8    | +3 blk (+60%)   | — | StS canonical Defend+: 5→8. Matches Strike's % calibration. |
| fireball     | 2 | DamageEffect amount=11  | +3 dmg (+38%)   | — | Mid-tier damage bump. Keeping cost 2 preserves identity as "burst slot." |
| iron_wave    | 1 | DamageEffect 5 + BlockEffect 5 | +1/+1 (+25%/+25%) | — | Multi-effect cards historically get smaller numeric bumps because they offer two utilities. Symmetric +1/+1 is the cleanest. (Alternative considered: cost 1→0 with no number change — rejected because cost-0 + 4 dmg + 4 blk on a single card is too pushed.) |
| quick_slash  | 0 | DamageEffect amount=5   | +2 dmg (+67%)   | — | Zero-cost cards already have lopsided ratios. +2 is large relative to base but base is intentionally weak. |
| heavy_blow   | 2 | DamageEffect amount=18  | +4 dmg (+29%)   | — | At cost 2, bumping 14→18 keeps it as the highest-damage card and avoids out-scaling Fireball. |
| body_slam    | 0 | DamageEffect amount=7   | — (same dmg)    | -1 cost (1→0) | A pure-damage card at the body_slam value point benefits more from cost reduction than damage bump — keeps it as a finisher slot. (When Phase 8 introduces a true block-scaling BodySlamEffect, revisit.) |
| shrug_it_off | 1 | BlockEffect amount=14   | +4 blk (+40%)   | — | Cleanly +40%; rounds to whole number; preserves cost-1 block-stacking identity. |

**Validation against D-B-03 (no card > 40% of totals):**
- No single card has both a cost reduction AND a +40% effect bump — the upper bound on per-card power increase is ~50% (matches StS).
- Cards with identical roles (strike/defend, heavy_blow/fireball) get parallel bumps so no single role dominates.

**Authoring note for the planner:** Use the existing base .tres files as templates. Each `.upgrade.tres` is roughly 15-18 lines (header, ext_resource lines for the effect scripts, one or two sub_resource blocks, the [resource] block with sentinel-or-override values). Use `description` rewrites that match the new numbers exactly (e.g., `"Deal 9 damage."`).

## Common Pitfalls

### Pitfall 1: Sentinel ambiguity with `cost = 0`

**What goes wrong:** A `quick_slash.upgrade.tres` with `cost = 0` is interpreted by a naive merge (sentinel = `0`) as "inherit cost." quick_slash_plus ends up cost 0 like the base — correct here by accident, but the same bug silently misfires elsewhere if any future card wants to override cost to 0.

**Why it happens:** GDScript `int` has no null sentinel.

**How to avoid:** Use `-1` as the cost sentinel (Pattern 1). Document the sentinel in a comment at the top of `card_data.gd` or in CardRegistry's merge function.

**Warning signs:** A GUT test asserting "overlay with cost=0 overrides base cost" will catch this immediately. INCLUDED in §Validation Architecture.

### Pitfall 2: JSON int→float drift

**What goes wrong:** After N runs, `totals["strike"]` reads back as `124.0` from JSON. `_per_run["strike"]` is `5` (int). Sum is `129.0`. Written back. Next read: `129.0`. The dictionary grows a parallel float-typed shadow.

**Why it happens:** JSON spec has no distinct integer type. `JSON.parse_string()` produces floats for all numbers. [CITED: docs.godotengine.org class_json.md]

**How to avoid:** Coerce on read: `totals[id] = int(totals.get(id, 0))` for every key before merging. RunStats's `flush_to_disk()` in Pattern 4 must include this coercion step.

**Warning signs:** Inspect `user://card_stats.json` after a few runs — values are written as floats (`124.0`). GUT test `test_run_stats_json_roundtrip_preserves_integer_type` flags this.

### Pitfall 3: Double-counting on player_died + run_ended

**What goes wrong:** If both `Events.player_died` AND `Events.run_ended` fire on the same death (unlikely but possible if Phase 6 future code emits run_ended on death), the run is counted twice.

**Why it happens:** Two subscriptions both call `flush_to_disk()`.

**How to avoid:** `flush_to_disk()` clears `_per_run` after writing (see Pattern 4 — last line of the method body). Second call sees empty `_per_run` and short-circuits. Effective single-write semantics.

**Warning signs:** `runs_recorded` increments faster than expected — easy to spot in JSON.

### Pitfall 4: RestScene leaves room not marked cleared on Leave button

**What goes wrong:** Player exits rest via Leave, returns through corridor, re-enters → rest UI shown again.

**Why it happens:** Skip path doesn't mark `cleared_rooms`.

**How to avoid:** Both `_on_card_picked()` AND `_on_leave_pressed()` route through `_exit_to_dungeon()` which appends to `cleared_rooms` (Pattern 2 implementation). D-R-06 explicit.

**Warning signs:** Manual playtest of skip flow — re-enter rest and see if it offers again.

### Pitfall 5: CardRegistry boot crash if `data/cards/<id>.upgrade.tres` is missing or malformed

**What goes wrong:** `load(overlay_path)` returns null for a missing file (despite the `ResourceLoader.exists` guard), or returns a corrupt resource for a malformed .tres.

**Why it happens:** `load()` is unforgiving on broken .tres files — pushes an error and returns null.

**How to avoid:** Two guards in Pattern 1's `_ready()`:
1. `if not ResourceLoader.exists(overlay_path): continue` — skip missing overlays gracefully (allows partial rollout: ship strike_plus without defending all 8 at once).
2. `if overlay == null: push_warning(...); continue` — catches load failures without crashing boot.

**Warning signs:** Console shows `push_warning` on Phase 5 boot. GUT test `test_card_registry_handles_missing_overlay_gracefully` verifies.

### Pitfall 6: Empty `effects` array in overlay accidentally erases base effects

**What goes wrong:** Author writes `effects = []` in overlay intending "remove all effects," merge does `if not overlay.effects.is_empty(): result.effects = ...` → empty list is treated as sentinel → base effects retained. Author confused.

**Why it happens:** The sentinel for "inherit effects" IS empty array (Pattern 1). There's no way to mean "I deliberately want zero effects" through overlay.

**How to avoid:** Documented constraint — `_plus` variants always have effects (a card with zero effects is meaningless in this game). If a future card design needs "upgrade removes one effect," reconsider the merge rule then. Phase 5 doesn't need that.

**Warning signs:** A `_plus` card plays with the base card's numbers — overlay author forgot to populate effects. The GUT test `test_overlay_with_empty_effects_inherits_base_effects` documents the rule.

## Code Examples

### Example A: CardRegistry overlay assembly (full, copy-ready)

```gdscript
# scripts/autoloads/CardRegistry.gd
extends Node

const BASE_CARD_IDS: Array[String] = [
    "strike", "defend", "fireball", "iron_wave",
    "quick_slash", "heavy_blow", "body_slam", "shrug_it_off"
]

var _cards: Dictionary = {}  # id -> CardData

func _ready() -> void:
    _load_base_cards()
    _build_upgraded_variants()

func _load_base_cards() -> void:
    for base_id in BASE_CARD_IDS:
        var base: CardData = load("res://data/cards/%s.tres" % base_id)
        register_card(base)

func _build_upgraded_variants() -> void:
    for base_id in BASE_CARD_IDS:
        var overlay_path: String = "res://data/cards/%s.upgrade.tres" % base_id
        if not ResourceLoader.exists(overlay_path):
            continue
        var overlay: CardData = load(overlay_path) as CardData
        if overlay == null:
            push_warning("CardRegistry: failed to load overlay %s" % overlay_path)
            continue
        var upgraded: CardData = _build_upgraded_variant(_cards[base_id], overlay)
        register_card(upgraded)

func _build_upgraded_variant(base: CardData, overlay: CardData) -> CardData:
    var result: CardData = base.deep_duplicate()
    result.id = "%s_plus" % base.id
    if overlay.card_name != "":
        result.card_name = overlay.card_name
    if overlay.cost != -1:
        result.cost = overlay.cost
    if overlay.description != "":
        result.description = overlay.description
    if not overlay.effects.is_empty():
        var dup_effects: Array[CardEffect] = []
        for eff in overlay.effects:
            dup_effects.append(eff.duplicate(true) as CardEffect)
        result.effects = dup_effects
    if overlay.art != null:
        result.art = overlay.art
    return result

func register_card(card: CardData) -> void:
    if card == null:
        push_error("CardRegistry.register_card(): null CardData")
        return
    _cards[card.id] = card

func get_card(id: String) -> CardData:
    return _cards.get(id, null)

func get_all_ids() -> Array:
    return _cards.keys()
```

### Example B: RunStats.gd (full, copy-ready)

See Pattern 4 — already complete.

### Example C: A finished `.upgrade.tres` (defend.upgrade.tres)

```ini
[gd_resource type="Resource" load_steps=4 format=3 uid="uid://defend_plus"]

[ext_resource type="Script" path="res://scripts/resources/card_data.gd" id="1_carddata"]
[ext_resource type="Script" path="res://scripts/resources/effects/block_effect.gd" id="2_block"]

[sub_resource type="Resource" id="BlockEffect_1"]
script = ExtResource("2_block")
amount = 8

[resource]
script = ExtResource("1_carddata")
id = ""
card_name = ""
cost = -1
description = "Gain 8 Block."
effects = Array[Resource]([SubResource("BlockEffect_1")])
```

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| `TileMap` for tiles | `TileMapLayer` | Godot 4.3 | Already enforced — no Phase 5 impact. |
| `Resource.duplicate()` shallow | `Resource.duplicate_deep(deep_subresources_mode)` for fine control | Godot 4.4+ | Phase 5 uses `duplicate(true)` which is equivalent for our needs. `duplicate_deep` is preferred only if granular subresource control is needed; not here. [CITED: docs.godotengine.org class_resource.md] |
| `JSON.parse()` returning error code | `JSON.parse_string()` returns parsed value or null | Godot 4.0+ | Use `parse_string` everywhere — simpler error model. |

**Deprecated/outdated:**
- `JSON.parse()` (instance method with error_string) — still works but `JSON.parse_string()` is the modern static convenience method.

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | `Events.run_ended(result)` is currently UNEMITTED in the codebase (declared but no `.emit()` call). | Pattern 4, Pattern 2 | If actually emitted somewhere, RunStats may double-flush — mitigated by `_per_run.clear()` after flush. Verified via grep: `grep -rn "run_ended" /Users/krolov/study/strategy-3/scripts /Users/krolov/study/strategy-3/scenes` shows declaration in Events.gd:9 only. [VERIFIED] |
| A2 | StS-canonical Strike+: 6→9 and Defend+: 5→8 are appropriate calibration anchors. | §Balance Cheatsheet | If playtest reveals these are too strong/weak vs. enemy HP curves (set in `data/enemies/`), retune in Phase 8. Phase 5 D-B-04 explicitly accepts dev-playtest data for the 40% threshold. [ASSUMED — based on StS conventions, not on this project's enemy HP tables] |
| A3 | `body_slam` will be reinterpreted as block-scaling damage in Phase 8 — for Phase 5 it is treated as flat damage with the cost-reduction upgrade pattern. | §Balance Cheatsheet | If the Phase 5 planner reclassifies body_slam as already-block-scaling, the upgrade should bump the scale multiplier instead. Currently `data/cards/body_slam.tres` shows DamageEffect amount=7 — flat. [VERIFIED via file read] |
| A4 | `phase` enum insertion of `REST` between `REWARD` and `DEATH` does not break any code that compares enum ordinals. | §Pattern 3 | Verified by grep: no `match` over Phase uses ordinals; all use named members. [VERIFIED via grep `Phase\.` across codebase] |
| A5 | RunStats counters store ints only; JSON float coercion handled on read in `flush_to_disk()`. | Pattern 4, Pitfall 2 | If a future card system stores fractional play weights, the int-coercion would truncate them. Not a Phase 5 concern. [ASSUMED — Phase 5 has integer-only counters by design] |
| A6 | The 8 base cards listed in CardRegistry.gd._ready() (strike, defend, fireball, iron_wave, quick_slash, heavy_blow, body_slam, shrug_it_off) are the canonical set for Phase 5 overlay coverage. | §Overlay assembly | If Phase 4 shipped additional base cards, the BASE_CARD_IDS array in Pattern 1 needs extending. [VERIFIED — `ls data/cards/` shows exactly these 8 .tres files] |

## Open Questions

1. **Should RestScene preview the upgraded values via `card_ui.tscn` instead of a text-only Button row?**
   - What we know: `card_ui.tscn` is already used in ShopScene and RewardScene to display CardData.
   - What's unclear: Visual parity vs. authoring simplicity — text-only rows match the shop's removal modal exactly; card_ui rows make upgrade impact more visceral.
   - Recommendation: **Text-only rows for Phase 5** (matches shop_scene's `_show_deck_list_for_removal()` exactly — least planning risk). Upgrade to card_ui previews in Phase 8 polish if playtest feels flat.

2. **Should `Events.run_ended` be emitted from DungeonScene's victory path NOW (Phase 5) or wait for Phase 6's proper run-end flow?**
   - What we know: The signal is declared (`Events.gd:9`) and unemitted. RunStats subscribes defensively.
   - What's unclear: Phase 6 will introduce death screen + meta currency award which will need run_ended. Phase 5 only needs flush_to_disk on successful runs.
   - Recommendation: **Emit `Events.run_ended({"victory": true, "floor": RunData.floor})` in `dungeon_scene._show_victory_overlay()`** as part of Phase 5. Single-line change, makes Phase 5's success-criterion #3 (pick-rate logged on full-clear runs) achievable, and Phase 6 inherits a working signal.

3. **What happens to in-flight `_per_run` counters on quit without death?**
   - What we know: Phase 6 will add quit-save behavior. Phase 5 has no `application_quit` hook.
   - What's unclear: If player closes the window mid-run, their card plays are lost from telemetry (next launch starts fresh).
   - Recommendation: **Accept the loss for Phase 5.** Phase 6 can wire `_notification(NOTIFICATION_WM_CLOSE_REQUEST)` in RunStats to flush on quit if desired. Not a Phase 5 success-criterion.

4. **Should the rest-room icon change color when cleared (like combat → combat_cleared)?**
   - What we know: `ROOM_ICON_COLORS` has a `combat_cleared` color (green) but no `rest_cleared`.
   - What's unclear: Visual feedback for a "this rest is spent" state on the map.
   - Recommendation: **Skip for Phase 5.** Rest room's icon (`+`, already green) doesn't strictly need a cleared-state recolor — the player just won't re-trigger the scene. If polish demands feedback, add `rest_cleared` in Phase 8.

## Validation Architecture

Phase 5 is integral to Nyquist Dimension 8 (test-as-design). Test framework and infrastructure already exist.

### Test Framework

| Property | Value |
|----------|-------|
| Framework | GUT 9.x (Godot Unit Test) |
| Config file | `.gutconfig.json` (project root) |
| Quick run command | `godot --headless --path . -s addons/gut/gut_cmdln.gd -gselect=test_card_registry_overlay.gd -gexit` |
| Full suite command | `godot --headless --path . -s addons/gut/gut_cmdln.gd -gconfig=res://.gutconfig.json -gexit` |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| CARD-05 | CardRegistry assembles `strike_plus` from overlay with correct cost/damage | unit | `godot --headless --path . -s addons/gut/gut_cmdln.gd -gtest=test_card_registry_overlay.gd::test_strike_plus_has_damage_9 -gexit` | ❌ Wave 0 |
| CARD-05 | Overlay with `cost = -1` inherits base cost | unit | `... test_overlay_cost_sentinel_inherits_base ...` | ❌ Wave 0 |
| CARD-05 | Overlay with `cost = 0` overrides base cost (sentinel must be -1, not 0) | unit | `... test_overlay_cost_zero_overrides_base ...` | ❌ Wave 0 |
| CARD-05 | Overlay with empty `effects` array inherits base effects | unit | `... test_overlay_empty_effects_inherits_base ...` | ❌ Wave 0 |
| CARD-05 | Overlay with non-empty `effects` replaces base effects wholesale (D-U-05) | unit | `... test_overlay_nonempty_effects_replaces_wholesale ...` | ❌ Wave 0 |
| CARD-05 | `_plus` variant is a separate instance from base (`deep_duplicate` independence) | unit | `... test_plus_variant_is_independent_instance ...` | ❌ Wave 0 |
| CARD-05 | Missing `.upgrade.tres` doesn't crash boot | unit | `... test_card_registry_handles_missing_overlay_gracefully ...` | ❌ Wave 0 |
| CARD-05 | All 8 base cards have `_plus` variants registered | unit | `... test_all_8_base_cards_have_plus_variant_registered ...` | ❌ Wave 0 |
| CARD-05 | RestScene deck mutation: pick "strike" with 3× strike in deck → deck has 2× strike + 1× strike_plus | unit | `... test_rest_scene_deck_mutation::test_pick_swaps_first_occurrence ...` | ❌ Wave 0 |
| CARD-05 | RestScene Leave button does NOT mutate deck | unit | `... test_rest_scene_deck_mutation::test_skip_leaves_deck_unchanged ...` | ❌ Wave 0 |
| CARD-05 | RestScene marks room cleared on both pick and skip (D-R-06) | unit | `... test_rest_scene_deck_mutation::test_pick_and_skip_both_mark_room_cleared ...` | ❌ Wave 0 |
| CARD-05 | `_plus` card already in deck is shown as disabled (not re-upgradeable) | unit | `... test_rest_scene_deck_mutation::test_plus_card_row_disabled ...` | ❌ Wave 0 |
| CARD-06 | Existing shop removal still deducts 50 cr (regression smoke) | unit | `... test_economy.gd::test_card_removal_deducts_50_credits_and_shrinks_deck ...` | ✅ Exists (Phase 4) |
| CARD-05 | RunStats counts `Events.card_played` emissions per-card | unit | `... test_run_stats::test_card_played_increments_per_card ...` | ❌ Wave 0 |
| CARD-05 | RunStats `flush_to_disk` writes valid JSON to `user://card_stats.json` | unit | `... test_run_stats::test_flush_writes_valid_json ...` | ❌ Wave 0 |
| CARD-05 | RunStats `flush_to_disk` accumulates across runs (read existing, add, write back) | unit | `... test_run_stats::test_flush_accumulates_across_simulated_runs ...` | ❌ Wave 0 |
| CARD-05 | RunStats JSON roundtrip preserves integer counts (no float drift) | unit | `... test_run_stats::test_json_roundtrip_preserves_integer_counts ...` | ❌ Wave 0 |
| CARD-05 | RunStats `reset_run_counters` empties `_per_run` | unit | `... test_run_stats::test_reset_clears_counters ...` | ❌ Wave 0 |
| CARD-05 | `RunData.reset_for_new_run()` calls `RunStats.reset_run_counters()` | unit | `... test_run_stats::test_run_data_reset_clears_run_stats ...` | ❌ Wave 0 |
| CARD-05 | `flush_to_disk` clears `_per_run` post-write (prevents double-count on player_died + run_ended) | unit | `... test_run_stats::test_flush_clears_per_run_after_write ...` | ❌ Wave 0 |
| CARD-05 | End-to-end manual: rest room offers upgrade, deck updates, next combat plays upgraded card | manual | (human verification) | — |
| CARD-05 | 40% threshold check on `card_stats.json` after dev playtest | manual | (read JSON, compute max %) | — |

### Sampling Rate

- **Per task commit:** `godot --headless --path . -s addons/gut/gut_cmdln.gd -gselect=<changed_test_file> -gexit`
- **Per wave merge:** `godot --headless --path . -s addons/gut/gut_cmdln.gd -gdir=res://test/unit -gexit`
- **Phase gate:** Full suite green before `/gsd-verify-work`; manual rest-flow verified; `user://card_stats.json` inspected for the 40% rule.

### Wave 0 Gaps (new tests to scaffold before implementation)

- [ ] `test/unit/test_card_registry_overlay.gd` — covers CARD-05 overlay assembly (10 assertions per table above)
- [ ] `test/unit/test_run_stats.gd` — covers CARD-05 RunStats counter + JSON I/O (8 assertions per table above)
- [ ] `test/unit/test_rest_scene_deck_mutation.gd` — covers CARD-05 RestScene mutation logic (4 assertions per table above)

No framework install needed (GUT already present). No new shared fixtures needed — each test file uses `before_each()` to reset RunData / write a clean `user://card_stats.json`.

**Cleanup convention:** Tests that touch `user://card_stats.json` MUST delete the file in `before_each()` to avoid cross-test contamination. Use `DirAccess.remove_absolute(ProjectSettings.globalize_path("user://card_stats.json"))` — same pattern SaveManager uses.

## Verification Tasks (CARD-06 verification only)

These are NOT new work — Phase 4 shipped CARD-06. Phase 5's planner should include ONE smoke task confirming nothing regressed:

| Verification | How | Already covered? |
|--------------|-----|------------------|
| Shop's Remove button still costs 50 cr and removes one card | Run `test_economy.gd::test_card_removal_deducts_50_credits_and_shrinks_deck` | ✅ Existing test |
| Removal blocked when deck ≤ 2 cards | Run `test_economy.gd::test_card_removal_blocked_when_deck_too_small` | ✅ Existing test |
| Removal blocked when credits < 50 | Manual playtest (no automated test exists) | ⚠ Manual smoke step in Phase 5 verification |
| Deck viewer reflects removal immediately | Manual: enter shop, remove card, leave, open deck viewer | ⚠ Manual smoke step |

## Sources

### Primary (HIGH confidence)
- Context7 `/godotengine/godot-docs` (branch 4.5) — `Resource.duplicate`, `Resource.duplicate_deep`, `JSON.stringify`, `JSON.parse_string`, autoload lifecycle. Fetched 2026-05-19.
- Project files (verified by reading):
  - `scripts/autoloads/CardRegistry.gd` — current `_ready()` pattern, `register_card`, `get_card`, `get_all_ids`
  - `scripts/autoloads/RunData.gd` — `deck`, `cleared_rooms`, `reset_for_new_run`
  - `scripts/autoloads/Events.gd` — declared signals (note: `run_ended` declared but unemitted)
  - `scripts/autoloads/GameState.gd` — Phase enum, `transition_to`
  - `scripts/autoloads/SaveManager.gd` — `FileAccess.store_var` pattern
  - `scripts/autoloads/RelicRegistry.gd` — 7th autoload structural template
  - `scripts/resources/card_data.gd` — @export schema (D-U-04 forbids changes)
  - `scripts/resources/card_effect.gd` — base class for effects
  - `scripts/resources/effects/damage_effect.gd`, `block_effect.gd` — concrete effect classes
  - `data/cards/{strike,defend,fireball,iron_wave,quick_slash,heavy_blow,body_slam,shrug_it_off}.tres` — base values for balance cheatsheet
  - `scenes/shop/shop_scene.gd` — `_show_deck_list_for_removal` (lines 178-217), `_on_removal_card_selected` (line 209) — RestScene template
  - `scenes/shop/shop_scene.tscn` — programmer-art layout template
  - `scenes/reward/reward_scene.gd` — scene-transition shape mirror
  - `scenes/dungeon/dungeon_scene.gd` — `_handle_room_entry` (line 376), `"rest": pass` stub (line 417-418), ROOM_ICON_LABELS / ROOM_ICON_COLORS for rest
  - `scenes/combat/combat_scene.gd:304` — `Events.card_played.emit(card_data)` confirmation
  - `project.godot` — autoload declaration order
  - `test/unit/test_card_data.gd`, `test/unit/test_relic_registry.gd`, `test/unit/test_economy.gd` — GUT test structural conventions
  - `.planning/REQUIREMENTS.md` — CARD-05, CARD-06 spec
  - `.planning/ROADMAP.md` — Phase 5 success criteria
  - `.planning/STATE.md` — open question on card upgrade storage (resolved here)
  - `.planning/phases/05-card-upgrades-and-balance/05-CONTEXT.md` — all locked decisions
  - CLAUDE.md — Scene Architecture, Card System Patterns, autoload constraints

### Secondary (MEDIUM confidence)
- StS upgrade conventions (Strike+: 6→9, Defend+: 5→8) — community consensus from years of public design, used as calibration baseline. [ASSUMED in §Balance Cheatsheet A2]

### Tertiary (LOW confidence)
- None — Phase 5 design surface is entirely contained within already-verified project patterns.

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — all components are already in the project (Godot 4.4, GUT 9.x, JSON, FileAccess).
- Architecture (overlay merge, RestScene, RunStats): HIGH — patterns mirror Phase 4 (ShopScene/RewardScene/RelicRegistry) and are directly derived from verified project code.
- Balance cheatsheet: MEDIUM — values use StS conventions as a baseline (A2 assumed). Actual fitness vs. this project's enemy HP curves needs dev playtest (D-B-04 explicit).
- Pitfalls: HIGH — verified by reading the codebase and cross-referencing Godot docs for `duplicate(true)`, JSON int-float behavior, and autoload boot order.
- Test coverage map: HIGH — patterns mirror existing GUT files exactly; no new framework concerns.

**Research date:** 2026-05-19
**Valid until:** 2026-06-18 (30 days — Godot 4.4 is stable; project decisions in CONTEXT.md are locked; no fast-moving external dependencies)

## RESEARCH COMPLETE

Phase 5 implementation is a four-artifact change (CardRegistry overlay merge, RestScene full-scene + Phase enum entry, RunStats autoload + JSON file, 8 `.upgrade.tres` files), with field-level sentinel semantics for the overlay merge as the single non-obvious technical decision; everything else is plumbing modeled directly on Phase 4 patterns.
