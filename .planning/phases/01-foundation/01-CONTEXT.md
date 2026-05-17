# Phase 1: Foundation - Context

**Gathered:** 2026-05-17
**Status:** Ready for planning

<domain>
## Phase Boundary

The Godot 4 project skeleton is created from scratch and verified to be stable: a complete project.godot with 6 registered autoloads, the core data Resources (CardData, CardEffect, DamageEffect), the two-file save schema stubs, and a TileMapLayer test scene. Every subsequent phase builds on this foundation without reworking it.

</domain>

<decisions>
## Implementation Decisions

### Autoload Architecture
- **D-01:** 6 autoloads (not the 4 from REQUIREMENTS.md, not the 5 from ROADMAP.md): **Events, GameState, RunData, MetaData, SaveManager, CardRegistry**. CardRegistry was added because IDs-in-saves requires it at boot.
- **D-02:** GameState is the scene router only — tracks current scene state (menu, dungeon, combat, game_over). Holds no run content. RunData holds all in-run content: hp, max_hp, gold, floor, deck, relics, dungeon_seed.
- **D-03:** No logic lives inside autoloads. Battle logic belongs to CombatScene.gd. Autoloads expose data and emit signals via Events.
- **D-04:** SaveManager owns all file I/O exclusively: `save_run()`, `save_meta()`, `load_run()`, `load_meta()`. RunData and MetaData are pure data containers with no save/load methods.

### CardEffect Interface
- **D-05:** CardEffect is a **Resource subclass** (not a plain class). Loadable from .tres files. Each effect type is its own .gd file extending CardEffect. Matches CLAUDE.md and FOUN-03.
- **D-06:** `apply(context)` receives a **minimalist context object**: `context.caster` (the entity playing the card) and `context.target` (the entity being affected). No battle_state or run_data in context for Phase 1. Effects needing more reach via signals or scene refs.
- **D-07:** **DamageEffect** is the required working example. Implementation: `amount: int` exported field; `apply(context)` calls `context.target.take_damage(amount)`. Flat damage only — no status modifier checks (those don't exist in Phase 1).

### Godot Project Scaffolding
- **D-08:** Phase 1 **creates the full Godot project from scratch** — generates project.godot, complete folder structure (scenes/, scripts/autoloads/, scripts/resources/, assets/), .gitignore, and registers all 6 autoloads in project.godot.
- **D-09:** Target **Godot 4.4** (stable). project.godot's `config/features` array targets 4.4. CLAUDE.md research is based on 4.4+.
- **D-10:** **GUT addon installed in Phase 1** (in `addons/gut/`). Phase 1 includes 3 GUT tests: CardData.deep_duplicate(), DamageEffect.apply(), and SaveManager round-trip save/load (required by ROADMAP.md Success Criterion 4). GUT project settings registered in project.godot.

### Save Schema
- **D-11:** RunData schema is **forward-compatible** — commits to all fields Phase 2–6 will need now: `hp: int`, `max_hp: int`, `gold: int`, `floor: int`, `deck: Array[String]` (card IDs), `relics: Array[String]` (relic IDs), `dungeon_seed: int`, `status_effects: Dictionary`. All default to safe values.
- **D-12:** **Cards and relics stored as IDs (strings) in save files**, never as Resource objects. On load, CardRegistry.get_card(id).deep_duplicate() reconstitutes the deck. Aligns with CLAUDE.md: "Do not Store Resource Objects in Save Files".
- **D-13:** Save file paths: `user://run.sav` (per-run state) and `user://meta.sav` (persistent meta). FileAccess.store_var() / get_var() as per CLAUDE.md recommendation.

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Architecture Decisions
- `CLAUDE.md` — Primary architecture reference: GDScript-only, Resource-for-data/Scene-for-view, autoload patterns, TileMapLayer mandate, save/load approach, addon recommendations. Read the full file.

### Requirements
- `.planning/REQUIREMENTS.md` §Foundation — FOUN-01 through FOUN-05: the 5 requirements this phase implements
- `.planning/ROADMAP.md` §Phase 1: Foundation — Success criteria (5 items); note: autoload count resolved to 6 in D-01

### Key Patterns (in CLAUDE.md)
- `CLAUDE.md` §Autoload Singletons — Three Only (now Six — see D-01 override)
- `CLAUDE.md` §CardData Resource — `deep_duplicate()` pattern
- `CLAUDE.md` §EffectData Resource — abstract subclass with `apply(context)` pattern
- `CLAUDE.md` §Save/Load — FileAccess + var_to_bytes, two-file system
- `CLAUDE.md` §TileMapLayer (Not TileMap) — use TileMapLayer only
- `CLAUDE.md` §Recommended Addons/Plugins — GUT (Tier 1), Aseprite Wizard (Tier 1)

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- None — project is empty. This phase creates all foundational assets from scratch.

### Established Patterns
- All patterns are being established in this phase. Downstream phases must follow what Phase 1 creates.

### Integration Points
- All 6 autoloads registered in project.godot must remain stable — changing autoload names or removing them after Phase 2 will break every scene that references them.
- The `CardEffect.apply(context)` signature (context.caster + context.target) must not change after Phase 1 — all 20–30 cards in Phase 8 depend on it.

</code_context>

<specifics>
## Specific Ideas

- The CLAUDE.md §Card System Patterns section contains exact GDScript code examples for CardData, CardEffect, and the autoload structure. The planner should use these as the starting point, not reinvent them.
- GUT v9.x is the correct version for Godot 4 (not v7 or v8 which target Godot 3). Install from Godot Asset Library: asset ID 1709, or from https://github.com/bitwes/Gut.

</specifics>

<deferred>
## Deferred Ideas

- **Aseprite Wizard addon** — CLAUDE.md recommends it (Tier 1) but it's only active during development for art import. Defer to Phase 8 when pixel art is being created.
- **Phantom Camera** — CLAUDE.md lists as Tier 2 (situationally useful). Defer to Phase 3 when dungeon map UX is designed.
- **Dialogue Manager** — Tier 2, not needed until v2 shop/event dialogue. Out of scope for v1 Foundation.
- **CardRegistry initial card pool** — CardRegistry autoload exists in Phase 1 but the card .tres files don't yet. CardRegistry.get_card() returns null in Phase 1 (acceptable for stub tests).

</deferred>

---

*Phase: 1-Foundation*
*Context gathered: 2026-05-17*
