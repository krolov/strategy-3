# STACK.md — Roguelike Deckbuilder (Godot 4)

**Project:** Dream Quest Modern Clone
**Researched:** 2026-05-17
**Engine locked:** Godot 4.x (GDScript 2.0) — not up for debate per PROJECT.md

---

## Engine & Language

**Use Godot 4.6.x (current stable as of May 2026). Target 4.4+ minimum.**

Godot 4.4 released March 2025, 4.5 in September 2025, 4.6 in January 2026. All three are stable and backward-compatible within the 4.x line. Starting on 4.6 gives access to the full modern API without worrying about migration mid-project.

**Language: GDScript 2.0 exclusively. Do not introduce C#.**

GDScript is the correct choice for this project because:
- The `@export` annotation system and `Resource` base class integrate more naturally with GDScript than C#
- All reference roguelike deckbuilder projects in the ecosystem (guladam/deck_builder_tutorial, Slay-The-Robot) are 100% GDScript
- Mixing GDScript and C# in one project creates toolchain friction with no benefit for a solo developer
- GDScript is faster to iterate on for solo/small teams; runtime performance is not a bottleneck for a 2D turn-based card game

**Rendering:** Use the Compatibility renderer (OpenGL 3), not Vulkan Forward+. Pixel art 2D games do not need Vulkan's overhead, and Compatibility gives maximum export target coverage (web export, older hardware) at zero visual cost for this art style.

**Confidence: HIGH** — based on official Godot release notes and community consensus across multiple active projects.

---

## Scene Architecture

### The Core Rule: Resources Hold Data, Scenes Hold Presentation

This is the most important architectural decision in a Godot 4 card game. Violating it causes painful refactors.

| Thing | What it should be | Why |
|---|---|---|
| Card definition (name, cost, effects, art) | `Resource` (.tres file) | Create 30 cards by making 30 .tres files, zero new scenes |
| Card visual (card frame, art, text labels, hover animation) | `Scene` (.tscn) that accepts a CardData resource | One scene instance, swap resource to show any card |
| Enemy definition (HP, intent list, art) | `Resource` (.tres file) | Same pattern as cards |
| Relic definition (name, passive effect, art) | `Resource` (.tres file) | Same pattern |
| Battle arena layout | `Scene` | Contains nodes for hand, enemy slot, status bars |
| Dungeon floor | `Scene` | TileMapLayer + room/corridor data |
| Main menu, game over screen | Scenes | Pure UI, no complex data |

### Recommended Folder Structure

```
res://
├── addons/              # Third-party addons installed here
├── assets/
│   ├── audio/
│   │   ├── music/
│   │   └── sfx/
│   ├── fonts/
│   └── sprites/
│       ├── cards/
│       ├── characters/
│       ├── enemies/
│       ├── relics/
│       ├── ui/
│       └── dungeon/
├── data/                # All .tres resource files (pure data, no nodes)
│   ├── cards/
│   ├── enemies/
│   ├── relics/
│   └── runs/            # RunData resource saved here mid-run
├── scenes/
│   ├── battle/
│   │   ├── battle.tscn
│   │   ├── card_ui.tscn
│   │   ├── hand.tscn
│   │   ├── enemy_display.tscn
│   │   └── status_effect_icon.tscn
│   ├── dungeon/
│   │   ├── dungeon_map.tscn
│   │   └── room_icon.tscn
│   ├── menus/
│   │   ├── main_menu.tscn
│   │   ├── card_reward.tscn
│   │   ├── shop.tscn
│   │   └── game_over.tscn
│   └── shared/
│       └── tooltip.tscn
├── scripts/
│   ├── autoloads/
│   │   ├── Events.gd      # Global signal bus — signals only, no state
│   │   ├── RunState.gd    # Current run's live data (deck, HP, gold, floor)
│   │   └── MetaProgress.gd # Persistent unlocks between runs
│   ├── resources/
│   │   ├── card_data.gd
│   │   ├── effect_data.gd
│   │   ├── enemy_data.gd
│   │   └── relic_data.gd
│   ├── battle/
│   ├── dungeon/
│   └── ui/
└── project.godot
```

### Autoload Singletons (Three Only)

Keep autoloads minimal. Three is the right number for this scope.

**`Events.gd`** — signal bus only. Contains signal declarations, no state, no logic. Any node emits to it; any node connects to it. This is how cross-tree communication happens without tight coupling. Disconnect signals in `_exit_tree()` to prevent leaks.

**`RunState.gd`** — live run data. Holds the current deck array, player HP, gold, current floor, run seed, collected relics. Does NOT persist to disk itself — it is the in-memory source of truth for the active run. Saved to disk on demand by MetaProgress or on quit.

**`MetaProgress.gd`** — persistent state between runs. Holds unlocked cards, unlocked relics, permanent buffs, total run count, best floor reached. Reads/writes from `user://meta.sav` using `FileAccess`.

**Confidence: HIGH** — this three-autoload pattern is used directly in guladam/deck_builder_tutorial and matches GDQuest's documented event bus pattern.

---

## Card System Patterns

### CardData Resource

```gdscript
# scripts/resources/card_data.gd
class_name CardData
extends Resource

@export var card_name: String = ""
@export var cost: int = 1
@export var description: String = ""
@export var art: Texture2D
@export var card_type: CardType = CardType.ATTACK
@export var effects: Array[EffectData] = []
@export var exhaust: bool = false  # removed from deck after play

enum CardType { ATTACK, SKILL, POWER }
```

Create a `.tres` file per card in `res://data/cards/`. No code changes needed to add new cards. The art, cost, description, and effects are all configured in the Inspector.

### EffectData Resource (Composable Effects)

```gdscript
# scripts/resources/effect_data.gd
class_name EffectData
extends Resource

@export var effect_type: EffectType
@export var value: int = 0
@export var target: EffectTarget = EffectTarget.ENEMY

enum EffectType { DEAL_DAMAGE, GAIN_BLOCK, DRAW_CARDS, APPLY_STATUS, HEAL }
enum EffectTarget { ENEMY, SELF, ALL_ENEMIES }
```

A card's `effects` array can contain multiple EffectData instances. "Strike" is `[EffectData(DEAL_DAMAGE, 6)]`. "Defend" is `[EffectData(GAIN_BLOCK, 5)]`. "Whirlwind" is `[EffectData(DEAL_DAMAGE, 5, ALL_ENEMIES)]`. No new code, just new data combinations.

### CardUI Scene

```gdscript
# scenes/battle/card_ui.gd
class_name CardUI
extends Control

@export var card_data: CardData:
    set(value):
        card_data = value
        if not is_node_ready():
            await ready
        _refresh_display()

func _refresh_display() -> void:
    $ArtTexture.texture = card_data.art
    $NameLabel.text = card_data.card_name
    $CostLabel.text = str(card_data.cost)
    $DescriptionLabel.text = card_data.description
```

The setter pattern with `await ready` guard is critical — it handles cards assigned before the node enters the tree (e.g., during scene instantiation).

### Deck, Hand, and Discard

These are plain `Array[CardData]` managed by `RunState`:

```gdscript
# scripts/autoloads/RunState.gd
var draw_pile: Array[CardData] = []
var hand: Array[CardData] = []
var discard_pile: Array[CardData] = []
var exhaust_pile: Array[CardData] = []

func draw_cards(count: int) -> void:
    for i in range(count):
        if draw_pile.is_empty():
            _reshuffle_discard()
        if draw_pile.is_empty():
            return  # no cards left
        var card = draw_pile.pick_random()
        draw_pile.erase(card)
        hand.append(card)
        Events.card_drawn.emit(card)

func _reshuffle_discard() -> void:
    draw_pile = discard_pile.duplicate()
    discard_pile.clear()
    draw_pile.shuffle()
```

The Hand node in the battle scene listens to `Events.card_drawn` and spawns a `CardUI` instance per card. It does not own the card data logic — it only renders what RunState holds.

### Battle State Machine

Use an enum-based state machine in the BattleManager node. Three states cover the entire turn loop:

```gdscript
enum BattleState { PLAYER_TURN, ENEMY_TURN, ANIMATING }
var state: BattleState = BattleState.PLAYER_TURN
```

`ANIMATING` blocks input while card play animations, damage numbers, and enemy attack animations resolve. Transition: `PLAYER_TURN -> ANIMATING -> PLAYER_TURN` (after card plays), `PLAYER_TURN -> ANIMATING -> ENEMY_TURN -> ANIMATING -> PLAYER_TURN` (after End Turn).

This is simpler than a full node-based state machine for a two-participant turn-based game. Add a node-based FSM only if enemy AI becomes complex (multiple enemy types with non-trivial behavior trees).

**Confidence: HIGH** — pattern confirmed by guladam tutorial project, slashskill.com deckbuilder guide, and forum discussion on turn-based state management.

---

## Dungeon Generation

**Use hand-rolled GDScript BSP. Do not use a procedural generation addon.**

BSP dungeon generation in Godot 4 fits in under 150 lines of GDScript and is a solved problem with multiple verified tutorials. Adding an addon dependency for something this self-contained is unnecessary overhead.

### Implementation Approach

1. A `BSPBranch` data class (plain `Object` or inner class) holds `position: Vector2i`, `size: Vector2i`, and left/right child references
2. The generator recursively splits the root branch until minimum room size is reached
3. Leaf branches become rooms; corridors connect adjacent rooms via L-shaped paths
4. Paint the result onto a `TileMapLayer` node: fill all cells with wall tile, then carve floor tiles per room + corridor

### TileMapLayer (Not TileMap)

`TileMap` is deprecated as of Godot 4.3. Use `TileMapLayer` exclusively. Each logical layer (floor, walls, decorations, above-player-objects) is a separate `TileMapLayer` node in the scene tree. This is now the correct Godot 4 API.

### Dungeon Map Navigation (Dream Quest Style)

The dungeon in this project is a navigable map (player chooses paths between rooms), not a free-movement top-down level. The BSP generates rooms; the map view shows rooms as nodes connected by edges. Implement the map view as a `GraphEdit`-like custom `Control` scene or a simple `Node2D` with `Line2D` connectors between room icon positions.

Generate room types (combat, shop, treasure, elite, rest site) after BSP layout by assigning weights per floor depth. Floor 1: 60% combat, 10% elite, 10% shop, 10% treasure, 10% rest.

**Confidence: HIGH for BSP algorithm** — multiple Godot 4 specific tutorials exist with working code. MEDIUM for map navigation UX — Dream Quest style path selection is less documented; custom implementation required.

---

## Save/Load (Meta-Progression)

### Two Distinct Save Concerns

| Save Type | What | When | Where |
|---|---|---|---|
| Run state | Current deck, HP, gold, floor, relics, dungeon seed | On quit mid-run, every floor transition | `user://run_state.sav` |
| Meta progression | Unlocked cards/relics, permanent buffs, stats | After every run ends (win or death) | `user://meta.sav` |

### Recommended Approach: FileAccess + var_to_bytes

Use `FileAccess.store_var()` / `get_var()` (backed by `var_to_bytes`). This handles Godot-native types (arrays, dictionaries, Vector2, etc.) without manual serialization. Avoid JSON for save data — it does not natively support Godot types and requires extra conversion code.

```gdscript
# Saving meta progress
func save_meta() -> void:
    var file := FileAccess.open("user://meta.sav", FileAccess.WRITE)
    var data := {
        "unlocked_card_ids": _get_unlocked_card_ids(),
        "unlocked_relic_ids": _get_unlocked_relic_ids(),
        "permanent_buffs": permanent_buffs.duplicate(),
        "total_runs": total_runs,
        "best_floor": best_floor,
    }
    file.store_var(data)

func load_meta() -> void:
    if not FileAccess.file_exists("user://meta.sav"):
        return
    var file := FileAccess.open("user://meta.sav", FileAccess.READ)
    var data: Dictionary = file.get_var()
    # populate MetaProgress fields from data dict
```

Store card/relic identifiers (string IDs or resource paths), not resource objects themselves. On load, look up `CardData` resources by ID from a master registry. This avoids Godot's resource object serialization pitfalls.

### Card Registry Pattern

```gdscript
# scripts/autoloads/CardRegistry.gd (fourth autoload, small and focused)
var _cards: Dictionary = {}  # id -> CardData

func _ready() -> void:
    # Load all card resources at startup
    var dir := DirAccess.open("res://data/cards/")
    for file_name in dir.get_files():
        if file_name.ends_with(".tres"):
            var card: CardData = load("res://data/cards/" + file_name)
            _cards[card.card_name] = card  # or use a dedicated id field

func get_card(id: String) -> CardData:
    return _cards.get(id)
```

**Confidence: HIGH** — GDQuest officially recommends `FileAccess.store_var()` for game save data. Card registry pattern is standard across Godot RPG/card game projects.

---

## Recommended Addons/Plugins

All addons are optional enhancements. The core game can ship without any of them.

### Tier 1 — Strongly Recommended

| Addon | Version / Compatibility | Purpose | Why |
|---|---|---|---|
| **GUT** (Godot Unit Test) | v9.x for Godot 4.x | Unit testing card logic, BSP generator, state machine | Card effect resolution is pure logic with no UI dependencies — ideal for unit tests. Catches regressions when adding cards. Install from Asset Library: `GUT - Godot Unit Testing (Godot 4)`. |
| **Aseprite Wizard** (viniciusgerevini) | Godot 4.x compatible | Auto-import Aseprite animations into AnimationPlayer/AnimatedSprite2D | Since art is created in Aseprite, this eliminates manual sprite sheet management. Only active during development; animations persist after removal. |

### Tier 2 — Situationally Useful

| Addon | Version / Compatibility | Purpose | Why / When |
|---|---|---|---|
| **Phantom Camera** | Requires Godot 4.3+; recent releases require 4.4+ | Smooth Camera2D behaviors for dungeon map panning | Only worthwhile if the dungeon map is large enough to require panning. For Dream Quest's compact map view, the built-in Camera2D with tweens is sufficient. |
| **Dialogue Manager** (nathanhoad) | Godot 4.6+ | NPC/shop dialogue, pre-battle flavor text | Overkill for v1 with minimal dialogue. Add if the shop or story events need branching conversation. |

### Tier 3 — Do Not Install for This Project

| Addon | Why Not |
|---|---|
| **Slay-The-Robot framework** | Full roguelike deckbuilder framework that makes assumptions about your entire game structure. At 20-30 cards and one class, the framework's complexity exceeds the project's needs; you'd spend more time fighting its conventions than building your game. |
| **db0/godot-card-game-framework** | Built for Godot 3, not Godot 4. The Godot 4 port (issue #178) was never completed. Do not use. |
| **Beehave** (behavior trees) | Enemy AI for a 3-floor game with simple enemies does not need a full behavior tree system. A plain state machine or a direct `choose_intent()` function per enemy type is sufficient. |
| **Dialogic** | Heavier than Dialogue Manager, designed for visual novels. Unnecessary for brief shop text and run events. |

**Confidence: HIGH for Tier 1** — GUT is the established Godot 4 testing solution (Asset Library, bitwes/Gut, v9.x for Godot 4). Aseprite Wizard is the standard Aseprite workflow tool. **MEDIUM for Tier 2** — these are valuable but not essential for v1 scope. **HIGH for Tier 3 exclusions** — db0 framework Godot 4 incompatibility is documented in the repo's own issues.

---

## What NOT To Use

### Do Not Use C#
Confirmed above. GDScript-only project. Mixing creates serialization complexity, reduces toolchain simplicity, and provides no performance benefit for this game type.

### Do Not Use TileMap (deprecated)
`TileMap` is deprecated since Godot 4.3. All tile work uses `TileMapLayer`. Old tutorials showing `TileMap` APIs are obsolete. The `set_cell()`, `get_cell_source_id()` etc. methods are on `TileMapLayer` now.

### Do Not Model Cards as Scenes
Cards defined as scenes (one `.tscn` per card type) leads to 30 scenes for 30 cards, with per-scene inheritance chains that break when the base card scene changes. Cards are data, not scenes. Use `.tres` Resources.

### Do Not Store Resource Objects in Save Files
Do not call `ResourceSaver.save()` on a RunState resource object containing nested CardData resources. Godot's resource serialization embeds resource paths, which breaks if files move. Save IDs and reconstruct from the registry on load.

### Do Not Use `await` on Long-Lived Signals in Freed Nodes
If a `CardUI` node awaits a signal from the `Events` bus and gets freed before the signal fires, Godot emits a "resume after free" error and leaks. Pattern: use `is_instance_valid(self)` checks, or prefer connecting signals in `_ready()` / disconnecting in `_exit_tree()` rather than chaining `await`.

### Do Not Over-Engineer the Enemy AI
Dream Quest enemies telegraph their next action (attack/defend/buff). Implement this as a simple `Array[EnemyIntent]` on the `EnemyData` resource — a sequence of intents the enemy cycles through. No behavior tree, no decision scoring. This covers 95% of roguelike enemy patterns.

### Do Not Add Multiplayer Architecture
No networking, no lobby, no steam integration. Any online-adjacent code (leaderboards, cloud saves) is explicitly out of scope per PROJECT.md. Do not add GodotSteam addon.

### Do Not Use Godot's Built-In Random Without Seeding
`randf()`, `randi()`, etc. draw from a global unseed RNG. For reproducible runs (seed sharing, debugging), use `RandomNumberGenerator` with an explicit seed stored in RunState. Pass the RNG instance to dungeon generation and enemy intent selection.

**Confidence: HIGH** — all exclusions are based on documented deprecations, known framework incompatibilities, or patterns verified in active Godot 4 projects.

---

## Confidence Levels

| Area | Confidence | Basis |
|---|---|---|
| Engine version (4.6, target 4.4+) | HIGH | Official Godot release notes, confirmed stable |
| GDScript-only | HIGH | Community consensus, reference projects, official best practices |
| Resource-for-data / Scene-for-view split | HIGH | Used in all reference Godot 4 card game projects |
| Three-autoload architecture (Events, RunState, MetaProgress) | HIGH | Directly derived from guladam/deck_builder_tutorial and GDQuest patterns |
| TileMapLayer (not TileMap) | HIGH | Official deprecation notice in Godot 4.3 docs |
| BSP dungeon in pure GDScript | HIGH | Multiple working implementations published, confirmed <150 LOC |
| FileAccess.store_var() for save | HIGH | GDQuest official recommendation |
| GUT addon for testing | HIGH | Official Asset Library, maintained for Godot 4 (v9.x) |
| Aseprite Wizard addon | HIGH | Active repository, Godot 4 compatible |
| Enum state machine for battle | HIGH | Confirmed in forum discussions and tutorials for this exact use case |
| Dungeon map navigation (Dream Quest path selection) | MEDIUM | Custom implementation required; no drop-in addon; approach is clear but detail is design work |
| Phantom Camera usefulness | MEDIUM | Depends on final dungeon map UX design — may not be needed |
| Enemy intent system design | MEDIUM | Pattern is common in the genre but specific implementation details are design decisions, not researched conventions |

---

## Sources

- [guladam/deck_builder_tutorial — Godot 4 roguelike deckbuilder reference project](https://github.com/guladam/deck_builder_tutorial)
- [DesirePathGames/Slay-The-Robot — Godot 4.4 deckbuilder framework](https://github.com/DesirePathGames/Slay-The-Robot)
- [GDQuest — Saving and Loading Games in Godot 4 (with resources)](https://www.gdquest.com/library/save_game_godot4/)
- [GDQuest — Event Bus Singleton pattern](https://www.gdquest.com/tutorial/godot/design-patterns/event-bus-singleton/)
- [GDQuest — Save/Load Cheat Sheet](https://www.gdquest.com/library/cheatsheet_save_systems/)
- [Godot Docs — TileMap deprecated, TileMapLayer replacement](https://docs.godotengine.org/en/stable/classes/class_tilemap.html)
- [Godot Docs — Singletons (Autoload)](https://docs.godotengine.org/en/latest/tutorials/scripting/singletons_autoload.html)
- [Godot Docs — Project Organization best practices](https://docs.godotengine.org/en/stable/tutorials/best_practices/project_organization.html)
- [Procedural Dungeon Generation in Godot 4: BSP Trees, Rooms, and Corridors](https://www.slashskill.com/procedural-dungeon-generation-in-godot-4-bsp-trees-rooms-and-corridors/)
- [How to Build a Card Game in Godot 4: Deckbuilder Systems from Scratch](https://www.slashskill.com/how-to-build-a-card-game-in-godot-4-deckbuilder-systems-from-scratch/)
- [bitwes/GUT — Godot Unit Test v9.x for Godot 4](https://github.com/bitwes/Gut)
- [GUT on Godot Asset Library (Godot 4)](https://godotengine.org/asset-library/asset/1709)
- [viniciusgerevini/godot-aseprite-wizard](https://github.com/viniciusgerevini/godot-aseprite-wizard)
- [ramokz/phantom-camera — Godot 4.3+ compatible](https://github.com/ramokz/phantom-camera)
- [nathanhoad/godot_dialogue_manager — Godot 4.6+](https://github.com/nathanhoad/godot_dialogue_manager)
- [db0/godot-card-game-framework — Godot 3 only, no Godot 4 port](https://github.com/db0/godot-card-game-framework/issues/178)
- [GameFromScratch — Godot TileMap Replaced with TileMapLayers](https://gamefromscratch.com/godot-tilemap-replaced-with-tilelayers/)
- [Godot Forum — Turn-based battle system state handling](https://forum.godotengine.org/t/turn-based-battle-system-how-to-handle-turn-states/113193)
- [Medium — 5 Subtle Mistakes to Avoid When Programming in Godot 4.3](https://medium.com/@daneallist/5-subtle-mistakes-to-avoid-when-programming-games-in-godot-4-3-45fb821f0210)
- [Bugnet Blog — Memory Leaks in Godot Games](https://bugnet.io/blog/how-to-find-memory-leaks-in-godot-games)
