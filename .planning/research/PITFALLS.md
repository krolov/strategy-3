# PITFALLS.md — Roguelike Deckbuilder Pitfalls

**Project:** Dream Quest Modern Clone (Godot 4.x)
**Domain:** Roguelike deckbuilder, BSP dungeon navigation, pixel art, solo dev
**Researched:** 2026-05-17
**Overall confidence:** HIGH (most pitfalls verified across multiple official and community sources)

---

## Architecture Pitfalls

### ARCH-1: Shared Resource State Mutation (Critical)

**What goes wrong:** CardData is a Godot `Resource`. When you assign the same `.tres` file to multiple card instances without calling `.duplicate()`, all instances share the same object. Modifying a card's HP, mana, or effect values at runtime mutates the source asset, corrupting every other card referencing it — and persisting that corruption to disk if the resource is saved.

**Why it happens:** Godot's Resource system is designed for data sharing to save memory. Developers coming from Node-centric thinking expect assignment to produce an independent copy. It does not.

**Consequences:** Card upgrades bleed across all copies; a card gained in one room has different stats from the "same" card gained in another; meta-progression corrupts base card definitions stored in `.tres` files.

**Prevention:**
- Treat all `.tres` card definitions as read-only templates.
- At the moment a card enters a player's deck (picked up, purchased), call `card_data.duplicate(true)` to create a fully independent copy.
- Be aware that `duplicate(true)` does NOT deep-copy Resources stored inside Arrays or Dictionaries — nested subresources (e.g., an array of Effect resources) must be manually duplicated. Write a helper `CardData.deep_duplicate()` that handles this explicitly.
- Set `resource_local_to_scene = true` for Resources embedded directly in scenes, but know this only applies to Inspector-assigned resources, not runtime-created ones.

**Detection:** Compare `get_instance_id()` across two cards that should be independent. If identical, they share state.

**Phase:** Address in Phase 1 (card data model). This is a foundation decision — retrofitting it after content is added is expensive.

---

### ARCH-2: Scene-Per-Card Instead of Data/View Separation (Moderate)

**What goes wrong:** Each card type gets its own `.tscn` file with hardcoded stats and visuals embedded in the scene. Adding card 21 means duplicating card 20's scene, editing properties, renaming nodes. The system does not scale past ~10 cards without becoming a maintenance burden.

**Why it happens:** Godot makes creating scenes easy. Beginners reach for scenes as the natural unit of "a thing in the game."

**Consequences:** 20–30 cards in v1 is manageable but painful. When card effects need changing, every scene must be opened. Balancing becomes a manual scene-editing exercise. Adding upgrade variants doubles the file count.

**Prevention:**
- One shared `CardUI.tscn` scene that reads a `CardData` Resource and renders itself.
- Card data (name, cost, art path, effects) lives entirely in `.tres` files or a central card registry.
- Adding a new card = creating one `.tres` file, not touching any scene.
- Effects are composed from an array of `Effect` Resources, not hardcoded in scene scripts.

**Detection:** If you find yourself opening a `.tscn` file to change a number that represents card power, the separation has failed.

**Phase:** Phase 1 (card system foundation).

---

### ARCH-3: No Formal State Machine for Combat Turn Order (Moderate)

**What goes wrong:** Combat flow is managed with a chain of boolean flags (`is_player_turn`, `is_animating`, `waiting_for_input`) scattered across multiple scripts and driven by signal callbacks. Adding a new phase (e.g., "status effect resolution", "relic triggers") requires touching unrelated code. Signal timing races cause cards to resolve in wrong order or enemies to act twice.

**Why it happens:** Turn-based combat starts simple. The first working version with two states feels clean. States accumulate without a formal structure.

**Consequences:** Unreproducible combat bugs where cards interact in wrong order. Enemy AI acts before player animations complete. Adding relic "on turn start" effects breaks the turn sequence in unexpected ways.

**Prevention:**
- Implement an explicit FSM (Finite State Machine) from the start. States: `PLAYER_TURN`, `CARD_RESOLVE`, `ENEMY_INTENT`, `ENEMY_TURN`, `STATUS_PHASE`, `COMBAT_END`.
- Each state owns its signal connections — connect in `enter()`, disconnect in `exit()`. This prevents signals from firing in wrong states.
- Card resolution and enemy actions must be synchronous or explicitly awaited with Godot's `await signal_name` to prevent animation/logic races.
- Never drive turn order from UI button callbacks directly — route through the FSM.

**Detection:** If you have more than two `is_X` boolean flags coordinating combat flow, a FSM is overdue.

**Phase:** Phase 2 (combat system). Design the FSM before writing the first combat interaction.

---

### ARCH-4: God Object Autoloads (Moderate)

**What goes wrong:** A single `GameManager` autoload accumulates all cross-cutting state: current run data, meta-progression, card registry, dungeon state, shop inventory, balance constants. Every system imports `GameManager`. Over time it becomes a 1500-line script nobody wants to touch.

**Why it happens:** Autoloads are globally accessible, and sharing state between scenes is a genuine problem. The path of least resistance is "put it in GameManager."

**Consequences:** Cyclic dependencies between autoloads cause Godot to hang on startup (documented bug category: see godot#80877). Testing any system requires the entire GameManager to be initialized. Changing one field breaks unrelated systems.

**Prevention:**
- Limit to 5–7 focused autoloads with single responsibilities: `RunState` (current run data), `MetaProgress` (persistent unlocks), `CardRegistry` (card definitions), `SignalBus` (event bus), `SaveLoad`.
- Never access an autoload from another autoload's `_init()` — only from `_ready()` or later, as autoload initialization order is not guaranteed in `_init()`.
- Scene-specific state (current room enemies, hand state) belongs to scene scripts, not autoloads.
- If two autoloads need to communicate, use the `SignalBus` autoload as intermediary rather than direct references.

**Detection:** Count autoload lines and cross-references. If any autoload exceeds 300 lines or is imported by more than 5 unrelated scripts, it needs splitting.

**Phase:** Phase 1 (project setup). Autoload structure is hard to refactor once established.

---

### ARCH-5: Generic Card Effect System — Too Early vs. Too Late (Moderate)

**What goes wrong:** Two failure modes exist simultaneously. (1) Hardcoding: each card's effect is a unique GDScript `func` called by name — 20 cards means 20 hardcoded handlers. Adding "deal damage + apply poison" requires a new function, not reuse. (2) Over-engineering: building a full expression parser / scripting language for card effects in Phase 1 before knowing which effects are actually needed.

**Why it happens:** Both extremes are traps that feel like the right call at their time.

**Consequences of hardcoding:** Adding any card with a novel effect requires engine code changes. Balancing requires code edits. Modding or data-driven card generation is impossible.

**Consequences of over-engineering:** Three weeks implementing an effect DSL for 8 card types that could have been handled with 4 Resource classes.

**Prevention:**
- Use composable `Effect` Resources: `DamageEffect`, `BlockEffect`, `DrawEffect`, `ApplyStatusEffect`, `HealEffect`. Each has an `apply(context: BattleContext) -> void` method.
- A card's effect list is `Array[Effect]`. Playing the card iterates and calls `apply()` on each.
- Add new Effect types only when an actual card design demands it.
- This covers 80–90% of roguelike deckbuilder card designs without a scripting language.

**Detection:** If implementing a new card requires editing more than one file, and that file is not a new Effect Resource, the system is too rigid.

**Phase:** Phase 1 (card system). Commit to the composable Resource pattern before writing card content.

---

## Godot-Specific Pitfalls

### GODOT-1: TileMap Y-Sort Performance Degradation (Moderate)

**What goes wrong:** Enabling `y_sort_enabled` on a TileMapLayer (required if player and dungeon tiles need depth sorting) causes FPS to degrade significantly as tile count increases. In Godot 4.0–4.3, y-sort calculations run for all tiles including off-screen ones. A dungeon floor of 100×100 tiles can drop to sub-60 FPS on mid-range hardware.

**Why it happens:** This is a known Godot engine bug (godot#74478, godot#72458) where y-sort traverses the full tilemap, not just the viewport. It improved across 4.x releases but remains problematic for large maps.

**Consequences:** Large dungeon floors feel laggy. Adding pixel-art detail layers compounds the issue.

**Prevention:**
- Keep dungeon maps small. A BSP dungeon with 3 floors does not need 200×200 tiles. Design rooms to fit within 50×80 tiles per floor — this keeps tile counts manageable.
- Use separate TileMapLayers by update frequency: floor (never changes), walls (never changes), objects (changes). Only enable y-sort on the objects layer.
- Avoid enabling y-sort at the TileMap level; instead, control depth sorting per entity using `Node2D.z_index` for player and enemies.
- If a floor requires a large open area, consider splitting into quadrant-based sub-tilemaps loaded on demand.
- Profile early: run the Godot profiler after dungeon generation and confirm rendering stays under 8ms per frame.

**Detection:** Frame time spike immediately after dungeon generation completes. Check Godot's built-in profiler under "Visual" → "Draw Calls" for tilemap-related costs.

**Phase:** Phase 3 (dungeon generation). Establish tile count constraints before designing room content.

---

### GODOT-2: Signal Spaghetti from Missing Event Bus Discipline (Moderate)

**What goes wrong:** Signals are connected directly between nodes in deep parent-child relationships. A CardUI node emits a signal that is connected in the Battle scene, which calls into a Combat Manager autoload, which emits another signal connected to the HUD. When scene structure changes, connection chains break silently. Debugging requires tracing emissions across 4 files.

**Why it happens:** Godot encourages signal-based communication. Direct node-to-node signals are appropriate for immediate parent-child relationships. Developers extend the pattern to unrelated nodes because it works initially.

**Consequences:** Adding a relic that reacts to "card played" requires inserting a connection point somewhere in the chain. Removing a node breaks downstream connections with no compile-time error. Battle replays and testing require fully assembled scene trees.

**Prevention:**
- Establish a `SignalBus` autoload (an empty Node script) at project start. All cross-scene, cross-system signals are declared and emitted there.
- Local signals (CardUI to Card animation player) remain direct. Global events (card_played, enemy_died, relic_triggered) go through SignalBus.
- Document SignalBus signals with argument types: `signal card_played(card_data: CardData, source: Node)`.
- Never emit a SignalBus signal from a UI node — UI should emit local signals that parent scenes forward to SignalBus.

**Detection:** If a signal connection is made with `get_parent().get_parent().connect(...)` or via `$/root/...` paths, it belongs in the SignalBus.

**Phase:** Phase 1 (project architecture). Add to project as the second autoload after `RunState`.

---

### GODOT-3: Resource Preloading Causing Startup Hitches (Minor)

**What goes wrong:** All card `.tres` files are preloaded at script parse time using `preload("res://cards/...")` in a registry script. With 20–30 cards, each with a texture reference, this blocks the main thread during startup and scene transitions.

**Why it happens:** `preload()` is shown in most tutorials as the correct way to load assets. It is correct for small, always-needed assets. It is wrong for a content library.

**Prevention:**
- Store card definitions in a single registry Resource (`CardRegistry.tres`) that holds an array of paths or a Dictionary keyed by card ID.
- Use `ResourceLoader.load_threaded_request()` to load card art textures in the background during the "dungeon floor loading" transition.
- `preload()` is appropriate only for shared UI elements (button textures, fonts, common icons) that appear in every scene.

**Detection:** Measure scene load time. If the battle scene takes more than 500ms to appear on a mid-range machine, audit preload calls.

**Phase:** Phase 2 (card rendering). Build the card registry with lazy loading from the start.

---

### GODOT-4: Autoload Initialization Order and _init() Access (Minor)

**What goes wrong:** An autoload script accesses another autoload's data in its `_init()` function. In Godot 4, autoloads initialize sequentially by their order in Project Settings, but `_init()` runs before the scene tree is ready. Accessing a sibling autoload in `_init()` can return null or an uninitialized state, causing null-reference crashes that only appear in specific startup conditions.

**Why it happens:** This works in local testing (consistent startup order) but fails after scenes are rearranged or autoloads reordered.

**Prevention:**
- Move all cross-autoload initialization to `_ready()`.
- Use `call_deferred("setup")` when order-dependent setup is needed.
- Design autoloads to be self-contained: `CardRegistry` loads its own data without needing `RunState` during init.

**Phase:** Phase 1 (project setup).

---

## Content and Balance Pitfalls

### BALANCE-1: Meta-Progression That Trivializes Early Floors (Critical)

**What goes wrong:** Permanent stat upgrades (HP, damage, starting gold) are implemented without a difficulty scaling counterpart. After 10 runs, the player's meta-progress permanently outpaces Floor 1–2 difficulty. Early floors become trivial — the player coasts through the content designed to be tense and interesting.

**Why it happens:** Meta-progression is motivating to implement and satisfying to receive. The difficulty impact is only visible after 5–10 hours of accumulated progression, which is beyond solo-dev playtesting depth.

**Consequences:** The core tension of permadeath collapses. Players who survive past the learning phase stop feeling threatened. The roguelike feel is lost. This is the exact failure mode documented in Roguebook community discussions.

**Prevention:**
- Restrict meta-progression to content unlocks (new cards available in the card pool, new relic types available) rather than direct stat buffs.
- If permanent stat upgrades are included, cap them at +10–15% maximum total effect across all upgrades, not per upgrade.
- Implement a "difficulty scaling" system in parallel with meta-progression — even a simple enemy HP multiplier per meta level.
- Do not add stat-based meta-progression until the core run feel is validated as satisfying without it.
- Slay the Spire's design precedent: meta-progression = card/relic unlocks only. Permanent stat upgrades exist in games like Rogue Legacy, not in pure deckbuilders, for a reason.

**Detection:** If a player with 5 hours of meta-progress can clear Floor 1 without using more than 2 cards, the floor difficulty has been trivialized.

**Phase:** Phase 5 (meta-progression). Design the unlock system first; add stat modifications only after core balance is validated.

---

### BALANCE-2: Card Pick Rate Blindness — No Balance Metrics (Moderate)

**What goes wrong:** Cards are balanced by intuition and occasional playtesting. Some cards are always picked when offered (overpowered) and others are never picked (dead weight). Without tracking, the developer cannot identify which cards are broken without hundreds of hours of play.

**Why it happens:** Instrumentation feels like premature infrastructure. The developer knows the cards and assumes they can feel imbalance in playtesting.

**Consequences:** 5 cards dominate every winning run. The other 15–25 cards exist but are never played. The deck synergy space collapses to a few guaranteed strategies. The game feels solved after 10 runs.

**Prevention:**
- Track two metrics per card in a simple local log: (1) how often it was offered vs. picked (pick rate), (2) how often it appeared in a run that reached the final boss (win presence rate).
- A card with pick rate below 20% when offered needs a buff. A card with >60% win-run presence is likely overpowered.
- Slay the Spire devs built a metric server in the prototype stage. For v1 with 20–30 cards, a local JSON log appended on run completion is sufficient.
- Implement the logging hook in Phase 2's battle system. Activate analysis in Phase 4 (content expansion).

**Detection:** Run 20 playtests and notice which cards you always skip. That is your signal.

**Phase:** Phase 2 (combat/card system) for the logging hook; Phase 4 (balance) for analysis.

---

### BALANCE-3: Power Creep from Sequential Card Addition (Moderate)

**What goes wrong:** Cards are added one at a time during development. Each new card is designed to feel "interesting," which means it does something novel. Novel cards tend to be stronger than existing cards to make them feel worthwhile. By card 25, the card pool has power-crept from card 1's baseline.

**Why it happens:** Solo devs playtest with all cards available. The power of new cards is compared to other new cards, not to the starting baseline.

**Consequences:** Early-game cards (which players draw most) feel weak relative to mid-pool cards. The game's power level inflates gradually without a visible threshold being crossed.

**Prevention:**
- Define a "card power budget" before designing cards: a standard attack card costs 1 mana, deals X damage. All cards are valued relative to this baseline.
- Assign cards a tier (common, uncommon, rare) with explicit power multipliers: common = 1.0x baseline, uncommon = 1.4x, rare = 2.0x.
- Review all cards against the baseline after every 5 new cards added.
- Use rarity as a gating mechanism: powerful cards are simply rarer, not unconditionally stronger.

**Detection:** If a player's optimal strategy is always to hold until they get any uncommon card, commons are underpowered.

**Phase:** Phase 2 (card design) for the budget definition; Phase 4 (content) for enforcement.

---

## Scope and Design Pitfalls

### SCOPE-1: Adding Content Before the Core Loop Is Fun (Critical)

**What goes wrong:** The developer moves to "more cards, more enemies, more rooms" before the fundamental interaction — play a card, see satisfying result — is tuned to feel good. Content multiplies a broken experience.

**Why it happens:** Content is concrete and measurable. "I added 3 new cards today" feels like progress. "The game is more fun now" is harder to assert. Combat polish (animation timing, feedback sounds, hit-stop) is invisible until it's missing.

**Consequences:** 30 cards and 15 enemy types cannot rescue a combat system where playing cards feels flat. The roguelike community is saturated with technically complete deckbuilders that are not fun. One developer declared their positively-reviewed roguelike "a colossal failure" partly because the core loop wasn't satisfying enough before content was layered on.

**Prevention:**
- Define a "fun gate" milestone before Phase 2 content expansion: the game must pass a playtest where 3 non-developer players express desire to continue after their first run ends.
- Do not add more than 10 cards until the battle system has: card animation, mana feedback, enemy intent display, and death resolution that feels conclusive.
- Separate "content complete" from "feel complete." Feel complete is required first.

**Detection:** If you are adding the 15th card and still haven't shown the game to a single external player, scope creep has started.

**Phase:** The fun gate check is Phase 2's exit criterion. Phase 3 content expansion unlocks only after it is passed.

---

### SCOPE-2: Second Class Syndrome — Multiple Systems Half-Built (Moderate)

**What goes wrong:** The developer starts the shop system before the dungeon navigation works. Relics are stubbed in before card synergies are tested. Each system is 60% complete. No single feature is shippable or demonstrable.

**Why it happens:** The full game vision is exciting. It is more motivating to stub in new systems than to polish existing ones to completion.

**Consequences:** Integration bugs multiply. It becomes impossible to test any single system because three others it depends on are also incomplete. Motivation collapses because nothing works end-to-end.

**Prevention:**
- Enforce vertical slices: implement each system to a playable state before starting the next.
- Phase gate rule: a phase is not complete until its core feature can be demonstrated in a 5-minute recorded playthrough without the developer narrating workarounds.
- For this project: battle → dungeon navigation → shop → relics → meta-progression, in strict order.

**Detection:** Count how many systems have any TODO comments. More than 3 simultaneous active TODOs across different systems indicates context spreading.

**Phase:** Project management discipline from Phase 1. Enforce at each phase boundary.

---

### SCOPE-3: Pixel Art Pacing Underestimated (Moderate)

**What goes wrong:** The roadmap allocates equal time to code and art. In practice, original pixel art takes 3–5x longer than coding equivalent functionality. A 16×16 enemy sprite with 4-frame walk and attack animation takes a full day for an inexperienced pixel artist.

**Why it happens:** Developers underestimate art time because it feels like it should be simple ("it's just small sprites").

**Consequences:** Feature completion stalls waiting for assets. Temporary placeholder art stays in the game for months. The developer is blocked on code because the art is not ready.

**Prevention:**
- Use programmer art (colored rectangles, letters) for all v1 content until the core loop is validated fun.
- Allocate art creation as a separate, time-boxed sprint rather than interleaving with code.
- For 20–30 cards in v1: budget 1–2 hours per card icon, 4–8 hours per enemy sprite sheet. 30 cards + 5 enemies = 50–100 hours of art minimum.
- Ship the game with placeholder art for beta testing; replace art only after mechanics are locked.

**Detection:** If any code feature is blocked because its art asset doesn't exist yet, art and code are incorrectly interleaved.

**Phase:** Phase 2–3 (content). Use placeholders explicitly; track art debt separately.

---

### SCOPE-4: BSP Dungeon Perfection Trap (Minor)

**What goes wrong:** The BSP dungeon generator is iterated for weeks: better corridor shapes, room decoration, special room placement, secret passages, dead-end cleanup, loop creation. The dungeon becomes sophisticated before the game that runs inside it is fun.

**Why it happens:** Procedural generation is intellectually engaging. It produces visible results. It is easy to justify — "the dungeon is the game."

**Consequences:** Weeks spent on a system that provides diminishing returns to player experience. In a deckbuilder, the dungeon is a navigation layer — it connects combat encounters. Its complexity contributes less to fun than card synergies.

**Prevention:**
- Define the minimum viable dungeon: rooms connected by corridors, player start and exit marked, 3 floors. Ship that.
- Add dungeon variety (shop rooms, elite rooms, bonus rooms) only after combat is validated.
- BSP edge cases to fix immediately (they cause gameplay breaks): disconnected rooms, rooms smaller than 4×4 tiles, corridors that carve through room interiors. Everything else is polish.

**Detection:** If you are working on dungeon generation while zero cards have been playtested in combat, priorities are inverted.

**Phase:** Phase 3 (dungeon). Time-box to 1 sprint. Extend only if the minimum viable dungeon is fundamentally broken.

---

## Save and Load Pitfalls

### SAVE-1: Saving Scene Nodes Instead of Pure Data (Critical)

**What goes wrong:** The save system serializes the scene tree or Node references rather than pure data Resources. On load, node paths are stale, references are null, and the game crashes. Or worse, it loads silently with corrupted state.

**Why it happens:** Godot makes it easy to iterate the scene tree and call `get_save_data()` on everything. This seems like the natural approach.

**Consequences:** Any scene refactor invalidates save files. Adding a new node changes save structure. Run-in-progress saves are fragile and routinely break across versions.

**Prevention:**
- Never save Node references. Save pure data: `Dictionary` or a `SaveData` Resource with `@export` properties.
- Separate save concerns strictly:
  - **Meta save (persistent):** unlocked cards, unlocked relics, permanent upgrades, settings. Write on each meta-progression change.
  - **Run save (per-run checkpoint):** current floor, deck contents (card IDs + modifications), HP, gold, held relics, dungeon seed. Write on room exit.
- Use identifiers (string IDs) not object references. Load resolves IDs back to Resources via the CardRegistry.
- Store saves in `user://`, never `res://`. Writes to `res://` silently fail in exported builds.
- Always check for null after `FileAccess.open()` — it returns null on failure with no exception.

**Detection:** If your save function calls `get_node()` or stores a `NodePath`, it will break.

**Phase:** Phase 5 (save/load). Design the save schema in Phase 1 even if implementation is deferred.

---

### SAVE-2: Saving Too Much — Run State Complexity (Moderate)

**What goes wrong:** The run save captures every possible piece of state: card order in draw pile, enemy HP, current animation state, pending status effects, room layout tile-by-tile. Restoration requires recreating all of this exactly. Any mismatch between saved and expected state causes subtle bugs.

**Why it happens:** Saving "everything" feels safer than deciding what to omit.

**Consequences:** Save file grows large and brittle. Loading takes perceptible time. Minor game updates invalidate old saves. Testing is slow.

**Prevention:**
- Save the minimum needed to reconstruct the run from a known checkpoint: floor number, deck composition (card IDs + upgrade status), HP, gold, relics held, dungeon RNG seed.
- Regenerate the dungeon from the seed on load rather than saving tile data.
- Resume from the start of the current room (not mid-combat). Mid-combat save is a significant engineering investment with limited payoff for v1.
- Defer mid-combat save to post-v1 if at all.

**Phase:** Phase 5 (save/load). Define the save schema boundary explicitly before implementation.

---

### SAVE-3: JSON Serialization Gotchas with Godot Types (Minor)

**What goes wrong:** The save system uses `JSON.stringify()` on a Dictionary containing Godot-specific types: `Vector2`, `Color`, `Resource` references. These are silently dropped or incorrectly stringified. The loaded data has nulls where positions and colors should be.

**Why it happens:** JSON is the intuitive choice for human-readable saves. Godot's built-in `var_to_str()` or Resource serialization are less commonly taught.

**Prevention:**
- Avoid storing `Vector2`, `Color`, or Resource references directly in JSON saves. Convert to primitives: a position becomes `{"x": 10, "y": 5}`.
- Alternatively, use Godot's `var_to_bytes()` + `FileAccess.store_buffer()` for full type fidelity with binary saves.
- For human-readable saves (useful for debugging), use JSON with explicit primitive conversion functions. Write a `SaveSerializer` utility class with `vec2_to_dict()` / `dict_to_vec2()` helpers.

**Phase:** Phase 5 (save/load).

---

## Phase Mapping

| Phase Topic | Pitfall(s) | Priority | Mitigation |
|------------|-----------|----------|-----------|
| Phase 1: Project Setup | ARCH-1 (shared resources), ARCH-4 (god object autoloads), GODOT-4 (autoload init order), GODOT-2 (signal bus) | Critical | Design autoload structure and card data model before any code. Write deep_duplicate() helper. Create SignalBus. |
| Phase 1: Card Data Model | ARCH-2 (scene-per-card), ARCH-5 (effect system) | Critical | Adopt CardData Resource + CardUI scene pattern from day 1. Design composable Effect Resources before adding any card. |
| Phase 2: Combat System | ARCH-3 (no FSM), BALANCE-2 (no metrics logging) | Critical | Implement FSM with explicit states before first card interaction. Add metrics hook at battle end. |
| Phase 2: Card Content | BALANCE-3 (power creep), SCOPE-1 (content before fun) | High | Define card power budget. Enforce fun gate before exceeding 10 cards. |
| Phase 3: Dungeon Generation | GODOT-1 (tilemap y-sort), SCOPE-4 (BSP perfection trap), SAVE-2 (tile-by-tile saving) | Moderate | Constrain tile count. Time-box BSP to 1 sprint. Use seed-based regeneration. |
| Phase 3: Content Expansion | SCOPE-2 (half-built systems), SCOPE-3 (art underestimated) | Moderate | Use placeholders. Complete one system before starting the next. |
| Phase 4: Balance | BALANCE-1 (meta trivializes difficulty), BALANCE-2 (card pick rate analysis) | High | Review pick-rate logs. Design meta-progression as unlocks-only initially. |
| Phase 4: Resource Loading | GODOT-3 (preload hitches) | Low | Audit preload calls. Switch to threaded loading for card art. |
| Phase 5: Save/Load | SAVE-1 (node serialization), SAVE-2 (over-saving), SAVE-3 (JSON type gotchas) | Critical | Pure-data save schema. ID-based references. user:// paths only. |
| Phase 5: Meta-Progression | BALANCE-1 (permanent upgrades), BALANCE-3 (power creep) | High | Implement unlocks before stat buffs. Cap permanent stat upgrades hard. |

---

## Sources

- [Godot Forum — Card game data structure (Resources vs Nodes vs Scenes)](https://forum.godotengine.org/t/still-struggling-to-structure-my-card-game-data-nodes-resources-scenes/103522)
- [Godot issue #74478 — TileMap y-sort huge performance impact](https://github.com/godotengine/godot/issues/74478)
- [Godot issue #72458 — Tilemap FPS degrades with map size](https://github.com/godotengine/godot/issues/72458)
- [Godot issue #74918 — duplicate(true) doesn't deep-copy Arrays/Dicts of Resources](https://github.com/godotengine/godot/issues/74918)
- [Godot cyclic dependency tracker #80877](https://github.com/godotengine/godot/issues/80877)
- [Autoload architecture guide (thedivergentai)](https://github.com/thedivergentai/gd-agentic-skills/blob/main/skills/godot-master/references/autoload-architecture.md)
- [GDQuest — Saving and Loading in Godot 4](https://www.gdquest.com/library/save_game_godot4/)
- [How Slay the Spire devs use data to balance — Game Developer](https://www.gamedeveloper.com/design/how-i-slay-the-spire-i-s-devs-use-data-to-balance-their-roguelike-deck-builder)
- [GameDev.net — Roguelike Deckbuilder Balancing](https://www.gamedev.net/forums/topic/715223-roguelike-deckbuilder-balancing/)
- [Steam — Roguebook meta-progression criticism](https://steamcommunity.com/app/1076200/discussions/0/3070873501568676154/)
- [Game Developer — Tackling Roguebook design](https://www.gamedeveloper.com/design/tackling-deckbuilding-design-in-abrakam-s-roguebook)
- [RogueBasin — Basic BSP Dungeon Generation](https://www.roguebasin.com/index.php/Basic_BSP_Dungeon_generation)
- [SlashSkill — BSP Trees, Rooms, and Corridors in Godot 4](https://www.slashskill.com/procedural-dungeon-generation-in-godot-4-bsp-trees-rooms-and-corridors/)
- [SlashSkill — How to Build a Card Game in Godot 4](https://www.slashskill.com/how-to-build-a-card-game-in-godot-4-deckbuilder-systems-from-scratch/)
- [Wayline — Scope Creep: Silent Killer of Solo Indie Development](https://www.wayline.io/blog/scope-creep-solo-indie-game-development)
- [Simon Dalvai — Duplicate Godot custom resources deeply](https://simondalvai.org/blog/godot-duplicate-resources/)
- [Bugnet — Godot preload vs load errors](https://bugnet.io/blog/fix-godot-preload-vs-load-errors)
- [GDQuest — Finite State Machine in Godot 4](https://www.gdquest.com/tutorial/godot/design-patterns/finite-state-machine/)
