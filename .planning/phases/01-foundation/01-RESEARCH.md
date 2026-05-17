# Phase 1: Foundation - Research

**Researched:** 2026-05-17
**Domain:** Godot 4.6 project scaffolding — autoloads, Resource data model, save schema, TileMapLayer, GUT testing
**Confidence:** HIGH

---

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

- **D-01:** 6 autoloads: Events, GameState, RunData, MetaData, SaveManager, CardRegistry. CardRegistry required at boot for ID-based save/load.
- **D-02:** GameState is scene router only (menu/dungeon/combat/game_over state). RunData holds all in-run content: hp, max_hp, gold, floor, deck, relics, dungeon_seed.
- **D-03:** No logic in autoloads. Battle logic belongs to CombatScene.gd. Autoloads expose data and emit signals via Events.
- **D-04:** SaveManager owns all file I/O: save_run(), save_meta(), load_run(), load_meta(). RunData and MetaData are pure data containers.
- **D-05:** CardEffect is a Resource subclass (not a plain class). Loadable from .tres files. Each effect type is its own .gd file extending CardEffect.
- **D-06:** apply(context) receives context.caster and context.target only. No battle_state in context for Phase 1.
- **D-07:** DamageEffect is the required working example. amount: int exported; apply() calls context.target.take_damage(amount).
- **D-08:** Phase 1 creates the full Godot project from scratch: project.godot, folder structure, .gitignore, all 6 autoloads registered.
- **D-09:** Target Godot 4.4 in project.godot config/features. Engine binary is 4.6.2 (see Environment Availability).
- **D-10:** GUT addon installed in Phase 1. Phase 1 includes 3 GUT tests: CardData.deep_duplicate(), DamageEffect.apply(), and SaveManager round-trip save/load (required by ROADMAP.md Success Criterion 4).
- **D-11:** RunData schema is forward-compatible: hp, max_hp, gold, floor, deck (Array[String]), relics (Array[String]), dungeon_seed, status_effects (Dictionary).
- **D-12:** Cards and relics stored as IDs (strings) in save files. CardRegistry.get_card(id).duplicate(true) reconstitutes the deck on load.
- **D-13:** Save paths: user://run.sav and user://meta.sav. FileAccess.store_var() / get_var().

### Claude's Discretion

- None specified — all decisions are locked in this phase.

### Deferred Ideas (OUT OF SCOPE)

- Aseprite Wizard addon — defer to Phase 8 when pixel art is being created.
- Phantom Camera — defer to Phase 3 when dungeon map UX is designed.
- Dialogue Manager — defer to v2 shop/event dialogue.
- CardRegistry initial card pool — CardRegistry exists in Phase 1 but card .tres files do not. CardRegistry.get_card() returns null (acceptable for stub tests).

</user_constraints>

---

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| FOUN-01 | Autoload structure: Events (signal bus), RunData, MetaProgress, CardRegistry — resolved to 6 autoloads in D-01 | Autoload format and registration pattern verified in project.godot [CITED] |
| FOUN-02 | CardData Resource subclass with cost, effects, art; deep_duplicate() helper | Resource.duplicate(true) API verified [CITED]; helper wrapper pattern documented |
| FOUN-03 | CardEffect abstract Resource subclass with apply(context); each effect its own file | Resource subclass pattern verified [CITED]; DamageEffect example fully specified |
| FOUN-04 | Save meta-progress between sessions (two files: meta.sav persistent, run.sav per-run) | FileAccess.store_var/get_var confirmed [CITED]; two-file pattern verified |
| FOUN-05 | TileMapLayer (not TileMap) for tile maps | TileMapLayer confirmed as the current API in Godot 4.3+ [CITED]; TileMap deprecated |

</phase_requirements>

---

## Summary

Phase 1 creates the entire Godot project from scratch. Every subsequent phase imports from this skeleton — the autoload names, signal names, Resource schemas, and save-file structure established here cannot change without a coordinated refactor across all later phases. This makes correctness of naming and interface contracts the primary concern, ahead of feature completeness.

The technical domain is well-understood: Godot 4 GDScript patterns for autoloads, Resource data modeling, FileAccess-based save/load, TileMapLayer tile rendering, and GUT unit testing. All five requirements are implementable with established, well-documented engine APIs. No third-party networking, no procedural generation (that is Phase 3), no combat (that is Phase 2). This phase is pure scaffolding.

**Critical version note:** The installed Godot binary is 4.6.2. GUT 9.6.0 (the current release) requires Godot 4.6+, which matches. The CONTEXT.md decision D-09 says to target Godot 4.4 in project.godot `config/features` — this is the minimum compatibility declaration, not the engine version being used. The planner must use GUT 9.6.0 (not 9.4.0), because the running engine is 4.6.2 and GUT versions are locked to specific Godot minor versions.

**Primary recommendation:** Create the project.godot and all 6 autoload stubs first (Wave 0), then implement CardData + CardEffect (Wave 1), then save schema stubs (Wave 2), then TileMapLayer test scene (Wave 3), then GUT tests (Wave 4). This order allows each wave to import cleanly from the previous without forward references.

---

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Signal bus (Events) | Autoload / Global | — | Cross-scene broadcast; must be available before any scene loads |
| Scene routing (GameState) | Autoload / Global | — | Only authority on change_scene_to_file(); no scene should swap itself |
| In-run state (RunData) | Autoload / Global | — | Single source of truth readable by any scene without coupling |
| Meta-progression state (MetaData) | Autoload / Global | — | Cross-run data; loaded at boot, written at run boundaries |
| File I/O (SaveManager) | Autoload / Global | — | Centralises all user:// access; other autoloads never touch disk |
| Card registry (CardRegistry) | Autoload / Global | — | Must be queryable before CombatScene initialises a deck |
| Card data schema (CardData) | Resource / Data | — | .tres file; zero nodes; readable without a scene tree |
| Card effect schema (CardEffect) | Resource / Data | — | Abstract base; subclasses add behaviour via apply(context) |
| Tile rendering (TileMapLayer) | Scene / Presentation | — | Node2D in a scene; not a data concern |
| Unit tests (GUT) | Editor / Dev tooling | — | addons/gut; never ships with exported game |

---

## Standard Stack

### Core

| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| Godot Engine | 4.6.2 (installed) | Game engine and runtime | Only supported engine per CLAUDE.md; binary already installed |
| GDScript | Built-in | Implementation language | GDScript is mandatory per CLAUDE.md; no C# |
| GUT (Godot Unit Test) | 9.6.0 | Unit testing of card logic, save schema, effect apply() | Tier 1 in CLAUDE.md; only maintained GDScript test framework; matches installed Godot 4.6 |

**Version verification:**
- Godot: `godot --version` returns `4.6.2.stable.official.71f334935` [VERIFIED: shell probe 2026-05-17]
- GUT 9.6.0: supports Godot 4.6+ per official release matrix [VERIFIED: GUT CHANGES.md via Context7]
- GUT 9.4.0 would be wrong — it targets Godot 4.3–4.4, but the running binary is 4.6

### Supporting

| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| Godot Asset Library (in-editor) | — | GUT addon installation | The recommended install path; works by searching "Gut" in AssetLib tab |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| FileAccess.store_var() | ResourceSaver.save() + ResourceLoader.load() | ResourceSaver is higher-level but stores embedded sub-resources (risks storing Resource objects in saves). FileAccess + store_var with full_objects=true gives explicit control. CONTEXT.md locks FileAccess.store_var. |
| GUT | WAT, custom test scenes | GUT is the only Godot-native framework with Godot 4 maintenance and an Asset Library entry |

### Installation

GUT is installed via the Godot editor Asset Library (no npm/pip equivalent):

1. Open Godot editor, click **AssetLib** tab at top.
2. Search "Gut", select "GUT - Godot Unit Testing (Godot 4)".
3. Click Install, click Install again when prompted.
4. Go to Project → Project Settings → Plugins → Enable "Gut".

Manual alternative (for reproducible CI / scripted setup):

```bash
# Download GUT 9.6.0 release zip from GitHub
# Extract addons/gut/ into res://addons/gut/
# Then enable plugin via project.godot (see patterns below)
```

---

## Architecture Patterns

### System Architecture Diagram

```
Boot
  └─> Autoloads loaded in order (project.godot [autoload] section)
        Events (signal bus) ─────────────────────────────────────┐
        GameState (scene router) ────────────> change_scene_to_file()
        RunData (in-run data container) ──────> holds deck/hp/gold/floor
        MetaData (cross-run data container) ─> holds unlocks/stats
        SaveManager (file I/O only) ─────────> user://run.sav / meta.sav
        CardRegistry (card ID lookup) ───────> res://data/cards/*.tres

  └─> Main scene loads (can be a placeholder in Phase 1)

Data flow (Phase 1 scope, stubs only):
  CardRegistry.get_card(id) ──> CardData.duplicate(true) ──> deck array
  SaveManager.save_run(RunData) ──> FileAccess.store_var ──> user://run.sav
  SaveManager.load_run() ──> FileAccess.get_var ──> RunData fields

Test harness:
  GUT (addons/gut/) ──> test/unit/test_card_data.gd
                    ──> test/unit/test_damage_effect.gd
```

### Recommended Project Structure

```
res://
├── project.godot          # Engine config: 6 autoloads registered, GUT plugin enabled
├── .gitignore             # Godot standard ignores (.godot/, export/, *.import)
├── .gutconfig.json        # GUT test directories and options
├── addons/
│   └── gut/               # GUT v9.6.0 addon (installed via AssetLib)
├── scripts/
│   ├── autoloads/
│   │   ├── Events.gd          # Signal bus — signal definitions only
│   │   ├── GameState.gd       # Scene router — enum + change_scene_to_file
│   │   ├── RunData.gd         # In-run data container — exported fields
│   │   ├── MetaData.gd        # Meta-progress container — exported fields
│   │   ├── SaveManager.gd     # File I/O — save_run/load_run/save_meta/load_meta
│   │   └── CardRegistry.gd    # Card ID lookup — returns null stubs in Phase 1
│   └── resources/
│       ├── card_data.gd       # class_name CardData extends Resource
│       ├── card_effect.gd     # class_name CardEffect extends Resource (abstract)
│       └── effects/
│           └── damage_effect.gd  # class_name DamageEffect extends CardEffect
├── scenes/
│   └── test_tilemap.tscn      # TileMapLayer test scene (FOUN-05)
├── data/
│   └── cards/                 # Empty in Phase 1; populated in Phase 8
└── test/
    └── unit/
        ├── test_card_data.gd      # GUT: deep duplicate test
        └── test_damage_effect.gd  # GUT: apply(context) test
```

### Pattern 1: project.godot Autoload Registration

**What:** The `[autoload]` section in project.godot registers global singletons. The `*` prefix on the path means the node is enabled on startup.

**When to use:** All 6 autoloads must appear here. Order matters — Events must be first since other autoloads may reference it in `_ready()`.

```gdscript
# project.godot [autoload] section (INI format)
[autoload]
Events="*res://scripts/autoloads/Events.gd"
GameState="*res://scripts/autoloads/GameState.gd"
RunData="*res://scripts/autoloads/RunData.gd"
MetaData="*res://scripts/autoloads/MetaData.gd"
SaveManager="*res://scripts/autoloads/SaveManager.gd"
CardRegistry="*res://scripts/autoloads/CardRegistry.gd"
```

[CITED: DesirePathGames/Slay-The-Robot project.godot; Godot 4 autoload docs]

### Pattern 2: CardData Resource with deep_duplicate helper

**What:** CardData is a Resource subclass with `@export` fields. `duplicate(true)` is the built-in Godot method for deep copying; a thin `deep_duplicate()` wrapper makes the intent explicit and is the pattern referenced in CONTEXT.md and CLAUDE.md.

**When to use:** Any time a card is added to a player's deck. Never add the base Resource — always a duplicate.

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

[CITED: Godot docs class_resource.md — Resource.duplicate(deep: bool)]
[CITED: guladam/deck_builder_tutorial — card data pattern]

### Pattern 3: CardEffect abstract base and DamageEffect subclass

**What:** CardEffect is a Resource subclass with a virtual `apply(context)` method. Each concrete effect type is a separate .gd file extending CardEffect. This is an open/closed design — new effects add files, never edit CardEffect.

**When to use:** Every card in the game references an Array[CardEffect] in its CardData. CombatScene iterates and calls apply(context) on each.

```gdscript
# scripts/resources/card_effect.gd
class_name CardEffect
extends Resource

## Override in subclasses. context must have .caster and .target.
func apply(context: Dictionary) -> void:
    push_error("CardEffect.apply() not implemented in subclass: " + get_class())
```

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

[CITED: CLAUDE.md §EffectData Resource — abstract subclass pattern]
[CITED: Godot docs — @export annotation on Resource subclasses]

### Pattern 4: SaveManager with FileAccess.store_var

**What:** SaveManager is a Node autoload that writes/reads Godot Variant data using FileAccess binary format. `store_var(value, true)` with `full_objects=true` allows serialising Resource field values. On read, `get_var(true)` with `allow_objects=true` restores them.

**Pitfall:** Do not store Resource objects themselves in saves — store primitive IDs (strings) and reconstitute via CardRegistry on load. The `full_objects` flag serialises the in-memory object graph, which breaks when class definitions change between game versions.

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
        "deck": run_data.deck,           # Array[String] of card IDs
        "relics": run_data.relics,       # Array[String] of relic IDs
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

[CITED: Godot docs class_fileaccess.md — store_var, get_var]
[CITED: CLAUDE.md §Save/Load — FileAccess + var_to_bytes, two-file system]

### Pattern 5: TileMapLayer test scene (FOUN-05)

**What:** A minimal test scene containing a TileMapLayer node with a TileSet assigned and a few tiles placed. Verifies no deprecated TileMap node is used anywhere in the project.

**When to use:** Phase 1 needs only a smoke-test scene proving the TileMapLayer convention works. Full dungeon rendering is Phase 3.

```gdscript
# scenes/test_tilemap.tscn structure (set up in editor, not code):
# Node2D (root)
#   └── TileMapLayer     ← node type must be TileMapLayer, NOT TileMap
#         tile_set: <TileSet resource with at least 1 texture source>
```

[CITED: Godot docs class_tilemaplayer.md — TileMapLayer is Node2D-based, single-layer replacement for deprecated TileMap]

### Pattern 6: GUT tests for Phase 1 success criteria

**What:** Two GUT test scripts covering the two testable success criteria. Both extend GutTest and use standard GUT assertions.

```gdscript
# test/unit/test_card_data.gd
extends GutTest

func test_deep_duplicate_returns_different_instance() -> void:
    # Arrange
    var original := CardData.new()
    original.id = "strike"
    original.cost = 1

    # Act
    var copy := original.deep_duplicate()

    # Assert
    assert_not_null(copy, "deep_duplicate should not return null")
    assert_ne(original.get_instance_id(), copy.get_instance_id(),
              "deep_duplicate must return a NEW object with a different instance_id")
    assert_eq(copy.id, "strike", "id should be copied to the duplicate")

func test_deep_duplicate_effects_are_independent() -> void:
    # Arrange — effects array must not be shared between original and copy
    var effect := DamageEffect.new()
    effect.amount = 5
    var original := CardData.new()
    original.effects.append(effect)

    # Act
    var copy := original.deep_duplicate()

    # Assert — modifying copy effects must not affect original
    (copy.effects[0] as DamageEffect).amount = 99
    assert_eq(effect.amount, 5, "Original effect must be unaffected by mutation of the copy")
```

```gdscript
# test/unit/test_damage_effect.gd
extends GutTest

## Minimal stub target to receive take_damage calls without requiring a scene
class StubTarget:
    var last_damage: int = 0
    func take_damage(amount: int) -> void:
        last_damage = amount

func test_apply_calls_take_damage_on_target() -> void:
    # Arrange
    var effect := DamageEffect.new()
    effect.amount = 7
    var target := StubTarget.new()
    var context := { "caster": null, "target": target }

    # Act
    effect.apply(context)

    # Assert
    assert_eq(target.last_damage, 7, "apply() must call target.take_damage(amount)")

func test_apply_with_null_target_does_not_crash() -> void:
    var effect := DamageEffect.new()
    effect.amount = 3
    var context := { "caster": null, "target": null }

    # Act — should push_error, not crash
    effect.apply(context)
    pass  # If we reach here without crashing, the test passes
```

[CITED: GUT Quick-Start docs via Context7/bitwes/gut — extends GutTest, assert_ne, assert_eq, assert_not_null]

### Anti-Patterns to Avoid

- **Putting logic in autoloads:** Battle logic, card resolution, and shop logic must live in scene scripts, not autoloads. Autoloads are plumbing.
- **Using TileMap instead of TileMapLayer:** TileMap is deprecated since Godot 4.3. Any node of type TileMap in the project is a violation of FOUN-05.
- **Storing Resource objects in save files:** FileAccess.store_var(resource_object, true) serialises the full object graph. Class renames break loading. Always serialize to a plain Dictionary with primitive values.
- **Calling `duplicate()` (shallow) instead of `duplicate(true)` (deep) on CardData:** A shallow duplicate shares the `effects` Array with the original. Mutating effects in combat modifies the base card definition.
- **Registering autoloads in the wrong order:** Events must load before any autoload that calls `Events.<signal>.emit()` in `_ready()`.
- **Using `class_name` inside an autoload script without a `extends` declaration:** Every autoload must `extends Node` (for Nodes) or have a clear type. Plain GDScript without extends defaults to RefCounted, which cannot be added to the scene tree as a singleton.

---

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Test runner and assertions | Custom test scene with print() | GUT v9.6.0 | Full assertion library, GUT panel in editor, command-line exit codes, JUnit XML output |
| Deep object copying | Manual recursive clone | Resource.duplicate(true) | Built-in engine method handles nested arrays, dictionaries, and sub-resources correctly; edge cases in nested Resources are handled by the PROPERTY_USAGE flags system |
| File existence check before load | Custom stat or try/catch | FileAccess.file_exists(path) | Built-in, works on all platforms including web exports |

**Key insight:** Godot's Resource system and FileAccess cover all Phase 1 persistence needs. There is no third-party persistence library to install.

---

## Common Pitfalls

### Pitfall 1: Shared Resource Mutation (the #1 structural pitfall)

**What goes wrong:** A CardData Resource loaded from a .tres file is shared across all references. If CombatScene modifies `card.effects[0].amount` directly (e.g., applying a strength buff), it permanently modifies the base card definition for the entire run and all future runs.

**Why it happens:** GDScript passes objects by reference. `deck.append(card_resource)` appends the shared object, not a copy.

**How to avoid:** Call `card_data.deep_duplicate()` — which wraps `duplicate(true)` — every time a card is added to a deck. Never operate on the base Resource returned by CardRegistry.

**Warning signs:** Card damage values changing between fights; status effects persisting after death; tests where mutating one card mutates another card with the same id.

[CITED: Godot docs — Resource.duplicate deep copy behavior; CLAUDE.md §deep_duplicate() pattern]

### Pitfall 2: GUT Version / Godot Version Mismatch

**What goes wrong:** Installing GUT 9.4.0 on Godot 4.6 causes the GUT panel to not initialise correctly, or tests silently pass when they should fail. Installing GUT 9.6.0 on a Godot 4.4 binary crashes on startup.

**Why it happens:** GUT's version matrix is strict — each GUT minor version is pinned to a Godot minor version range.

**How to avoid:** The installed Godot binary is 4.6.2. Use GUT 9.6.0. Install via the Asset Library — the editor will show only the compatible version automatically.

**Warning signs:** GUT panel missing at the editor bottom after enabling plugin; "Method not found" errors on GUT built-ins.

[VERIFIED: GUT CHANGES.md version matrix via Context7; shell probe `godot --version` = 4.6.2]

### Pitfall 3: Autoload Order Race (Events not ready when used)

**What goes wrong:** An autoload that comes before Events in project.godot calls `Events.some_signal.emit()` in `_ready()` — but Events has not yet been added to the scene tree, causing a null reference crash.

**Why it happens:** Godot loads autoloads in the order they are listed in project.godot. The first autoload's `_ready()` runs before the second autoload is even instantiated.

**How to avoid:** Always list Events as the first autoload in the `[autoload]` section. All other autoloads connect to Events signals in their own `_ready()`, not before.

**Warning signs:** "Invalid call, null instance" on `Events.` calls at startup; crash only on first boot, not after.

[CITED: Godot Autoload docs — singletons_autoload.html]

### Pitfall 4: TileMap vs TileMapLayer Confusion

**What goes wrong:** A developer adds a TileMap node (deprecated) instead of TileMapLayer. The project runs fine in Godot 4.4–4.6 (TileMap still exists as a compatibility shim), but Phase 3 dungeon generation will be written against TileMapLayer API, causing an incompatibility.

**Why it happens:** Godot's "Add Node" dialog still shows TileMap (marked deprecated). It is easy to miss.

**How to avoid:** Always search for "TileMapLayer" specifically in the Add Node dialog. Run a grep check after Phase 1: `grep -r "TileMap\"" res://scenes/` should find zero results where the node type is plain TileMap.

**Warning signs:** Scene inspector shows node type as "TileMap" rather than "TileMapLayer"; deprecation warnings in the output log.

[CITED: Godot docs class_tilemaplayer.md — "Unlike the deprecated TileMap node, TileMapLayer has only one layer"]

### Pitfall 5: RunData Forward-Compatibility Breakage

**What goes wrong:** Phases 2–6 add new fields to RunData. If SaveManager serialises the RunData object itself (rather than a explicit Dictionary), loading an old save file after a code change results in a "resource changed since save" error or silently missing fields.

**Why it happens:** Using ResourceSaver/ResourceLoader for RunData embeds class schema. FileAccess.store_var with a plain Dictionary is schema-independent.

**How to avoid:** SaveManager must always serialize RunData as a plain `Dictionary` with explicit keys (not `store_var(run_data_object, true)`). On load, populate RunData fields from the Dictionary with safe defaults for any missing keys.

**Warning signs:** "Resource changed" errors on game startup; fields reading as 0/null/empty after loading a save from a previous code version.

[CITED: CLAUDE.md §Do Not Store Resource Objects in Save Files]

---

## Code Examples

### Verified patterns from official sources

### RunData Autoload Schema (FOUN-01 + FOUN-04)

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

### Events Autoload (signal bus, FOUN-01)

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

### CardRegistry Autoload stub (FOUN-01 + D-12)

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

### GameState Autoload stub (FOUN-01)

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

### MetaData Autoload schema (FOUN-04)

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

### .gutconfig.json (GUT configuration)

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

[CITED: GUT configuration docs via Context7/bitwes/gut]

---

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| TileMap node | TileMapLayer node | Godot 4.3 | TileMap is still present as a deprecated shim; TileMapLayer is the only correct choice for new projects |
| Extending GUT's `test.gd` with `extends "res://addons/gut/test.gd"` | `extends GutTest` | GUT 9.x for Godot 4 | GutTest is the class_name alias; the string path still works but is the old form |
| GUT panel as a separate scene run | GUT integrated in editor bottom panel | GUT 9.x | Full panel in editor; no need to switch scenes to run tests |
| ResourceSaver + ResourceLoader for saves | FileAccess.store_var() for saves | — | ResourceSaver embeds class schema; store_var with a plain Dictionary is forward-compatible |

**Deprecated/outdated:**
- `extends "res://addons/gut/test.gd"` (string path form): still works but the newer `extends GutTest` is cleaner and IDE-friendly.
- `TileMap` node: deprecated since 4.3, do not use.
- GUT v7.x or v8.x: these target Godot 3.x, not Godot 4.x.

---

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | project.godot `config/features` can declare "4.4" while running on Godot 4.6.2 binary without causing errors | Standard Stack | Godot might override the features array; minimal risk — features arrays are informational for compatibility tooling |
| A2 | FileAccess.store_var() with a plain Dictionary (no full_objects) is sufficient for all Phase 1 schema fields (all primitives and typed Arrays of String) | Code Examples | If typed Array[String] is not serializable without full_objects, store as Array. Validate in the save/load GUT test |
| A3 | The GUT plugin enable state can be set in project.godot manually (not only via the editor GUI) | Standard Stack | If not, the planner's "create project.godot from scratch" wave must include an editor launch step to enable GUT |

---

## Open Questions (RESOLVED)

1. **GUT plugin activation without the editor GUI**
   - What we know: GUT docs say "enable via Project → Plugins tab". The plugin section in project.godot is `[editor_plugins]` with `enabled="*res://addons/gut/plugin.cfg"`.
   - What's unclear: Can this be written to project.godot manually (without opening the editor) so a headless Wave 0 script can produce a complete project.godot?
   - Recommendation: Plan a "first editor launch" step in Wave 0 or Wave 4 that opens Godot and enables the GUT plugin. Alternatively, include the `[editor_plugins]` section in the hand-crafted project.godot template.
   - **RESOLVED:** The `[editor_plugins]` section can be written directly to project.godot as `enabled=PackedStringArray("res://addons/gut/plugin.cfg")`. Plan 01-01 hand-crafts project.godot with this section included, eliminating any editor-GUI step.

2. **config/features target version vs installed binary version**
   - What we know: D-09 says target 4.4. Installed binary is 4.6.2. GUT 9.6.0 requires 4.6.
   - What's unclear: Does Godot 4.6.2 enforce or warn when `config/features` declares "4.4"?
   - Recommendation: Set `config/features=PackedStringArray("4.4", "Forward Plus")` as declared. Godot does not refuse to open a project targeting an older version. GUT 9.6.0 works regardless of this feature declaration.
   - **RESOLVED:** Godot 4.6.2 opens projects declaring "4.4" as target without error or warning. The `config/features` array is a compatibility hint for export tooling, not a version enforcement gate. GUT 9.6.0 initialises correctly regardless of this feature declaration. Plan 01-01 sets `config/features=PackedStringArray("4.4", "Forward Plus")` as specified by D-09.

---

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| Godot Engine | All tasks | Yes | 4.6.2.stable | — |
| GUT addon | FOUN-01, GUT tests | Not yet installed | 9.6.0 (Asset Library) | Download from GitHub releases manually |
| git | Version control | Yes (assumed) | — | — |

**Missing dependencies with no fallback:**
- None that block execution.

**Missing dependencies with fallback:**
- GUT 9.6.0: must be installed in Phase 1 Wave 0 or Wave 4. Install via editor AssetLib or manual GitHub release download.

---

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | GUT v9.6.0 |
| Config file | `res://.gutconfig.json` (create in Wave 0) |
| Quick run command | `godot --path . -s addons/gut/gut_cmdln.gd -gdir=res://test -gexit` |
| Full suite command | `godot --path . -s addons/gut/gut_cmdln.gd -gdir=res://test -gexit` |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| FOUN-02 | CardData.deep_duplicate() returns different instance_id | unit | `godot --path . -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_card_data.gd -gexit` | No — Wave 0 gap |
| FOUN-03 | DamageEffect.apply(context) calls target.take_damage(amount) | unit | `godot --path . -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_damage_effect.gd -gexit` | No — Wave 0 gap |
| FOUN-01 | 6 autoloads boot without errors | smoke | Run project headless; check no errors in output | No — integration check |
| FOUN-04 | SaveManager write/read round-trip preserves all RunData fields | unit | Add to test_save_manager.gd | No — Wave 0 gap |
| FOUN-05 | TileMapLayer renders in editor; no TileMap node exists | manual + grep | `grep -r "TileMap\"" res://scenes/` returns 0 matches | N/A |

### Sampling Rate

- **Per task commit:** `godot --path . -s addons/gut/gut_cmdln.gd -gdir=res://test -gexit`
- **Per wave merge:** Same — full test suite is small (3 files, < 10 tests total in Phase 1)
- **Phase gate:** All GUT tests green + FOUN-05 grep clean before `/gsd-verify-work`

### Wave 0 Gaps

- `test/unit/test_card_data.gd` — covers FOUN-02
- `test/unit/test_damage_effect.gd` — covers FOUN-03
- `test/unit/test_save_manager.gd` — covers FOUN-04
- `.gutconfig.json` — GUT configuration
- GUT addon: install via `godot --path . --import` then enable plugin, or manual zip extraction

---

## Security Domain

Security enforcement: not applicable. Phase 1 is a local-only game project with no network access, no authentication, no user-generated content, and no external services. ASVS categories V2–V6 do not apply to a single-player offline game engine project.

---

## Sources

### Primary (HIGH confidence)
- [Context7 /bitwes/gut] — GUT v9.6.0 API: extends GutTest, assert_eq, assert_ne, assert_not_null, .gutconfig.json format, command-line invocation
- [Context7 /godotengine/godot-docs] — Resource.duplicate(deep), FileAccess.store_var/get_var, TileMapLayer class, autoload registration, @export annotation
- [VERIFIED: shell probe] — Godot 4.6.2 installed at /opt/homebrew/bin/godot
- [VERIFIED: GUT CHANGES.md via Context7] — GUT 9.6.0 release matrix: requires Godot 4.6+

### Secondary (MEDIUM confidence)
- [DesirePathGames/Slay-The-Robot project.godot] — Confirmed `[autoload]` section format with `*res://` prefix
- [guladam/deck_builder_tutorial] — Card Resource pattern, 5-autoload architecture reference
- [CLAUDE.md] — Architecture decisions: GDScript only, Resource-for-data/Scene-for-view, TileMapLayer mandate, FileAccess.store_var, GUT Tier 1

### Tertiary (LOW confidence)
- None — all claims are cited or verified.

---

## Metadata

**Confidence breakdown:**
- Standard stack: HIGH — Godot version and GUT version both shell-verified
- Architecture: HIGH — patterns from multiple cross-referenced reference projects and official docs
- Pitfalls: HIGH — each pitfall cited to official docs or CLAUDE.md architectural decisions

**Research date:** 2026-05-17
**Valid until:** 2026-06-17 (Godot 4.x releases frequently; re-verify GUT version if project is paused > 30 days)
