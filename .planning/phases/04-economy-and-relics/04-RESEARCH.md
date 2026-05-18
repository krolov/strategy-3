# Phase 4: Economy and Relics — Research

**Researched:** 2026-05-18
**Domain:** Godot 4.x GDScript — in-run economy, relic passive system, scene transitions, CanvasLayer UI overlays
**Confidence:** HIGH — all findings are verified against the existing codebase; no external libraries needed

---

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

**Relic Design and Architecture (RELI-01, RELI-02)**
- D-R-01: Relic passive effects are event-driven via Events signals. Relics connect to the existing Events signal bus (e.g., `combat_ended`, `card_played`, `room_entered`) in the RelicRegistry autoload at boot. No polling — pure signal-driven side effects.
- D-R-02: New RelicRegistry autoload (7th autoload), mirroring CardRegistry exactly: `scripts/autoloads/RelicRegistry.gd`, `get_relic(id: String) -> RelicData`, `_ready()` preloads all `data/relics/*.tres` files. `RunData.relics` already stores IDs — RelicRegistry looks up the Resource by ID.
- D-R-03: Claude designs 10 relics fitting the existing mechanics (strength/weakness/vulnerability/block status system, 3-floor format, 2-card starter deck expanding during the run). Planner produces the specific list of 10 with effect values.

**Shop Scene and Economy (ECON-01, ECON-02, ECON-03)**
- D-S-01: Shop is a full scene transition — `GameState.transition_to(Phase.SHOP, "res://scenes/shop/shop_scene.tscn")`. Consistent with the combat flow pattern already established. After purchasing, shop transitions back to `GameState.transition_to(Phase.DUNGEON, "res://scenes/dungeon/dungeon_scene.tscn")`.
- D-S-02: Shop contents are generated once per floor using the dungeon seed (seeded RNG). Shop room is NOT cleared on exit — player can revisit and see the same items (unsold items remain). Shop offers: 3–4 cards for purchase, 1–2 relics for purchase, and a card removal service. All costs deducted from `RunData.credits`.
- D-S-03: Generous economy values — Enemy credit drops: 15–40 cr; Card purchase: 40–60 cr; Relic purchase: 75–100 cr; Card removal: 50 cr (fixed).
- D-S-04: Currency renamed from `gold` to `credits` (abbreviated `cr` in UI). `RunData.gold` → `RunData.credits` in Phase 4. All UI labels updated. This is a Phase 4 task — downstream agents must rename the field and all references.

**Card Reward Flow (CARD-03, CARD-04)**
- D-CR-01: Post-combat reward is a full scene transition — `GameState.transition_to(Phase.REWARD, "res://scenes/reward/reward_scene.tscn")`. CombatScene emits `Events.combat_ended(true)` → DungeonScene triggers transition to RewardScene → after card selection (or skip) → back to DungeonScene.
- D-CR-02: 3 random cards from the full CardRegistry pool are offered. Player can skip ("None" option) and take no card. Duplicates allowed if the pool is small. `deep_duplicate()` is called on the selected card before adding to `RunData.deck`.
- D-CR-03: CARD-04 (dungeon card drops): ~30% of combat rooms also contain a bonus card pickup, shown inside the existing RewardScene as a 4th option (labelled "Floor loot"). No new room type needed. The bonus card is selected by seeded RNG from a subset of cards. The 30% chance is determined when the floor is generated.

**Deck Viewer (UI-04)**
- D-DV-01: Deck viewer is a button in the HUD of both DungeonScene and CombatScene. Pressing it opens a CanvasLayer overlay panel listing all cards in `RunData.deck` by name and cost. No scene transition needed — pure UI overlay. Press again (or Escape) to close.

### Claude's Discretion
- Exact 10 relic designs (names, effect values, which Events signals they connect to)
- `RelicData` Resource structure (analogous to `CardData`: `id`, `relic_name`, `description`, `art`, `effect_trigger: String`, `effect_value: int`)
- ShopScene UI layout at programmer-art level (colored panels, Label nodes — no pixel art)
- RewardScene UI layout at programmer-art level
- Whether shop card selection uses the same `data/cards/` pool as CardRegistry or a shop-specific subset

### Deferred Ideas (OUT OF SCOPE)
- Full cyberpunk/hacker setting overhaul
- Card tier/rarity system for weighted reward pools
- Shop price scaling (card removal gets more expensive)
- Drag-and-drop for deck viewer
- Relic lore text
</user_constraints>

---

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| ECON-01 | Enemies drop gold (credits) after death | CombatScene._end_combat() is the hook; award gold before scene timer fires; UI-SPEC §Surface 6 covers popup |
| ECON-02 | Shop sells 3–4 cards and 1–2 relics for credits | ShopScene (new scene); seeded RNG from RunData.dungeon_seed + floor; D-S-02 |
| ECON-03 | Shop offers card removal service | ShopScene sub-flow: DeckListPanel; minimum deck guard (>2 cards); 50 cr fixed cost |
| RELI-01 | Relics are passive items with unique effects, acquirable in dungeon or shop | RelicData Resource + RelicRegistry autoload; event-driven via Events signals |
| RELI-02 | At least 10 unique relics in v1 | 10 .tres files in data/relics/; designed to fit existing status effect system |
| RELI-03 | Relics displayed in UI during run (icons with tooltips) | RelicRow HBoxContainer in both CombatScene and DungeonScene HUDs; CanvasLayer tooltip Panel |
| CARD-03 | After combat victory player chooses 1 of 3 offered cards (RewardScene) | RewardScene (new scene); 3 CardUI instances; deep_duplicate() on selection |
| CARD-04 | Cards also drop in dungeon rooms (~30% chance) | 4th card in RewardScene; floor_has_loot flag per room set during floor generation |
| UI-04 | Player can view their full current deck at any time during a run | DeckViewerLayer CanvasLayer overlay in both CombatScene and DungeonScene |
</phase_requirements>

---

## Summary

Phase 4 completes the in-run economy loop. The codebase from Phases 1–3 provides all necessary integration hooks: `Events.combat_ended`, `GameState.Phase.SHOP/REWARD` (already declared), `RunData.relics: Array[String]` (already exists), `DungeonScene._handle_room_entry()` with a stub `"shop"` case, and `CombatScene._on_restart_timer_timeout()` where credit awards go. No new architectural patterns are needed — this phase extends existing patterns without reworking them.

The primary technical work falls into five self-contained subsystems: (1) rename `RunData.gold` → `RunData.credits` atomically, (2) create `RelicData` Resource and `RelicRegistry` autoload (mirrors CardRegistry exactly), (3) implement `RewardScene` using existing `card_ui.tscn`, (4) implement `ShopScene` with seeded inventory, and (5) add `DeckViewerLayer` CanvasLayer overlay to both combat and dungeon HUDs. The relic passive effect system uses the existing `Events` signal bus — relics connect lambdas in `RelicRegistry._ready()` and fire when the matching signal is emitted.

**Primary recommendation:** Implement in this order: (a) credits rename + RelicData/RelicRegistry wave, (b) RewardScene + CARD-03/CARD-04, (c) ShopScene, (d) RelicUI HUD row + deck viewer. Each wave is independently testable.

---

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Credit award on enemy death | CombatScene (client) | RunData (data store) | Combat owns entity death detection; RunData persists the value cross-scene |
| Credit display in HUD | CombatScene + DungeonScene UI | RunData (source of truth) | Each scene's HUD reads RunData.credits directly in _update_ui() |
| RewardScene card selection | RewardScene (separate scene) | CardRegistry (card lookup), RunData (deck write) | Full scene transition, owns the 3-card pick and deep_duplicate() call |
| Shop inventory generation | ShopScene | CardRegistry + RelicRegistry (pool lookup), RunData (credits deduction) | Seeded RNG from RunData.dungeon_seed; ShopScene generates and persists sold flags |
| Card removal | ShopScene sub-flow | RunData (deck mutation) | Deck list panel inside ShopScene; direct RunData.deck.erase() |
| Relic passive effects | RelicRegistry autoload | Events (signal bus), RunData (active relic list) | Autoload connects lambdas in _ready(); fires on Events signals during all scenes |
| Relic UI display | CombatScene + DungeonScene HUDs | RelicRegistry (data lookup) | HUD nodes read RunData.relics, look up RelicData from RelicRegistry |
| Deck viewer | CanvasLayer overlay (both scenes) | RunData.deck + CardRegistry | No scene transition; CanvasLayer layer=100 overlays existing scene |
| Floor loot flag | DungeonScene._load_floor() | RunData (room data) | Determined at floor generation time alongside enemy assignment |

---

## Standard Stack

### Core (All verified against existing codebase)

| Component | Pattern | Purpose | Verified In |
|-----------|---------|---------|-------------|
| RelicData | `class_name RelicData extends Resource` | Data-only relic definition, loaded from .tres | CLAUDE.md §Scene Architecture |
| RelicRegistry | `extends Node` autoload | Preload all relic .tres at boot; `get_relic(id)` lookup | `CardRegistry.gd` (mirror) |
| RewardScene | `extends Control` scene | Post-combat card pick UI | `GameState.Phase.REWARD` already declared |
| ShopScene | `extends Control` scene | Economy purchase UI | `GameState.Phase.SHOP` already declared |
| DeckViewerLayer | `CanvasLayer` node (layer=100) | In-scene deck inspector overlay | CONTEXT.md D-DV-01 |
| RelicRow | `HBoxContainer` in HUD | Relic icon strip with tooltip | UI-SPEC.md §Surface 3 |
| GUT (v9.x) | Already installed in `addons/gut/` | Unit test framework | `.gutconfig.json` present |

### Supporting

| Component | Pattern | When to Use |
|-----------|---------|-------------|
| `RandomNumberGenerator` seeded | `rng.seed = RunData.dungeon_seed + floor * 1000 + offset` | Shop inventory, floor loot chance — matches combat seeding pattern |
| `Tween.bind_node(self)` | Credit award popup animation | No await; node-bound cleanup per Pitfall 2 |
| `CanvasLayer` z_index=100 | Deck viewer overlay | Must be above all scene nodes; Backdrop mouse_filter=STOP blocks input to scene below |
| `StyleBoxFlat` | Panel backgrounds | Matches existing CombatScene/DungeonScene panel style |

### No External Dependencies

This phase requires zero new addons or packages. All tooling (GUT, Godot built-ins) is already installed. [VERIFIED: project.godot autoload list, addons/ directory]

---

## Architecture Patterns

### System Architecture Diagram

```
[DungeonScene]
    _handle_room_entry("shop") ──────────────────────────► [ShopScene]
    _handle_room_entry("combat") ─► [CombatScene]              │ Leave / purchase
         │ victory + credit award                               │
         │ GameState.transition_to(REWARD)               GameState.transition_to(DUNGEON)
         ▼                                                      │
    [RewardScene] ◄──────────────────────────────────────────── ◘ (back to dungeon)
         │ card selected (deep_duplicate)
         │ RunData.deck += [card_id]
         │ GameState.transition_to(DUNGEON)
         ▼
    [DungeonScene] (reloaded)
         │
    [RelicRegistry] ──── connects lambdas ───► [Events signals]
         │                                         │
         │                        combat_started, card_played, combat_ended, room_entered
         │                                         │
         └── checks RunData.relics ────────────────┘ (only fire if relic ID is active)

[HUD overlays in both DungeonScene + CombatScene]
    RelicRow ─── RunData.relics ─► RelicRegistry.get_relic(id) ─► RelicData (icon, tooltip)
    DeckViewerLayer (CanvasLayer layer=100) ── toggle ──► lists RunData.deck via CardRegistry
```

### Recommended Project Structure (Phase 4 additions)

```
scripts/
  autoloads/
    RelicRegistry.gd          # NEW — 7th autoload, mirrors CardRegistry
  resources/
    relic_data.gd             # NEW — RelicData class_name Resource
scenes/
  reward/
    reward_scene.tscn         # NEW
    reward_scene.gd           # NEW
  shop/
    shop_scene.tscn           # NEW
    shop_scene.gd             # NEW
data/
  relics/
    iron_plating.tres         # NEW x10
    energy_crystal.tres
    serpent_fang.tres
    berserker_ring.tres
    thornmail.tres
    lucky_coin.tres
    blood_chalice.tres
    ancient_tome.tres
    shadow_cloak.tres
    whetstone.tres
test/
  unit/
    test_relic_registry.gd    # NEW — RelicData load + get_relic()
    test_economy.gd           # NEW — credits award, deduction, min-deck guard
    test_reward_scene.gd      # NEW — card pick adds to RunData.deck
```

### Pattern 1: RelicRegistry — Mirror of CardRegistry

**What:** Autoload that preloads all .tres files from `data/relics/` at boot. Provides `get_relic(id)` → RelicData. Also owns connecting relic passive effects to Events signals.

**When to use:** Any scene needing relic data or any code needing to know which relics are active.

```gdscript
# Source: Derived from scripts/autoloads/CardRegistry.gd (verified in codebase)
extends Node

var _relics: Dictionary = {}  # id -> RelicData
## Lambdas stored to allow disconnection on run reset (Phase 6).
var _relic_connections: Array[Callable] = []

func _ready() -> void:
    # Preload all relic .tres files at boot.
    var dir := DirAccess.open("res://data/relics/")
    if dir:
        dir.list_dir_begin()
        var fname := dir.get_next()
        while fname != "":
            if fname.ends_with(".tres"):
                var res: RelicData = load("res://data/relics/" + fname)
                if res != null:
                    _relics[res.id] = res
            fname = dir.get_next()
    _connect_active_relics()

func get_relic(id: String) -> RelicData:
    return _relics.get(id, null)

func _connect_active_relics() -> void:
    # Connect passive effects for all relics currently in RunData.relics.
    for relic_id in RunData.relics:
        var relic: RelicData = get_relic(relic_id)
        if relic == null:
            continue
        _connect_relic_effect(relic)

func _connect_relic_effect(relic: RelicData) -> void:
    match relic.trigger_signal:
        "combat_started":
            var cb := func(_d = null): _apply_relic_on_combat_start(relic)
            Events.room_entered.connect(cb)
            _relic_connections.append(cb)
        "card_played":
            var cb := func(card_data): _apply_relic_on_card_played(relic, card_data)
            Events.card_played.connect(cb)
            _relic_connections.append(cb)
        # ... other signal types
```

### Pattern 2: Relic Passive Effect Hook — combat_started via room_entered

**What:** Events has no `combat_started` signal. The correct hook is `Events.room_entered(room_id, room_type)` filtered on `room_type == "combat"` or `room_type == "boss"`. The relic lambda checks room_type before acting.

**Critical insight:** Relics that apply block at combat start must hook into the CombatScene initialization path. The cleanest approach: RelicRegistry listens to `room_entered`; when type is "combat" or "boss", it writes a pending relic effect into a shared structure that CombatScene reads during `_start_combat()`. Alternatively, CombatScene can call `RelicRegistry.apply_combat_start_effects(player_entity)` directly after initializing `player_entity`. The second approach is simpler and more testable.

**Recommended for Phase 4:** CombatScene calls `RelicRegistry.apply_combat_start_effects(player_entity)` in `_start_combat()`, after `player_entity` is initialized. RelicRegistry iterates `RunData.relics` and applies effects with `trigger_signal == "combat_started"`.

```gdscript
# Source: Pattern derived from existing CombatScene._start_combat() in combat_scene.gd
# In CombatScene._start_combat(), after player_entity is initialized:
RelicRegistry.apply_combat_start_effects(player_entity)

# In RelicRegistry:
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
            "add_max_hp":
                pass  # Handled at run start, not combat start
```

### Pattern 3: deep_duplicate() for Card Rewards

**What:** When the player selects a card in RewardScene, `deep_duplicate()` must be called on the CardData resource before appending the ID to `RunData.deck`. This prevents shared resource mutation.

**Why it matters:** `CardRegistry._cards["strike"]` is a singleton Resource. Multiple copies of "strike" in the deck must be independent instances. `deep_duplicate()` calls `Resource.duplicate(true)` — deep=true duplicates nested Resources (the `effects: Array[CardEffect]`), not just the top-level fields. Shallow `duplicate()` would share the effects array between all "strike" instances, meaning a combat mutation to one copy affects all copies.

**Correct pattern:**
```gdscript
# Source: Verified in scripts/resources/card_data.gd and test/unit/test_card_data.gd
func _on_card_selected(card_data: CardData) -> void:
    var new_copy: CardData = card_data.deep_duplicate()  # Independent instance
    RunData.deck.append(new_copy.id)                      # Store ID only, not the Resource
    GameState.transition_to(GameState.Phase.DUNGEON,
        "res://scenes/dungeon/dungeon_scene.tscn")
```

**Note:** Only the ID is stored in RunData.deck. The deep_duplicate() ensures the registry resource is not mutated during the reward display (e.g., if hover effects touch card data). The duplicate itself is not stored — only its ID.

### Pattern 4: Shop Seeded RNG

**What:** Shop inventory is generated once per floor using a deterministic seed so revisiting shows the same items.

```gdscript
# Source: Pattern matches _assign_enemy_ids() in dungeon_scene.gd (verified in codebase)
func _generate_shop_inventory() -> void:
    var rng := RandomNumberGenerator.new()
    # Use floor*1000 offset to separate from combat seed (+999) and enemy assignment (+999)
    rng.seed = max(1, RunData.dungeon_seed + RunData.floor * 1000 + 500)

    var all_card_ids: Array = CardRegistry.get_all_ids()  # New helper method
    var all_relic_ids: Array = RelicRegistry.get_all_ids()

    var card_count: int = rng.randi_range(3, 4)
    _shop_cards.clear()
    for _i in card_count:
        var idx: int = rng.randi_range(0, all_card_ids.size() - 1)
        _shop_cards.append({
            "id": all_card_ids[idx],
            "price": rng.randi_range(40, 60),
            "sold": false
        })

    var relic_count: int = rng.randi_range(1, 2)
    _shop_relics.clear()
    for _i in relic_count:
        var idx: int = rng.randi_range(0, all_relic_ids.size() - 1)
        _shop_relics.append({
            "id": all_relic_ids[idx],
            "price": rng.randi_range(75, 100),
            "sold": false
        })
```

**Implication:** CardRegistry and RelicRegistry need a `get_all_ids() -> Array[String]` helper method. This is a one-line addition: `return _cards.keys()`.

### Pattern 5: Floor Loot Flag

**What:** DungeonScene._assign_enemy_ids() is extended to also determine which combat rooms have floor loot (30% chance).

```gdscript
# Source: Extension of _assign_enemy_ids() in dungeon_scene.gd (verified in codebase)
# In _assign_enemy_ids(), after setting enemy_id:
if room.get("type", "") == "combat":
    room["floor_loot"] = (rng.randf() < 0.30)
    # If floor_loot: pick a bonus card ID seeded from same RNG
    if room["floor_loot"]:
        var all_ids: Array = CardRegistry.get_all_ids()
        room["loot_card_id"] = all_ids[rng.randi_range(0, all_ids.size() - 1)]
```

RewardScene reads `GameState.pending_loot_card_id` (set by DungeonScene before transition) to decide whether to show the 4th card slot.

### Pattern 6: DeckViewerLayer CanvasLayer Overlay

**What:** A CanvasLayer with layer=100 sits inside the scene tree (child of scene root). Toggled visible/hidden. The Backdrop ColorRect has `mouse_filter=STOP` to block all input to the scene below while open.

```gdscript
# Source: UI-SPEC.md §Surface 4 — Deck Viewer Overlay (verified in 04-UI-SPEC.md)
@onready var deck_viewer_layer: CanvasLayer = $DeckViewerLayer
@onready var card_list_vbox: VBoxContainer = $DeckViewerLayer/DeckPanel/PanelVBox/CardList/CardListVBox
@onready var deck_viewer_title: Label = $DeckViewerLayer/DeckPanel/PanelVBox/TitleRow/TitleLabel

func _on_deck_button_pressed() -> void:
    if deck_viewer_layer.visible:
        deck_viewer_layer.visible = false
    else:
        _populate_deck_viewer()
        deck_viewer_layer.visible = true

func _populate_deck_viewer() -> void:
    for child in card_list_vbox.get_children():
        child.queue_free()
    deck_viewer_title.text = "Your Deck — %d cards" % RunData.deck.size()
    for card_id in RunData.deck:
        var card: CardData = CardRegistry.get_card(card_id)
        if card == null:
            continue
        var row := Label.new()
        row.text = "%s  %d cr  · %s" % [card.card_name, card.cost, card.description]
        row.add_theme_font_size_override("font_size", 14)
        card_list_vbox.add_child(row)

func _input(event: InputEvent) -> void:
    if deck_viewer_layer.visible and event.is_action_pressed("ui_cancel"):
        deck_viewer_layer.visible = false
        get_viewport().set_input_as_handled()
```

### Pattern 7: Credits Rename — Atomic Change

**What:** `RunData.gold` → `RunData.credits` must be renamed in one atomic plan. All references must update together to avoid partial-rename runtime errors.

**Files to update (verified by grep):**
- `scripts/autoloads/RunData.gd` — field declaration + `reset_for_new_run()` + `populate_from_save()`
- `scenes/combat/combat_scene.gd` — any future gold references added in Phase 4
- `scenes/dungeon/dungeon_scene.gd` — `_update_hud()` if it displays gold
- Any new Phase 4 scenes (RewardScene, ShopScene) — use `credits` from day one

**Grep command for verification:** `grep -rn "\.gold" --include="*.gd" /path/to/project/`

**Current state (verified):** `RunData.gold` exists at line 3 of `RunData.gd`; it is referenced in `reset_for_new_run()` (line 23) and `populate_from_save()` (line 40). No scene files currently reference `RunData.gold` — the field was declared in Phase 1 but not yet wired to any UI.

### Anti-Patterns to Avoid

- **Connecting relic effects from CombatScene or DungeonScene:** RelicRegistry owns all relic-signal connections. Scenes must not connect relic lambdas — this prevents double-connection if a scene reloads.
- **Storing RelicData Resources in RunData.relics:** The array stores string IDs only. RelicRegistry.get_relic(id) fetches the Resource at use time. Matches the same pattern as RunData.deck with CardRegistry.
- **Calling deep_duplicate() and then storing the Resource object:** Store only the `.id` string. The duplicate is for safety during the reward display hover; after selection, only the ID enters RunData.deck.
- **Generating shop contents on every visit:** Shop inventory must be generated once per floor (seeded) and cached in ShopScene state variables. Re-rolling on re-entry violates D-S-02.
- **Using await for the credit award popup:** Use `Tween.bind_node(self)` with `tween_callback(label.queue_free)`. The existing `timer.timeout.connect(_on_restart_timer_timeout, CONNECT_ONE_SHOT)` pattern in CombatScene shows how to avoid await. [VERIFIED: combat_scene.gd lines 568-570]
- **Adding a CanvasLayer to the scene tree as a sibling of the root:** The DeckViewerLayer must be a child of the scene root node (Control), not a separate autoload CanvasLayer. It must be freed when the scene is freed.

---

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Seeded procedural selection | Custom hash function | `RandomNumberGenerator.seed = expr` + `randi_range()` | Godot's RNG is deterministic; seeding is the established project pattern (verified in combat_scene.gd, dungeon_scene.gd) |
| Tooltip positioning | Custom tooltip manager | Simple Panel node toggled in `_gui_input` or `mouse_entered` signal | No drag-and-drop in Phase 4; hovering a small icon is sufficient |
| Card pool for rewards | Separate reward-pool file | `CardRegistry.get_all_ids()` (add one helper) | CardRegistry already owns the pool; no separate pool needed in Phase 4 |
| Scene-to-scene data passing | Global variables or signals | `GameState.pending_*` pattern (already used for enemy hand-off) | `GameState.pending_loot_card_id` mirrors `pending_enemy` — one field, consumed-once |
| Animation for award popup | AnimationPlayer or AnimatedSprite | `Tween.bind_node().tween_property()` | Existing project pattern for all animations; AnimationPlayer overhead is unnecessary |

**Key insight:** This phase's complexity is organizational, not algorithmic. Every pattern needed already exists in the codebase — the task is applying them to new surfaces, not inventing new mechanisms.

---

## Runtime State Inventory

> This phase renames a field in RunData. Not a full rename/migration phase, but the field rename has runtime state implications.

| Category | Items Found | Action Required |
|----------|-------------|------------------|
| Stored data | `RunData.gold` field — in-memory only in Phase 4; no mid-run save files persist to disk yet (SaveManager.save_run() stubs exist but Phase 6 wires them) | Code rename only — rename field + all references in one plan |
| Live service config | None — no external services | None |
| OS-registered state | None | None |
| Secrets/env vars | None | None |
| Build artifacts | None — GDScript is interpreted; no compiled artifacts carry the field name | None |

**Note on save compatibility:** Phase 6 will implement the full save/load. Since `populate_from_save()` uses `.get("gold", 0)` with a default, renaming to `credits` and updating the key to `"credits"` in `populate_from_save()` creates a forward-incompatible save schema change. This is acceptable in Phase 4 because no live run save files exist yet (Phase 6 wires the actual save). Phase 6 must note that old `"gold"` keys in any test save files will silently default to 0.

---

## Common Pitfalls

### Pitfall 1: Double-Connecting Relic Signal Lambdas on Scene Reload

**What goes wrong:** DungeonScene reloads on every floor transition (`change_scene_to_file()`). If RelicRegistry connects relic lambdas in `_ready()` without checking for existing connections, each floor transition adds another copy of the lambda. After 3 floors, every Events signal fires 3× for the same relic.

**Why it happens:** `Signal.connect()` in Godot 4 does not deduplicate by default. Connecting the same callable twice results in two calls per emit.

**How to avoid:** RelicRegistry stores all connected Callable references in `_relic_connections: Array[Callable]`. Before connecting, check `Events.<signal>.is_connected(cb)`. On run reset (Phase 6 hook), iterate `_relic_connections` and disconnect each. For Phase 4: connect only once in RelicRegistry._ready(). Since RelicRegistry is an autoload (persists across scenes), _ready() fires exactly once per game launch — double-connection cannot occur.

**Warning signs:** A relic effect fires multiple times per trigger event (e.g., block stacks twice at combat start).

### Pitfall 2: Missing `get_all_ids()` Helper Causes Nil Pool in Shop/Reward

**What goes wrong:** ShopScene and RewardScene need to randomly select from the full card/relic pool. If CardRegistry has no method to return all IDs, the plan either reaches into `_cards` directly (breaks encapsulation) or builds a hardcoded list (brittle).

**Why it happens:** CardRegistry was designed for lookup-by-id, not pool enumeration.

**How to avoid:** Add `get_all_ids() -> Array` to both CardRegistry and RelicRegistry. Implementation: `return _cards.keys()`. This is a one-line method — add it in the credits rename plan.

### Pitfall 3: RewardScene Transition From Wrong Signal Handler

**What goes wrong:** The CONTEXT.md flow is: `Events.combat_ended(true)` → DungeonScene triggers RewardScene transition. But DungeonScene is freed by `change_scene_to_file()` before combat_ended fires (per CR-01 fix already documented in dungeon_scene.gd). DungeonScene._on_combat_ended() has an `is_instance_valid(self)` guard for this.

**Resolution (already decided in CONTEXT.md D-CR-01):** CombatScene's `_on_restart_timer_timeout()` handles the routing. After victory: if room is not boss-on-floor-3, transition to REWARD instead of DUNGEON. DungeonScene does NOT trigger this.

**How to avoid:** In `CombatScene._on_restart_timer_timeout()`, add the `Phase.REWARD` transition path:
```gdscript
# After clearing the room:
if victory:
    if RunData.floor == 3 and GameState.pending_room_type == "boss":
        GameState.transition_to(GameState.Phase.VICTORY, "res://scenes/dungeon/dungeon_scene.tscn")
        return
    # Phase 4: go to reward scene after any non-boss victory
    GameState.pending_reward_from_room_id = GameState.pending_room_id
    GameState.transition_to(GameState.Phase.REWARD, "res://scenes/reward/reward_scene.tscn")
    return
```

**Warning signs:** After winning combat, the game returns to DungeonScene without showing rewards.

### Pitfall 4: Shop Scene Not Clearing Sold State Between Floors

**What goes wrong:** If `_shop_cards` and `_shop_relics` are instance variables initialized in `_ready()`, they correctly regenerate on each ShopScene instantiation (new floor = new scene instance). If somehow the same ShopScene instance persists across floors (e.g., if the scene is made a CanvasLayer overlay rather than a full scene transition), sold flags carry over.

**Why it happens:** Design ambiguity. The locked decision (D-S-01) is full scene transition, which means ShopScene is instantiated fresh each visit — no persistence issue.

**How to avoid:** Ensure ShopScene uses full scene transition (verified: D-S-01). Do not cache ShopScene as a child node.

**Warning signs:** Revisiting the shop after a floor transition shows all items as "[SOLD]" when the player bought nothing.

### Pitfall 5: DeckViewerLayer Blocking Input During CombatScene

**What goes wrong:** The DeckViewerLayer's Backdrop must have `mouse_filter = Control.MOUSE_FILTER_STOP`. If it defaults to `PASS`, clicks fall through to CardUI nodes below, triggering accidental card plays while the deck viewer is open.

**Why it happens:** Godot 4 CanvasLayer does not automatically consume input. Input propagation follows the scene tree, and CanvasLayer items sit above normal nodes but still propagate unless explicitly stopped.

**How to avoid:** Set `Backdrop.mouse_filter = Control.MOUSE_FILTER_STOP` in the .tscn or in code. Also verify that the Escape key handler calls `get_viewport().set_input_as_handled()` after closing the overlay.

**Warning signs:** Cards play themselves when the player clicks inside the deck viewer.

### Pitfall 6: Credits Rename Leaves Stale `"gold"` Key in populate_from_save

**What goes wrong:** `populate_from_save()` uses `data.get("gold", 0)`. After rename to `credits`, loading a save file with a `"gold"` key silently uses default 0 for `credits`, losing the in-run gold amount.

**Why it happens:** Forward-compatibility was designed for new keys, not renames.

**How to avoid:** In the rename plan, update `populate_from_save()` to `data.get("credits", 0)`. For Phase 4 this is safe — no production save files exist yet. Document in Phase 6 notes that any test save files from Phase 3 will lose gold values.

---

## Relic Design (10 Relics — Claude's Discretion)

All 10 relics use the existing status effect system (block, strength, weakness, vulnerability) and the Events signals available in Events.gd. Designed for the 3-floor format and expanding deck.

| ID | Name | Trigger Signal | Effect Type | Effect Value | Description |
|----|------|---------------|-------------|-------------|-------------|
| `iron_plating` | Iron Plating | `combat_started` | `add_block` | 4 | Start each combat with 4 Block. |
| `energy_crystal` | Energy Crystal | `combat_started` | `add_energy` | 1 | Gain +1 Energy at the start of each combat turn (requires CombatScene hook). |
| `serpent_fang` | Serpent Fang | `card_played` | `on_attack_add_weakness` | 1 | The first Attack card played each combat applies 1 Weakness. |
| `berserker_ring` | Berserker Ring | `combat_started` | `add_strength` | 1 | Start each combat with 1 Strength. |
| `thornmail` | Thornmail | `combat_started` | `add_block` | 6 | Start each combat with 6 Block. (Stronger version, higher shop cost.) |
| `lucky_coin` | Lucky Coin | `room_entered` | `add_credits` | 5 | Gain 5 cr whenever you enter any room. |
| `blood_chalice` | Blood Chalice | `combat_started` | `heal_hp` | 3 | Restore 3 HP at the start of each combat. |
| `ancient_tome` | Ancient Tome | `combat_started` | `draw_extra` | 1 | Draw 1 extra card at the start of your first turn each combat. |
| `shadow_cloak` | Shadow Cloak | `combat_started` | `add_block` | 2 | Start each combat with 2 Block. (Cheap — 75 cr shop price.) |
| `whetstone` | Whetstone | `combat_started` | `add_strength` | 2 | Start each combat with 2 Strength. |

**Implementation note for `energy_crystal` and `ancient_tome`:** These require CombatScene to call `RelicRegistry.apply_turn_start_effects(player_entity)` at the top of `_start_player_turn()`, in addition to the combat-start hook. The planner should create this as a separate method in RelicRegistry.

**Implementation note for `lucky_coin`:** Uses `Events.room_entered` signal. The lambda increments `RunData.credits` by 5 on every room_entered emission.

**Implementation note for `serpent_fang`:** Uses `Events.card_played` signal. The lambda checks if the card has a DamageEffect and if this is the first attack card played in the current combat. Requires a `_serpent_fang_triggered: bool` state variable in RelicRegistry, reset on each `combat_started` (i.e., after `room_entered` type=combat). This is the most complex relic — consider implementing it last.

---

## RelicData Resource Structure

```gdscript
# scripts/resources/relic_data.gd
# Source: Derived from scripts/resources/card_data.gd pattern (verified in codebase)
class_name RelicData
extends Resource

@export var id: String = ""
@export var relic_name: String = ""
@export var description: String = ""
@export var art: Texture2D            ## Placeholder: null in Phase 4 (programmer art)
@export var trigger_signal: String = ""   ## Matches Events signal name or "none"
@export var effect_type: String = ""      ## e.g. "add_block", "add_strength", "add_credits"
@export var effect_value: int = 0
@export var placeholder_color: Color = Color(0.533, 0.533, 0.533, 1)  ## For ColorRect icon
```

**Note on `placeholder_color`:** Since Phase 4 uses programmer art (no pixel art until Phase 8), each relic gets a distinct color for its 32×32px ColorRect icon. This makes relics visually distinguishable without requiring art assets.

---

## File Map — All New Files in Phase 4

### New GDScript Files

| File | Class/Purpose |
|------|--------------|
| `scripts/resources/relic_data.gd` | `RelicData` Resource class |
| `scripts/autoloads/RelicRegistry.gd` | 7th autoload — relic lookup + passive connections |
| `scenes/reward/reward_scene.gd` | RewardScene controller |
| `scenes/shop/shop_scene.gd` | ShopScene controller |

### New Scene Files

| File | Purpose |
|------|---------|
| `scenes/reward/reward_scene.tscn` | Post-combat card pick UI |
| `scenes/shop/shop_scene.tscn` | Purchase UI |

### New Data Files (10 relic .tres, up to 8+ card .tres)

| File | Content |
|------|---------|
| `data/relics/iron_plating.tres` through `data/relics/whetstone.tres` | 10 relic Resources |
| `data/cards/` — additional card .tres files | To expand CardRegistry pool beyond strike/defend for meaningful reward choices |

### Modified Files

| File | Change |
|------|--------|
| `scripts/autoloads/RunData.gd` | `gold` → `credits` rename; update `reset_for_new_run()` and `populate_from_save()` |
| `scripts/autoloads/CardRegistry.gd` | Add `get_all_ids() -> Array` helper |
| `project.godot` | Register RelicRegistry as 7th autoload |
| `scenes/combat/combat_scene.gd` | Add credit award on victory; call `RelicRegistry.apply_combat_start_effects()`; add CreditsLabel + DeckViewerLayer + RelicRow to HUD; update `_on_restart_timer_timeout()` to route to REWARD |
| `scenes/dungeon/dungeon_scene.gd` | Add shop room handling in `_handle_room_entry()`; add floor loot flag in `_assign_enemy_ids()`; add CreditsLabel + DeckViewerLayer + RelicRow to HUD; set `GameState.pending_loot_card_id` before RewardScene transition |

### New GameState Fields

| Field | Type | Purpose |
|-------|------|---------|
| `pending_loot_card_id: String` | String | Bonus floor loot card ID passed from DungeonScene to RewardScene; consumed-once pattern |

---

## Integration Points with Phase 3

### CombatScene._on_restart_timer_timeout() — Credit Award + REWARD Routing

Current behavior (Phase 3): returns to DUNGEON always after victory. Phase 4 change:
1. Award credits: `RunData.credits += rng.randi_range(15, 40)` before routing
2. Show credit popup animation (Tween, no await)
3. After non-boss victory: route to `Phase.REWARD` instead of `Phase.DUNGEON`
4. Set `GameState.pending_loot_card_id` if the cleared room had `floor_loot == true`

### DungeonScene._handle_room_entry() — Shop Case

Current behavior (Phase 3 stub): `"shop", "rest": pass`. Phase 4 change:
```gdscript
"shop":
    _can_move = false
    GameState.transition_to(GameState.Phase.SHOP, "res://scenes/shop/shop_scene.tscn")
```

### DungeonScene._assign_enemy_ids() — Floor Loot Flag

Extended to add `room["floor_loot"]` and `room["loot_card_id"]` for 30% of combat rooms.

### RelicRegistry._connect_active_relics() — Called After run reset

When Phase 6 adds run reset (permadeath), RelicRegistry must disconnect old lambdas and reconnect for the new run's relics. For Phase 4: RelicRegistry._ready() connects once at boot; no run reset occurs within a play session. Phase 6 will add the reset hook.

---

## Implementation Order and Dependencies

```
Wave 0 — Test infrastructure (before any feature code)
  test/unit/test_relic_registry.gd — RelicData load, get_relic(), apply_combat_start_effects()
  test/unit/test_economy.gd        — credit award, deduction, min-deck guard logic

Wave 1 — Data Layer (no scene dependencies)
  [P1] Credits rename: RunData.gold → RunData.credits (atomic)
       + Add get_all_ids() to CardRegistry
       + Register RelicRegistry in project.godot
  [P2] RelicData resource script + 10 relic .tres files
  [P3] RelicRegistry autoload: preload + get_relic() + apply_combat_start_effects()
       + Additional card .tres files for meaningful reward pool (at least 6 total)

Wave 2 — Scene Layer (depends on Wave 1)
  [P4] RewardScene: reward_scene.tscn + reward_scene.gd
       + CombatScene routing to REWARD in _on_restart_timer_timeout()
       + DungeonScene floor loot flag in _assign_enemy_ids()
  [P5] ShopScene: shop_scene.tscn + shop_scene.gd
       + DungeonScene shop room handling in _handle_room_entry()

Wave 3 — HUD Layer (depends on Wave 1 + Wave 2)
  [P6] CombatScene HUD: CreditsLabel + credit award popup + RelicRow + DeckViewerLayer
       + RelicRegistry.apply_combat_start_effects() call in _start_combat()
  [P7] DungeonScene HUD: CreditsLabel + RelicRow + DeckViewerLayer

Wave 4 — Human Verification
  [P8] End-to-end run: enemy dies → credit popup → RewardScene → pick card → dungeon
       → shop room → buy relic → relic appears in HUD → deck viewer shows current deck
```

**Dependency rationale:** Wave 1 (data layer) has zero scene dependencies — RelicData and RelicRegistry are pure GDScript Resources and Nodes with no .tscn. Tests in Wave 0 can run against the Wave 1 code in headless GUT mode. Wave 2 scenes need RelicRegistry for relic purchases. Wave 3 HUD changes need RelicRegistry to populate the relic icon row.

---

## Environment Availability

This phase has no external dependencies beyond the existing Godot 4.x project. GUT addon is already installed and configured. No new tools, services, or CLIs are required.

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| GUT addon | All unit tests | Yes | v9.x (addons/gut/ present) | — |
| Godot 4.x | All code | Yes | Project targets 4.4+ (project.godot) | — |
| Existing autoloads | All new code | Yes | Phases 1-3 delivered Events, GameState, RunData, CardRegistry | — |

---

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | GUT v9.x for Godot 4 |
| Config file | `.gutconfig.json` (present — `res://test/unit/`, prefix `test_`, suffix `.gd`) |
| Quick run command | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_relic_registry.gd` |
| Full suite command | `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://test/unit/` |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| ECON-01 | Enemy death awards 15–40 credits to RunData.credits | unit | Full suite | Wave 0 |
| ECON-02 | Shop deducts correct credit amount on purchase | unit | Full suite | Wave 0 |
| ECON-03 | Card removal deducts 50 cr; deck shrinks by 1; min deck guard | unit | Full suite | Wave 0 |
| RELI-01 | RelicData loads from .tres; apply_combat_start_effects() adds block | unit | Full suite | Wave 0 |
| RELI-02 | All 10 relic .tres files load without error; unique IDs | unit | Full suite | Wave 0 |
| RELI-03 | RelicRow populated from RunData.relics | manual | Human verify run | — |
| CARD-03 | Card selection calls deep_duplicate(); RunData.deck grows by 1 | unit | Full suite | Wave 0 |
| CARD-04 | 30% floor loot: pending_loot_card_id set when room has floor_loot=true | unit | Full suite | Wave 0 |
| UI-04 | Deck viewer lists correct cards from RunData.deck | manual | Human verify run | — |

### Sampling Rate

- **Per task commit:** `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_relic_registry.gd` (or relevant test file)
- **Per wave merge:** `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://test/unit/`
- **Phase gate:** Full suite green before `/gsd-verify-work`

### Wave 0 Gaps

- [ ] `test/unit/test_relic_registry.gd` — covers RELI-01, RELI-02, CARD-03 (deep_duplicate path)
- [ ] `test/unit/test_economy.gd` — covers ECON-01, ECON-02, ECON-03, CARD-04

*(Existing tests: test_card_data.gd already covers deep_duplicate() contract — no gap there. New tests cover relic-specific and economy-specific behaviors.)*

---

## Security Domain

> `security_enforcement` not set to false in config.json — section required.

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | No | No auth in game |
| V3 Session Management | No | No sessions — local single-player |
| V4 Access Control | No | No multi-user |
| V5 Input Validation | Minimal | Shop purchase: validate `RunData.credits >= price` before deduction; `RunData.deck.size() > 2` before card removal |
| V6 Cryptography | No | No crypto — local save files, not networked |

| Pattern | STRIDE | Mitigation |
|---------|--------|-----------|
| Negative credit balance from shop purchase | Tampering | Guard: `if RunData.credits < price: show_error(); return` before any deduction |
| Deck underflow (remove all cards) | Tampering | Guard: `if RunData.deck.size() <= 2: show_error(); return` |
| Null RelicData from malformed .tres | Information Disclosure | Null-check on `RelicRegistry.get_relic(id)` before applying effects; push_warning on null |
| Invalid card ID in CardRegistry pool | Tampering | `CardRegistry.get_card(id)` returns null; null-check before deep_duplicate() |

---

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | CombatScene._on_restart_timer_timeout() is the correct place to route to RewardScene (not DungeonScene._on_combat_ended) | Integration Points | If wrong: RewardScene never shown because DungeonScene is freed before combat_ended signal fires — but this is already established by CR-01 fix in Phase 3 |
| A2 | `DirAccess.open("res://data/relics/")` works at runtime for dynamic .tres loading in RelicRegistry._ready() | Standard Stack / RelicRegistry Pattern | If wrong: RelicRegistry must manually list all relic IDs (same as CardRegistry's current explicit preload approach) |
| A3 | Phase 4 needs at least 6 card .tres files (beyond strike + defend) for meaningful 3-card reward pools | Implementation Order | If wrong: reward pool has duplicates every time — acceptable per CONTEXT.md D-CR-02 but poor UX |

**Note on A2:** The current CardRegistry uses explicit `load("res://data/cards/strike.tres")` rather than dynamic directory scan. For consistency, RelicRegistry should also use explicit preloads. The dynamic DirAccess approach requires the `data/relics/` directory to exist before `_ready()` fires. Recommend explicit preloads for Phase 4 (all 10 relics known at authoring time), matching the CardRegistry pattern. [ASSUMED — DirAccess at runtime has not been tested in this project]

---

## Open Questions (RESOLVED)

1. **Where does GameState store `pending_loot_card_id`?**
   - What we know: GameState has `pending_enemy`, `pending_room_id`, `pending_room_type` — all set by DungeonScene before scene transition and consumed-once by the destination scene.
   - What's unclear: Whether to add `pending_loot_card_id: String = ""` to GameState or pass it via RunData (e.g., `RunData.pending_loot_card_id`).
   - Recommendation: Add to GameState — it is transit data (not run-persistent), matching the pattern of `pending_enemy`. Clear to `""` in RewardScene._ready().
   - **RESOLVED (Plan 02):** `var pending_loot_card_id: String = ""` added to GameState.gd alongside `pending_room_type`. Cleared by RewardScene._ready() immediately after reading (consume-once pattern). See Plan 02 Task 2 action.

2. **Energy Crystal relic requires CombatScene to give +1 energy mid-turn: how does RelicRegistry communicate this?**
   - What we know: RelicRegistry.apply_combat_start_effects() is called once in _start_combat(). Energy crystal needs to increase `max_energy` (not just current_energy) for the duration of the run — or increase current_energy at the start of every player turn.
   - What's unclear: Whether the effect is +1 to `max_energy` permanently for the run, or +1 current_energy at each turn start (which requires a new `apply_turn_start_effects()` call in `_start_player_turn()`).
   - Recommendation: Implement as +1 to `player_entity.max_energy` (a field that CombatScene must add to CombatEntity) at combat start. Simpler than per-turn hook. Planner decides the exact CombatEntity field addition.
   - **RESOLVED (Plans 03 + 07):** Implemented via `apply_turn_start_effects()` hook. `energy_crystal` stores `_pending_extra_energy += 1` in `apply_combat_start_effects()`; CombatScene calls `RelicRegistry.apply_turn_start_effects()` at the top of `_start_player_turn()` and adds `relic_bonuses.get("extra_energy", 0)` to `current_energy`. Resets to 0 after first turn (per-combat bonus, not per-turn).

3. **Should RelicRegistry use DirAccess or explicit preloads?**
   - Recommendation from A2: Use explicit preloads (10 calls to `load("res://data/relics/X.tres")`) in `_ready()`. This matches CardRegistry and avoids the DirAccess runtime uncertainty. The planner should list all 10 relic IDs in RelicRegistry._ready().
   - **RESOLVED (Plan 03):** Explicit preloads chosen — 10 individual `_register(load("res://data/relics/<name>.tres"))` calls in `RelicRegistry._ready()`, matching the CardRegistry pattern exactly. DirAccess approach is not used in Phase 4.

---

## Sources

### Primary (HIGH confidence — verified against codebase)
- `scripts/autoloads/RunData.gd` — credits rename scope, `populate_from_save()` pattern
- `scripts/autoloads/CardRegistry.gd` — RelicRegistry mirror pattern confirmed
- `scripts/autoloads/Events.gd` — all available signals: `room_entered`, `combat_ended`, `card_played`, `player_died`, `deck_reshuffled`
- `scripts/autoloads/GameState.gd` — `Phase.SHOP` and `Phase.REWARD` already declared; `pending_*` pattern confirmed
- `scenes/combat/combat_scene.gd` — `_on_restart_timer_timeout()` routing, CombatEntity structure, `_start_combat()` hook points
- `scenes/dungeon/dungeon_scene.gd` — `_handle_room_entry()` stub, `_assign_enemy_ids()` seeded RNG pattern
- `scripts/resources/card_data.gd` — `deep_duplicate()` implementation (calls `duplicate(true)`)
- `data/cards/strike.tres` — .tres format for relic .tres authoring reference
- `.planning/phases/04-economy-and-relics/04-CONTEXT.md` — all locked decisions
- `.planning/phases/04-economy-and-relics/04-UI-SPEC.md` — all UI surface specifications
- `project.godot` — confirmed autoload list (6 autoloads); `Phase.SHOP` and `Phase.REWARD` in enum
- `.gutconfig.json` — test framework configuration confirmed
- `test/unit/test_card_data.gd` — GUT test pattern confirmed for new tests

### Secondary (MEDIUM confidence — from official docs cited in CLAUDE.md)
- Godot 4 `Resource.duplicate(true)` — deep copy semantics confirmed via CLAUDE.md explanation and existing test
- Godot 4 `CanvasLayer` layer property — layer=100 draws above scene content; mouse_filter=STOP blocks input propagation [CITED: Godot Docs via CLAUDE.md references]
- Godot 4 `Signal.connect()` — no automatic deduplication; must store and manage Callable references [CITED: Godot Docs]

---

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — all components verified in existing codebase
- Architecture: HIGH — all patterns derived from existing Phase 1-3 implementations
- Pitfalls: HIGH — identified from existing code comments and workaround documentation in combat_scene.gd and dungeon_scene.gd
- Relic designs: MEDIUM — design choices, not technical facts; planner may adjust values

**Research date:** 2026-05-18
**Valid until:** 2026-07-18 (stable Godot 4.x API; no fast-moving dependencies)
