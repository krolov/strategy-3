# Phase 1: Foundation - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-05-17
**Phase:** 1-Foundation
**Areas discussed:** Autoload architecture, CardEffect context object, Godot project scaffolding, Save schema depth

---

## Autoload Architecture

### Q1: Which autoload set to implement?

| Option | Description | Selected |
|--------|-------------|----------|
| 5 autoloads (ROADMAP names) | Events, GameState, RunData, MetaData, SaveManager — no CardRegistry | ✓ |
| 4 autoloads (REQUIREMENTS names) | Events, RunState, MetaProgress, CardRegistry | |
| 3 core + CardRegistry (CLAUDE.md) | Events, RunState, MetaProgress as core, CardRegistry as fourth | |

**User's choice:** 5 autoloads with ROADMAP names (Events, GameState, RunData, MetaData, SaveManager)
**Notes:** Later upgraded to 6 when CardRegistry was added (see Q4 on save schema).

---

### Q2: GameState vs RunData role separation

| Option | Description | Selected |
|--------|-------------|----------|
| GameState = scene router, RunData = run content | GameState tracks current scene (menu/dungeon/combat/game_over); RunData holds deck/HP/gold/floor/relics | ✓ |
| GameState = all in-run state (no RunData) | GameState holds both routing state and run content; RunData is just a snapshot | |
| You decide | Claude picks based on CLAUDE.md and reference projects | |

**User's choice:** GameState = scene router, RunData = run content
**Notes:** Clean separation of concerns; RunData holds all in-run content.

---

### Q3: Where does battle logic live?

| Option | Description | Selected |
|--------|-------------|----------|
| Battle scene owns its logic | CombatScene.gd handles FSM, card resolution, damage calc; autoloads are data + signals only | ✓ |
| Separate domain scripts (non-autoload) | CombatManager etc. as plain GDScript classes instantiated by scenes | |
| You decide | Claude picks | |

**User's choice:** Battle scene owns its logic
**Notes:** Aligns with success criteria "no logic lives inside autoloads".

---

### Q4: SaveManager vs per-autoload save

| Option | Description | Selected |
|--------|-------------|----------|
| SaveManager owns all I/O | SaveManager.save_run(), save_meta(), load_run(), load_meta() — one place for all file ops | ✓ |
| Each autoload saves itself | RunData.save(), MetaData.save() — split logic | |
| You decide | Claude picks | |

**User's choice:** SaveManager owns all I/O (recommended)

---

## CardEffect Context Object

### Q1: Context object contents

| Option | Description | Selected |
|--------|-------------|----------|
| Minimalist: caster + target | context.caster + context.target only; effects reach further via signals | ✓ |
| Combat-aware: caster + target + battle_state | Adds hand size, energy left, status effects dict | |
| Full RunData access | Adds context.run_data (relics, deck) | |

**User's choice:** Minimalist: caster + target
**Notes:** Keep the Phase 1 interface clean; richer context can be added in Phase 2 if needed.

---

### Q2: CardEffect as Resource or plain class?

| Option | Description | Selected |
|--------|-------------|----------|
| Resource subclass | Loadable from .tres files; each effect type is its own .gd | ✓ |
| Plain GDScript class | Not loadable from .tres; goes against Resource-for-data pattern | |
| You decide | Claude picks | |

**User's choice:** Resource subclass (recommended)

---

### Q3: DamageEffect implementation

| Option | Description | Selected |
|--------|-------------|----------|
| Flat damage only | `amount: int`; apply() calls context.target.take_damage(amount); no modifiers | ✓ |
| Damage + vulnerable check | Checks for vulnerable status (1.5x multiplier); adds status dependency | |
| You decide | Claude picks | |

**User's choice:** Flat damage only
**Notes:** Status effects don't exist in Phase 1; keep the example simple and self-contained.

---

## Godot Project Scaffolding

### Q1: Who creates the Godot project?

| Option | Description | Selected |
|--------|-------------|----------|
| Phase 1 creates the full project | Generates project.godot, folders, .gitignore, autoload registration | ✓ |
| User creates it manually | User opens Godot, creates project, plan adds scripts on top | |
| Minimal scaffolding only | project.godot + folder structure, no autoload config | |

**User's choice:** Phase 1 creates the full project

---

### Q2: Godot version target

| Option | Description | Selected |
|--------|-------------|----------|
| Godot 4.4 (stable) | CLAUDE.md research targets 4.4+; TileMapLayer available; stable | ✓ |
| Godot 4.3 | Older stable; less recommended | |
| Godot 4.x latest | Cutting edge; higher risk | |

**User's choice:** Godot 4.4 (stable, recommended)

---

### Q3: GUT installation timing

| Option | Description | Selected |
|--------|-------------|----------|
| Install GUT in Phase 1 | Phase 1 success criteria requires GUT tests; install now | ✓ |
| Defer GUT to Phase 2 | Write tests as manual verification only for Phase 1 | |
| You decide | Claude picks | |

**User's choice:** Install GUT in Phase 1 (recommended)

---

## Save Schema Depth

### Q1: RunData schema completeness

| Option | Description | Selected |
|--------|-------------|----------|
| Forward-compatible skeleton | All fields Phase 2–6 will need: hp, max_hp, gold, floor, deck[], relics[], dungeon_seed, status_effects | ✓ |
| Absolute minimum (HP + deck only) | Only what Phase 1's GUT test needs; risk: non-backwards-compatible additions later | |
| You decide | Claude picks | |

**User's choice:** Forward-compatible skeleton (recommended)

---

### Q2: Card/relic storage format in saves

| Option | Description | Selected |
|--------|-------------|----------|
| IDs only | deck = Array[String] of card IDs; CardRegistry translates on load | ✓ |
| Serialized Resources | Store full CardData/RelicData; violates CLAUDE.md best practice | |
| You decide | Claude picks | |

**User's choice:** IDs only (recommended)
**Notes:** Aligns with CLAUDE.md "Do not Store Resource Objects in Save Files".

---

### Q3: Where does CardRegistry live?

| Option | Description | Selected |
|--------|-------------|----------|
| Add CardRegistry as 6th autoload | 6 total: Events, GameState, RunData, MetaData, SaveManager, CardRegistry | ✓ |
| Plain singleton script (non-autoload) | Not globally accessible by default | |
| Phase 1 doesn't need CardRegistry yet | Defer until Phase 2 when card .tres files exist | |

**User's choice:** Add CardRegistry as 6th autoload
**Notes:** Required because ID-based save lookup needs a globally accessible registry at boot. Final autoload count = 6.

---

## Claude's Discretion

None — user made all decisions explicitly.

## Deferred Ideas

- Aseprite Wizard addon — defer to Phase 8 when pixel art is being created
- Phantom Camera — defer to Phase 3 when dungeon map UX is designed
- Dialogue Manager — out of v1 scope entirely
- CardRegistry initial card pool — CardRegistry exists in Phase 1 as an empty registry; card .tres files come in Phase 2+
