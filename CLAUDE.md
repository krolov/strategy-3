<!-- GSD:project-start source:PROJECT.md -->
## Project

**Dream Quest Modern Clone**

Современный рогалик-дечбилдер, вдохновлённый Dream Quest. Игрок ходит по процедурно-генерируемому данжеону (BSP), собирает колоду карт и сражается с врагами в пошаговых боях. Проект строится на Godot 4.x с пиксельной графикой.

**Core Value:** Затягивающий цикл «исследование лабиринта → сбор карт → победа боссов» с permadeath и meta-progression, который мотивирует начать новый забег сразу после смерти.

### Constraints

- **Tech Stack:** Godot 4.x — уже выбрано, менять не планируется
- **Art:** Pixel art создаётся разработчиком — темп добавления контента ограничен скоростью рисования
- **Scope v1:** 1 класс, 20–30 карт, 3 этажа — не расширять до стабилизации механик
<!-- GSD:project-end -->

<!-- GSD:stack-start source:research/STACK.md -->
## Technology Stack

## Engine & Language
- The `@export` annotation system and `Resource` base class integrate more naturally with GDScript than C#
- All reference roguelike deckbuilder projects in the ecosystem (guladam/deck_builder_tutorial, Slay-The-Robot) are 100% GDScript
- Mixing GDScript and C# in one project creates toolchain friction with no benefit for a solo developer
- GDScript is faster to iterate on for solo/small teams; runtime performance is not a bottleneck for a 2D turn-based card game
## Scene Architecture
### The Core Rule: Resources Hold Data, Scenes Hold Presentation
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
### Autoload Singletons (Three Only)
## Card System Patterns
### CardData Resource
# scripts/resources/card_data.gd
### EffectData Resource (Composable Effects)
# scripts/resources/effect_data.gd
### CardUI Scene
# scenes/battle/card_ui.gd
### Deck, Hand, and Discard
# scripts/autoloads/RunState.gd
### Battle State Machine
## Dungeon Generation
### Implementation Approach
### TileMapLayer (Not TileMap)
### Dungeon Map Navigation (Dream Quest Style)
## Save/Load (Meta-Progression)
### Two Distinct Save Concerns
| Save Type | What | When | Where |
|---|---|---|---|
| Run state | Current deck, HP, gold, floor, relics, dungeon seed | On quit mid-run, every floor transition | `user://run_state.sav` |
| Meta progression | Unlocked cards/relics, permanent buffs, stats | After every run ends (win or death) | `user://meta.sav` |
### Recommended Approach: FileAccess + var_to_bytes
# Saving meta progress
### Card Registry Pattern
# scripts/autoloads/CardRegistry.gd (fourth autoload, small and focused)
## Recommended Addons/Plugins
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
## What NOT To Use
### Do Not Use C#
### Do Not Use TileMap (deprecated)
### Do Not Model Cards as Scenes
### Do Not Store Resource Objects in Save Files
### Do Not Use `await` on Long-Lived Signals in Freed Nodes
### Do Not Over-Engineer the Enemy AI
### Do Not Add Multiplayer Architecture
### Do Not Use Godot's Built-In Random Without Seeding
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
<!-- GSD:stack-end -->

<!-- GSD:conventions-start source:CONVENTIONS.md -->
## Conventions

Conventions not yet established. Will populate as patterns emerge during development.
<!-- GSD:conventions-end -->

<!-- GSD:architecture-start source:ARCHITECTURE.md -->
## Architecture

Architecture not yet mapped. Follow existing patterns found in the codebase.
<!-- GSD:architecture-end -->

<!-- GSD:skills-start source:skills/ -->
## Project Skills

No project skills found. Add skills to any of: `.claude/skills/`, `.agents/skills/`, `.cursor/skills/`, `.github/skills/`, or `.codex/skills/` with a `SKILL.md` index file.
<!-- GSD:skills-end -->

<!-- GSD:workflow-start source:GSD defaults -->
## GSD Workflow Enforcement

Before using Edit, Write, or other file-changing tools, start work through a GSD command so planning artifacts and execution context stay in sync.

Use these entry points:
- `/gsd-quick` for small fixes, doc updates, and ad-hoc tasks
- `/gsd-debug` for investigation and bug fixing
- `/gsd-execute-phase` for planned phase work

Do not make direct repo edits outside a GSD workflow unless the user explicitly asks to bypass it.
<!-- GSD:workflow-end -->



<!-- GSD:profile-start -->
## Developer Profile

> Profile not yet configured. Run `/gsd-profile-user` to generate your developer profile.
> This section is managed by `generate-claude-profile` -- do not edit manually.
<!-- GSD:profile-end -->
