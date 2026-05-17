# SUMMARY.md — Research Synthesis
**Project:** Dream Quest Modern Clone (Godot 4.x)
**Synthesized:** 2026-05-17
**Sources:** STACK.md, FEATURES.md, ARCHITECTURE.md, PITFALLS.md

---

## TL;DR

- **Build the card combat loop first, content second.** All four research files converge on the same point: validate that playing a card feels good before adding enemies, dungeon, shop, or meta-progression. Content multiplies a broken core; it cannot fix one.
- **Resources hold data, Scenes hold presentation — this is the single most load-bearing architectural decision.** Cards, enemies, and relics must be `.tres` files. One `CardUI.tscn` renders any card. Violating this before Phase 2 is done causes an expensive refactor.
- **Add card upgrades and card removal to v1 scope.** FEATURES.md research identifies these as table-stakes for modern deckbuilders that are absent from PROJECT.md. Without deck thinning and upgrade paths, runs feel flat by Floor 2.
- **Two critical pitfalls must be resolved in Phase 1, before writing any gameplay code:** shared Resource mutation (write a `deep_duplicate()` helper) and god-object autoloads (keep to 5 focused singletons, never put logic in them).
- **Art is the binding constraint on velocity.** The pixel art pipeline will take 3–5x longer than equivalent code. Use programmer art (colored rectangles) through Phase 6; do not let missing sprites block feature development.

---

## Stack Decision

All choices are HIGH confidence. None are up for debate.

| Layer | Decision | Rationale |
|-------|----------|-----------|
| Engine | Godot 4.6.x, minimum 4.4 | Current stable; full modern API; no mid-project migration risk |
| Language | GDScript 2.0 exclusively | `@export` + `Resource` integrate naturally; all reference projects are pure GDScript; C# adds toolchain friction with zero perf benefit for a 2D turn-based game |
| Renderer | Compatibility (OpenGL 3), not Vulkan | Pixel art 2D needs no Vulkan; maximum export coverage; zero visual cost |
| Tile API | `TileMapLayer` (not `TileMap`) | `TileMap` deprecated since Godot 4.3; old tutorials showing it are obsolete |
| Dungeon generation | Hand-rolled BSP in GDScript (<150 LOC) | Solved problem with verified tutorials; no addon dependency justified |
| Save format | `FileAccess.store_var()` / binary | Handles Godot-native types natively; avoid JSON for save data |
| Addons: install | GUT v9.x (unit tests), Aseprite Wizard | GUT catches card logic regressions; Aseprite Wizard eliminates sprite-sheet management |
| Addons: do not install | db0 framework (Godot 3 only), Slay-The-Robot (overcomplicated), Beehave (overkill), Dialogic | Each excluded for documented reasons: incompatibility, scope mismatch, or complexity exceeding project needs |
| RNG | `RandomNumberGenerator` with explicit seed in `RunState` | Required for reproducible runs; never use global `randf()` / `randi()` |

---

## Key Architecture Decisions

These decisions affect every phase. Getting them wrong early means expensive rework later.

### 1. Five focused autoloads — plumbing only, no logic

```
Events       — global signal bus; signal declarations only, no state
GameState    — master state machine; owns scene swaps
RunData      — live run state (deck, HP, gold, floor, relics); reset on new run
MetaData     — persistent cross-run state; loaded on boot
SaveManager  — calls ResourceSaver/ResourceLoader; no state of its own
```

Scene-specific logic lives in scene scripts, NOT in autoloads. If any autoload exceeds 300 lines, split it. Cross-autoload communication goes through `Events`, never direct references in `_init()`.

### 2. CardEffect as subclassed Resources, not enum + match

Use a base `CardEffect` Resource with an `apply(context)` method, subclassed per effect type (`DamageEffect`, `BlockEffect`, `DrawEffect`, `ApplyStatusEffect`). A card's effect list is `Array[CardEffect]`. Playing a card iterates and calls `apply()` on each.

Do not use a single `CardEffect` with an `effect_type` enum and a giant match statement — it becomes unmanageable at 30+ effect types and requires editing core files to add new cards.

### 3. `deep_duplicate()` when adding any card to a deck

`.tres` card definitions are read-only templates. At the moment a card enters a player's deck (reward pick, shop purchase, starting deck), call a custom `CardData.deep_duplicate()` helper. Godot's `duplicate(true)` does not deep-copy Resources inside Arrays — nested `CardEffect` resources must be manually duplicated. This must be a dedicated helper method.

### 4. Explicit FSM for combat — design it before the first card interaction

States: `PLAYER_TURN → CARD_RESOLVE → ENEMY_INTENT → ENEMY_TURN → STATUS_PHASE → COMBAT_END`. Each state owns its signal connections (connect in `enter()`, disconnect in `exit()`). Never drive turn order from UI button callbacks directly. If there are more than two `is_X` boolean flags coordinating combat flow, a FSM is overdue.

### 5. Full scene swaps for major game phases

Use `change_scene_to_file()` for DungeonScene, CombatScene, ShopScene, RewardScene, MetaMenuScene — not `add_child` overlays. Each scene is self-contained and independently testable. HUD persists as a `CanvasLayer` alongside scenes.

### 6. RunData is the single source of truth

No system caches player HP, deck contents, gold, or floor number locally. All systems read from the `RunData` autoload. Serialize RunData → deserialize RunData → full fidelity restore. This is also what makes the save system tractable.

### 7. Two save files, never one

`user://run.tres` — written on every room transition; deleted on death.
`user://meta.tres` — written only at run boundaries (completion, death, unlock events).

Merging them means a corrupted run crashes all progression and requires atomic writes on every room transition.

---

## Build Order (Phase Implications)

### Phase 1: Foundation
Set up Events signal bus, GameState stub, RunData resource schema, folder structure, `deep_duplicate()` helper. Define the save schema even if SaveManager is not implemented yet. Establish autoload boundaries.

**Exit criterion:** The project structure, autoload architecture, and card data model are in place. Zero gameplay exists but the foundation cannot be reworked cheaply once content is on top of it.

**Must resolve:** ARCH-1 (shared resource mutation), ARCH-2 (scene-per-card), ARCH-4 (god object autoloads), ARCH-5 (effect system pattern), GODOT-4 (autoload init order).

### Phase 2: Card Combat Sandbox
CardData + CardEffect subclasses, DeckPile/HandPile/DiscardPile, HandDisplay scene, CombatStateMachine (explicit FSM), stub enemies for testing, card metrics logging hook.

**Exit criterion (fun gate):** 3 non-developer players play the combat loop and express desire to continue after their first run ends. Do not add more than 10 cards before this gate. Do not start Phase 3 before this gate is passed.

**Must resolve:** ARCH-3 (no FSM), BALANCE-3 (card power budget — define before adding cards), SCOPE-1 (content before fun).

### Phase 3: Enemy System and Dungeon
EnemyData + EnemyEntity, enemy intent system (decide → show → execute), status effects (Block, Strength, Weak, Vulnerable — exactly 4, stop there), BSP DungeonGenerator, TileMapLayer, PlayerEntity movement, RoomRegistry with room type routing (combat, shop, treasure, rest).

**Time-box BSP to one sprint.** Minimum viable dungeon: rooms connected, start and exit marked, 3 floors. Fix only: disconnected rooms, rooms under 4×4, corridors carving through rooms. Everything else is polish for later.

**Must resolve:** GODOT-1 (y-sort performance — maps under 80×80 tiles, y-sort on objects layer only), SCOPE-4 (BSP perfection trap), SAVE-2 (do not save tile-by-tile — regenerate from seed).

### Phase 4: Economy Loop
Gold drop from enemies, RewardScene (pick 1 of 3 cards), ShopScene (buy cards, buy relics, **card removal service**), RelicData resources with real effects, RelicProcessor connecting relic triggers to Events.

**Card removal must be added here.** Without deck thinning, decks bloat to 25+ cards by Floor 2 and build identity dissolves. Low complexity — fold into ShopScene.

### Phase 5: Card Upgrades, Rest Sites, and Balance
Rest site room type, card upgrade system (each card has an upgraded variant; upgrades at rest sites). Analyze card pick-rate logs from Phase 2's hook. Rebalance underperforming and overperforming cards.

**Card upgrades must be added here.** Without upgrade paths, the only deck improvement is additive (add new cards). Upgrade paths create transformative choices. Table-stakes for modern deckbuilders.

**Must resolve:** BALANCE-1 (meta-progression design — start with unlock-only; cap stat upgrades at +10–15% total if added at all), BALANCE-2 (review pick-rate data).

### Phase 6: Meta-Progression and Save/Load
MetaProgress schema, unlock condition evaluators, SaveManager full implementation (both files), ContinueRun path, MetaMenuScene, **post-run death summary screen**.

**Death summary must be added here.** Shows floor reached, cards held, cause of death. Directly addresses the genre's primary retention failure mode. Low complexity; high retention impact.

**Must resolve:** SAVE-1 (save pure data IDs, not node references), SAVE-2 (minimum save footprint — deck IDs + HP + gold + seed), SAVE-3 (no JSON for Godot types — use `store_var()`).

### Phase 7: Content and Polish
All 20–30 card `.tres` files with tuned values, all relic `.tres` files, 3-floor dungeon config + boss, pixel art integration, audio, screen transitions.

**Art is not interleaved with code.** Time-box art as a separate sprint. Budget: 1–2 hours per card icon, 4–8 hours per enemy sprite sheet. 30 cards + 5 enemies = 50–100 hours minimum. Use programmer art (colored rectangles) through Phase 6.

---

## Critical Pitfalls to Avoid

### 1. Shared Resource Mutation (ARCH-1) — must fix in Phase 1
Assigning a CardData `.tres` to a deck slot without duplicating means all copies share one object. Upgrading one card mutates the source asset and corrupts every card of that type across the run.
**Fix:** Write `CardData.deep_duplicate()` in Phase 1. Call it every time a card enters the player's deck. Validate with `get_instance_id()` comparison in tests.

### 2. Content Before Fun (SCOPE-1) — must enforce at Phase 2 exit
Adding cards 11–30, multiple enemy types, and dungeon variety before the core combat loop has been validated by external players. Content cannot rescue a flat core; it multiplies it.
**Fix:** Hard fun gate at Phase 2 exit: 3 non-developers play, want to continue. No Phase 3 until this passes.

### 3. No Formal Combat FSM (ARCH-3) — must implement in Phase 2
Boolean flag chains (`is_player_turn`, `is_animating`) accumulate. Relic "on turn start" effects break the turn sequence in unreproducible ways. Signal timing races cause cards to resolve out of order.
**Fix:** Implement the FSM before writing the first card interaction. States connect/disconnect their own signals.

### 4. God Object Autoloads (ARCH-4) — must prevent in Phase 1
A single `GameManager` accumulates all logic. Cyclic dependencies cause documented Godot startup hangs (issue #80877). Becomes a 1500-line script nobody wants to touch.
**Fix:** Five focused autoloads, single responsibilities, no logic. Autoloads are plumbing. Never access a sibling autoload in `_init()`.

### 5. Meta-Progression Trivializing Early Floors (BALANCE-1) — must design in Phase 5–6
Permanent stat upgrades without difficulty scaling mean Floor 1–2 becomes trivial after 10 runs. Permadeath tension — the genre's core hook — collapses.
**Fix:** Implement meta-progression as content unlocks first (new cards and relics in the pool). If stat upgrades are added, cap total effect at +10–15% across all upgrades combined. Do not add stat-based meta until core run feel is validated satisfying without it.

---

## Scope Recommendations

### Add to v1 (missing from PROJECT.md, confirmed by research)

**Card upgrade system** (Phase 5) — Rest sites offer in-run card upgrades. Without upgrade paths, deck improvement is only additive. Table-stakes for modern deckbuilders. Medium complexity. Requires: rest site room + two-variant card data model.

**Card removal service** (Phase 4) — Shop offers gold-for-card-removal. Without deck thinning, decks bloat past 25 cards by Floor 2. Low complexity. Fold into ShopScene.

**Post-run death summary** (Phase 6) — Floor reached, cards held, cause of death. Directly combats the genre's primary retention failure mode. Low complexity. Data already tracked by RunState.

**Room type variety** (Phase 3–4) — Beyond combat rooms: treasure rooms (relic drop), rest sites (HP or upgrade), at least one mystery/event room type. Without this the BSP dungeon is a corridor between fights.

### Keep out of scope (confirmed)

Multiple classes, online leaderboards, 100+ cards, animated card artwork, Ascension/difficulty modes, branching narrative, card crafting, mid-combat saves, procedural card generation, multiplayer. PROJECT.md exclusions are well-reasoned and confirmed by genre research.

### Constrain now

Status effects: exactly 4 for v1 (Block, Strength, Weak, Vulnerable). The interaction matrix grows quadratically. Define in Phase 2, add none more until post-v1 balance data exists.

---

## Open Questions

| Question | Blocks | Recommendation |
|----------|--------|----------------|
| Dungeon navigation UX: tile-based free movement vs. Dream Quest-style room-node click-to-travel | Phase 3 | Decide before Phase 3 begins. This choice affects TileMapLayer complexity, PlayerEntity code, and fog-of-war scope. Dream Quest-style path selection is less documented; requires custom Control scene. Free movement is more standard but changes the feel significantly. |
| Permanent stat upgrades: include or unlock-only meta? | Phase 6 | Default to unlock-only (new cards/relics in pool). Add stat upgrades only after core run balance is validated. If added, requires a parallel enemy difficulty scaling system to prevent trivialization. |
| Card upgrade variant storage: `upgraded_version: CardData` field vs. `is_upgraded: bool` + duplicate fields | Phase 5 | Separate `.tres` per upgrade (option A) is cleaner for Inspector editing and keeps data isolated. `is_upgraded` flag (option B) is simpler at runtime. Decide before card content authoring begins in Phase 5. |
| Enemy intent design: pure cycle vs. conditional (e.g., behavior changes below 50% HP) | Phase 3 | Pure cycle (`Array[EnemyIntent]`) covers 95% of roguelike enemy patterns and is sufficient for a 3-floor game. Reserve one conditional branch per enemy type for bosses only. Decide the ceiling before EnemyData schema is finalized. |

---

## Confidence Assessment

| Area | Confidence | Basis |
|------|------------|-------|
| Engine/language/renderer stack | HIGH | Official release notes, community consensus, active reference projects |
| Resource/Scene separation pattern | HIGH | Directly implemented in guladam tutorial and Slay-The-Robot; GDQuest documented |
| Autoload architecture | HIGH | Derived from guladam tutorial and GDQuest event bus pattern; pitfalls from documented Godot issues |
| CardEffect as subclassed Resources | HIGH | Verified in forum discussions and tutorial implementations |
| BSP dungeon generation | HIGH | Multiple working Godot 4 implementations confirmed; <150 LOC |
| Combat FSM design | HIGH | Confirmed in Godot forum discussions for turn-based state handling |
| Save system (two files, var_to_bytes) | HIGH | GDQuest official recommendation; pitfalls from documented Godot issues |
| Feature scope (table stakes vs. differentiators) | HIGH | Cross-verified across Wikipedia, Game Developer articles, multiple genre analysis sources |
| Balance pitfalls (meta-progression, power creep) | HIGH | Directly documented in Roguebook post-mortems and Slay the Spire dev talks |
| Dungeon map navigation UX | MEDIUM | Dream Quest-style path selection has no drop-in reference; approach is clear, implementation is design work |
| Enemy intent system specifics | MEDIUM | Pattern is genre-common; specific cycle design is a design decision, not a researched convention |
| Art pipeline timing | MEDIUM | Estimates based on general pixel art production norms, not project-specific measurement |

**Overall confidence: HIGH.** The research base is unusually solid for a genre with this many reference implementations and post-mortems. MEDIUM items are design decisions, not knowledge gaps.
