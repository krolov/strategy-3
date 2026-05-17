# ARCHITECTURE.md — Roguelike Deckbuilder (Godot 4)

**Project:** Dream Quest Modern Clone
**Researched:** 2026-05-17
**Confidence:** HIGH (cross-verified across guladam tutorial, Slay-the-Robot framework, GDQuest patterns, and official Godot docs)

---

## System Overview

The game is a layered system with three clearly separated tiers:

```
┌─────────────────────────────────────────────────────────┐
│  GAME LOOP (Autoloads / Singletons)                     │
│  GameState · Events · RunData · MetaData · SaveManager  │
├────────────────────┬────────────────────────────────────┤
│  SCENES (Nodes)    │  DATA (Resources)                  │
│  DungeonScene      │  CardData                          │
│  CombatScene       │  RelicData                         │
│  ShopScene         │  EnemyData                         │
│  RewardScene       │  DungeonConfig                     │
│  MetaMenuScene     │  RunData                           │
│  HUD               │  MetaProgress                      │
├────────────────────┴────────────────────────────────────┤
│  SUBSYSTEM SCRIPTS (attached to nodes or plain classes) │
│  DungeonGenerator · CombatManager · CardManager        │
│  HandDisplay · EnemyAI · RelicProcessor · ShopManager  │
└─────────────────────────────────────────────────────────┘
```

All inter-system communication uses one of three channels:
1. `Events` autoload (global signal bus) — for cross-scene, decoupled broadcasts
2. Direct method calls — for parent-to-child within the same scene tree
3. `RunData` autoload (shared state) — for reading game state without coupling sender to receiver

---

## Core Systems (with boundaries)

### 1. DungeonSystem

**Responsibility:** Generate a BSP-partitioned tile map, place rooms and corridors, populate rooms with content tags (combat, shop, treasure, boss), expose player movement.

**Owns:**
- `DungeonGenerator` — pure GDScript class (not a Node), returns a `DungeonMap` data structure
- `TileMapLayer` — renders floor/wall tiles
- `PlayerEntity` (Node2D) — movement, position, interaction with rooms
- `RoomRegistry` — dict mapping room_id → room_type + visited flag

**Does NOT own:** combat, cards, relics, save logic

**Communicates out via Events signals:**
- `Events.room_entered(room_id, room_type)` — triggers the correct scene load

**Communicates in via:**
- `RunData.current_floor` — to know which floor's difficulty parameters to use
- `RunData.player_position` — to restore position on scene reload

**Key constraint:** DungeonGenerator runs on a worker thread (or via `call_deferred`) for any map larger than ~80×80 tiles. Blocking the main thread here will cause a visible freeze.

---

### 2. CombatSystem

**Responsibility:** Orchestrate a single combat encounter: turn order, card play loop, enemy intent resolution, death detection, loot grant.

**Owns:**
- `CombatManager` — scene-root script, the only authority on turn phase
- `CombatStateMachine` — inner state machine (PlayerTurn → EnemyTurn → ResolveStatus → CheckEnd)
- `HandDisplay` (Node2D) — visual card hand, drag-and-drop or click-to-play
- `BattleField` — slots for player entity and 1–3 enemy entities

**Does NOT own:** card definitions (reads from CardData resources), relic effects (subscribes to events, doesn't embed logic), save logic

**Communicates out via Events signals:**
- `Events.card_played(card_data, targets)` — RelicProcessor listens to this
- `Events.combat_ended(victory: bool, loot: Array[CardData])` — RunData listens, triggers reward scene
- `Events.player_died()` — GameState listens, triggers permadeath flow

**Communicates in via:**
- Direct calls from `CombatManager` to `HandDisplay`, `EnemyEntity`
- `RunData.player_hand`, `RunData.player_deck`, `RunData.player_relics` — read at combat start
- `Events.relic_effect_applied(modifier)` — RelicProcessor emits, CombatManager applies modifier

---

### 3. CardSystem

**Responsibility:** Manage card data definitions and the runtime deck pipeline (deck, hand, discard, exhaust).

**Data layer (Resources, static):**
- `CardData` — `@export` fields: id, name, cost, description, effects (Array[CardEffect]), art texture
- `CardEffect` — base Resource subclassed per effect type (DamageEffect, BlockEffect, DrawEffect, etc.)
- Card `.tres` files live in `res://data/cards/`

**Runtime layer (lives inside CombatScene):**
- `DeckPile` — shuffled Array[CardData]
- `HandPile` — Array[CardData] (max 10)
- `DiscardPile` — Array[CardData]
- `ExhaustPile` — Array[CardData] (cards removed from run)

**Does NOT own:** rendering (HandDisplay owns that), combat resolution (CombatManager resolves effects)

**Communicates out via:**
- Direct return values to `CombatManager` (draw N cards → returns Array[CardData])
- `Events.deck_reshuffled()` — for UI feedback

**Key constraint:** CardData Resources must use `resource_local_to_scene = false` (shared definitions). At runtime, always work with copies of the data, never mutate the base Resource.

---

### 4. RelicSystem

**Responsibility:** Apply passive modifier effects in response to game events.

**Data layer:**
- `RelicData` — `@export` fields: id, name, description, trigger_event (StringName), effect_script (Script)
- Relic `.tres` files live in `res://data/relics/`

**Runtime layer:**
- `RelicProcessor` (Autoload) — on startup, iterates `RunData.player_relics`, connects each relic's trigger to `Events`, executes effect when signal fires

**Pattern:** Each RelicData carries a reference to a small GDScript class that implements `execute(context: Dictionary)`. RelicProcessor calls this. No relic logic lives in CombatManager.

**Communicates in via:** `Events` signals (card_played, turn_started, enemy_killed, block_applied, etc.)
**Communicates out via:** `Events.relic_effect_applied(modifier_dict)` — CombatManager and others pick this up

**Key advantage:** Adding a new relic requires only a new `.tres` file + a small effect script. Zero changes to CombatManager.

---

### 5. ShopSystem

**Responsibility:** Present a selection of purchasable cards and relics, deduct gold, add items to RunData.

**Owns:**
- `ShopScene` (full scene swap) — 3–4 card slots, 2 relic slots, Remove Card option
- `ShopManager` script — reads pool from RunData floor config, generates offers

**Communicates in via:** `RunData.player_gold`, `RunData.available_card_pool`, `RunData.available_relic_pool`
**Communicates out via:**
- Mutates `RunData.player_gold`, `RunData.player_deck_full`, `RunData.player_relics` directly
- `Events.shop_left()` — GameState listens, returns to DungeonScene

---

### 6. SaveSystem

**Responsibility:** Persist two distinct data layers with different lifetimes.

**Two save files, completely separate:**

| File | Contents | Lifetime | Format |
|------|----------|----------|--------|
| `user://meta.tres` | MetaProgress Resource (unlocked cards, relics, permanent buffs, run count) | Permanent | ResourceSaver binary |
| `user://run.tres` | RunData Resource (current deck, relics, HP, gold, floor, room state, RNG seed) | One run | ResourceSaver binary |

**Rules:**
- `meta.tres` is written on: run completion, mid-run unlock events, clean exit
- `run.tres` is written on: every room transition, combat end, shop exit
- On death: `run.tres` is deleted. `meta.tres` is updated with run stats then saved.
- On launch: load `meta.tres` always; load `run.tres` only if it exists (continue interrupted run)

**Does NOT own:** what gets saved (RunData and MetaProgress own their schemas). SaveManager only calls `ResourceSaver.save()` and `ResourceLoader.load()`.

---

### 7. MetaProgressionSystem

**Responsibility:** Track permanent cross-run state and serve it to the run-start screen.

**Owns:**
- `MetaProgress` Resource — unlocked_cards: Array[StringName], unlocked_relics: Array[StringName], permanent_buffs: Dictionary
- `MetaMenuScene` — inter-run screen showing unlocks, stats, start run button

**Communicates in via:** `Events.run_ended(result_dict)` — CombatSystem's final boss death triggers this chain
**Communicates out via:** mutates `MetaProgress` then calls `SaveManager.save_meta()`

---

### 8. GameState (Master State Machine)

**Responsibility:** The top-level authority on which major game phase is active. Owns the scene swap lifecycle.

**Lives in:** `GameState` Autoload (a Node that manages `get_tree().change_scene_to_file()`)

**States:**
```
MainMenu
  └─> NewRun (generates dungeon, creates RunData)
  └─> ContinueRun (loads run.tres, restores dungeon)
DungeonExploration
  └─> on room_entered(combat)   → CombatScene
  └─> on room_entered(shop)     → ShopScene
  └─> on room_entered(treasure) → RewardScene
  └─> on room_entered(boss)     → CombatScene (boss variant)
CombatScene
  └─> on combat_ended(victory)  → RewardScene
  └─> on player_died()          → DeathScene → MainMenu
RewardScene
  └─> on reward_taken()         → DungeonExploration
ShopScene
  └─> on shop_left()            → DungeonExploration
FloorComplete
  └─> generate next floor       → DungeonExploration
BossDefeated (final)
  └─> update MetaProgress       → VictoryScene → MainMenu
```

---

## Data Flow

### A. Starting a New Run

```
MainMenu
  → GameState.start_new_run()
    → create RunData (fresh Resource)
    → DungeonGenerator.generate(seed, floor_config) → DungeonMap
    → store DungeonMap in RunData.dungeon_map
    → SaveManager.save_run(RunData)
    → change_scene DungeonScene
```

### B. Entering a Combat Room

```
PlayerEntity.interact(room)
  → Events.room_entered(room_id, "combat")
    → GameState listens
      → SaveManager.save_run() (checkpoint)
      → change_scene CombatScene
        → CombatScene._ready() reads RunData
          → CardSystem initializes DeckPile from RunData.player_deck
          → RelicProcessor reconnects all relics to Events signals
          → EnemyFactory instantiates EnemyData for this room
          → CombatStateMachine enters PlayerTurn
```

### C. Playing a Card

```
Player clicks card in HandDisplay
  → HandDisplay emits card_selected(card_data)
    → CombatManager receives
      → checks mana cost, valid target
      → CardSystem.move_to_discard(card_data)
      → resolves CardEffect array on targets
      → Events.card_played(card_data, targets) [broadcast]
        → RelicProcessor checks relic triggers
          → Events.relic_effect_applied(modifier) if triggered
            → CombatManager applies modifier
      → HandDisplay updates
```

### D. Meta-progression Unlock

```
Events.run_ended(result)
  → MetaProgressionSystem listens
    → evaluates unlock conditions
    → mutates MetaProgress Resource
    → SaveManager.save_meta(MetaProgress)
  → change_scene MetaMenuScene (shows new unlocks)
```

---

## Godot Patterns (Signals, Resources, Autoloads)

### When to Use Signals vs Direct Calls

| Situation | Pattern | Reason |
|-----------|---------|--------|
| Child → Parent | Direct call via `get_parent()` or injected reference | Known relationship, no indirection needed |
| Parent → Child | Direct call | Owner controls child |
| Sibling cross-system | `Events` autoload signal | Avoids coupling unrelated systems |
| Same-scene components | Local signal on the node | Keeps scope contained |
| Any system → relic triggers | `Events` signal | Relics are runtime-pluggable |
| Combat outcome → scene change | `Events` signal → GameState | GameState is the authority, not CombatScene |

**Rule:** If system A would need to know that system B exists in order to call it, use `Events` instead.

### Resources: what lives in them

Use `Resource` (not `Node`) for:
- `CardData` — card definitions, effects array, art texture path
- `CardEffect` subclasses — DamageEffect, BlockEffect, DrawEffect, StatusEffect
- `RelicData` — trigger signal name, effect script ref, art
- `EnemyData` — name, HP, intent_pool (Array[IntentData]), sprite
- `DungeonConfig` — floor difficulty params, enemy pool, room count ranges
- `RunData` — entire transient run state (saved/loaded as one Resource)
- `MetaProgress` — entire permanent progression state

**Never** store scene-specific Node references in a Resource. Resources are data, Nodes are presentation.

### Autoloads (Global Singletons)

Keep to a minimum. Recommended set:

| Autoload | Type | Purpose |
|----------|------|---------|
| `Events` | Node | Global signal bus. Holds only signal definitions, no state. |
| `GameState` | Node | Master state machine. Owns scene transitions. |
| `RunData` | Resource (wrapped in Node) | Current run's mutable state. Reset on new run. |
| `MetaData` | Resource (wrapped in Node) | Cross-run permanent state. Loaded on boot. |
| `SaveManager` | Node | Calls ResourceSaver/ResourceLoader. No state of its own. |

**Anti-pattern:** Do not put combat logic, card logic, or UI logic in Autoloads. Autoloads are plumbing, not logic.

### Scene Architecture

Use **full scene swaps** (not `add_child` overlay) for major game phases:
- DungeonScene, CombatScene, ShopScene, RewardScene, MetaMenuScene, MainMenuScene

Use **sub-scenes within scenes** for UI components:
- `CardNode` (instanced per card in hand)
- `EnemyNode` (instanced per enemy in combat)
- `RoomNode` (instanced per room in dungeon minimap)

HUD (HP bar, mana, gold, relic tray) lives as a persistent CanvasLayer loaded alongside the dungeon and combat scenes, not replaced during scene swaps.

---

## State Machine Design

### Top-Level (GameState Autoload)

Implemented as a dictionary of State objects (not a full node tree), since transitions are driven by `Events` signals, not physics/animation frames.

```gdscript
# GameState.gd
enum Phase { MAIN_MENU, DUNGEON, COMBAT, SHOP, REWARD, DEATH, VICTORY }
var current_phase: Phase = Phase.MAIN_MENU

func _ready():
    Events.room_entered.connect(_on_room_entered)
    Events.combat_ended.connect(_on_combat_ended)
    Events.player_died.connect(_on_player_died)
    # ...

func transition_to(phase: Phase, scene_path: String = ""):
    current_phase = phase
    if scene_path:
        get_tree().change_scene_to_file(scene_path)
```

### Combat-Level (CombatStateMachine)

Implemented as a node-based FSM inside CombatScene, because combat states have per-frame update logic and animations:

```
States: PlayerTurn → (end_turn) → EnemyTurn → (all_enemies_acted) → ResolveStatus → (check) → PlayerTurn or CombatEnd
```

Each state is a separate script/node under `CombatStateMachine`. States call methods on `CombatManager` directly (same scene, known reference). States emit to `Events` for cross-scene effects.

### Enemy Intent (per-enemy state)

Each `EnemyEntity` node has a small state machine:
- `DecideIntent` — picks from `EnemyData.intent_pool` weighted by conditions
- `ShowIntent` — displays intent icon for player to read
- `ExecuteIntent` — resolves action on player turn end
- `Dead` — plays death animation, emits `Events.enemy_killed(enemy_data)`

---

## Build Order (Phase Implications)

Systems have hard dependencies that dictate build order. Building out of order means rebuilding.

```
Phase 1: Foundation
  ├─ Events autoload (signal bus — everything else depends on this)
  ├─ GameState autoload (state machine skeleton — just stubs)
  ├─ RunData resource schema (defines what data exists across systems)
  └─ SaveManager (trivial at first, grows later)

Phase 2: Card Engine (can be tested in isolation, no dungeon needed)
  ├─ CardData resource + effect subclasses
  ├─ DeckPile / HandPile / DiscardPile logic
  ├─ HandDisplay scene (visual hand)
  └─ CombatScene (stub enemies, test card draw/play loop)

Phase 3: Combat System (builds on Phase 2)
  ├─ CombatStateMachine (PlayerTurn / EnemyTurn)
  ├─ EnemyData resource + EnemyEntity node
  ├─ Enemy intent system (decide → show → execute)
  ├─ Status effect system (poison, block, strength)
  └─ RelicSystem skeleton (Events → RelicProcessor → modifier)

Phase 4: Dungeon System (builds on Phase 1, feeds Phase 3)
  ├─ BSP DungeonGenerator (pure class, returns DungeonMap)
  ├─ TileMapLayer rendering of DungeonMap
  ├─ PlayerEntity movement (turn-based or real-time top-down)
  ├─ RoomRegistry + room content tags
  └─ Events.room_entered integration with GameState

Phase 5: Economy Loop (builds on Phases 3 + 4)
  ├─ Gold drop from enemies (Events.enemy_killed → RunData.player_gold)
  ├─ RewardScene (post-combat card selection: pick 1 of 3)
  ├─ ShopScene (buy cards/relics for gold)
  └─ RelicData resources + real relic effects

Phase 6: Meta-progression + Save/Load
  ├─ MetaProgress resource schema
  ├─ Unlock condition evaluators
  ├─ SaveManager full implementation (both save files)
  ├─ ContinueRun path (load run.tres on boot)
  └─ MetaMenuScene (inter-run UI)

Phase 7: Content + Polish
  ├─ All 20–30 card .tres files with tuned values
  ├─ All relic .tres files
  ├─ 3-floor dungeon config + boss room
  ├─ Pixel art integration (swap placeholder sprites)
  └─ Audio, screen transitions, death screen
```

**Why this order:**
- Phases 1–2 deliver a playable card combat sandbox with zero dungeon code. This validates the core loop (the riskiest mechanic) earliest.
- Phase 3 adds enemies before dungeon because combat design needs iteration time; dungeon generation is relatively deterministic.
- Phase 4 dungeon depends on Phase 1 Events but NOT on Phases 2–3 internally — it only emits "combat room entered." However, it's useless without combat to enter.
- Phase 5 economy makes the run loop feel complete (exploration → combat → reward → shop → repeat).
- Phase 6 save/load is deliberately late: the schema only stabilizes once all data types are known. Saving a half-designed RunData schema causes migration debt.
- Phase 7 is pure content scaling; all systems exist, the loop is validated.

---

## Critical Architecture Decisions

### Decision 1: CardEffect as subclassed Resources, not enums

Use a base `CardEffect` Resource class subclassed per effect type (`DamageEffect extends CardEffect`, `DrawEffect extends CardEffect`). Each subclass has an `apply(context: Dictionary)` method.

Do NOT use a single `CardEffect` with an `effect_type` enum and a giant match statement. That becomes unmanageable at 30+ effect types and requires editing core files to add content.

### Decision 2: RunData is the single source of truth for run state

All systems read from `RunData` (Autoload). No system caches player HP, deck contents, gold, or floor number locally. This ensures save/load restores full fidelity — serialize RunData, deserialize RunData, everything works.

### Decision 3: Scene swaps over overlays for major states

Full `change_scene_to_file()` for dungeon/combat/shop transitions, not `add_child` overlays. This prevents memory leaks from uncleaned scene state, makes each scene self-contained, and simplifies testing scenes in isolation.

### Decision 4: BSP generation on a background thread

Use `Thread` or `WorkerThreadPool.add_task()` for dungeon generation. Show a loading indicator. Do not block the main thread for more than one frame.

### Decision 5: Two save files, never one

Meta-progression and run state must be in separate files. Merging them into one means a corrupted run crashes the entire progression, and writing both atomically on every room transition is wasteful. Write `run.tres` frequently; write `meta.tres` only at run boundaries.

---

## Scalability Notes

| Concern | v1 (1 class, 30 cards) | After v1 |
|---------|----------------------|----------|
| Card content | .tres files, zero code changes | Same pattern, just add files |
| Relic content | .tres + small effect script | Same pattern |
| New enemy types | EnemyData .tres + intent pool | Same pattern |
| New floors | DungeonConfig .tres | Same pattern |
| Second player class | New starting deck in RunData init | Requires class selection UI |
| Multiple save slots | SaveManager path parameterization | Minor refactor |

The Resource-based content model means artists/designers can add cards and relics without touching engine code after Phase 5.

---

## Sources

- [guladam/deck_builder_tutorial DeepWiki](https://deepwiki.com/guladam/deck_builder_tutorial) — Concrete roguelike deckbuilder architecture reference (Godot 4)
- [DesirePathGames/Slay-The-Robot](https://github.com/DesirePathGames/Slay-The-Robot) — Production-grade Godot 4 deckbuilder framework
- [GDQuest Events Bus Pattern](https://www.gdquest.com/tutorial/godot/design-patterns/event-bus-singleton/) — Canonical event bus autoload pattern
- [GDQuest Save/Load with Resources](https://www.gdquest.com/library/save_game_godot4/) — ResourceSaver/ResourceLoader patterns
- [Godot Signals Architecture Best Practices](https://blog.febucci.com/2024/12/godot-signals-architecture/) — Signal vs direct call guidance
- [Godot Singletons (Autoload) Docs](https://docs.godotengine.org/en/4.4/tutorials/scripting/singletons_autoload.html) — Official autoload documentation
- [BSP Dungeon Generation Godot 4](https://www.slashskill.com/procedural-dungeon-generation-in-godot-4-bsp-trees-rooms-and-corridors/) — BSP implementation for TileMapLayer
- [Godot 4 Advanced State Machines](https://shaggydev.com/2023/11/28/godot-4-advanced-state-machines/) — Node-based FSM patterns
- [Turn-Based Combat State Handling](https://forum.godotengine.org/t/turn-based-battle-system-how-to-handle-turn-states/113193) — Community patterns for combat FSM
- [statico/godot-roguelike-example](https://github.com/statico/godot-roguelike-example) — Real-world BSP + behavior tree roguelike in Godot 4
