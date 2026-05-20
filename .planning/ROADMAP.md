# Roadmap: Dream Quest Modern Clone

## Overview

Eight focused phases that build the roguelike deckbuilder from the ground up: a rock-solid Godot 4 foundation, a playable card combat loop validated for fun before the dungeon is wired in, an exploration layer with procedural BSP dungeons, a full in-run economy (gold, shop, relics), card upgrade paths and deck thinning, persistent meta-progression with save/load, the outer UI shell, and finally content authoring (the full card set with pixel art). Each phase delivers one complete, verifiable capability and unblocks the next.

## Phases

**Phase Numbering:**
- Integer phases (1, 2, 3): Planned milestone work
- Decimal phases (2.1, 2.2): Urgent insertions (marked with INSERTED)

Decimal phases appear between their surrounding integers in numeric order.

- [ ] **Phase 1: Foundation** - Autoloads, CardData/CardEffect pattern, save schema, TileMapLayer — the skeleton everything else attaches to
- [ ] **Phase 2: Card Combat Sandbox** - Playable combat loop (FSM, energy, draw/discard, block, enemy intent, 4 status effects); fun-gated before dungeon work begins
- [ ] **Phase 3: Enemy System and Dungeon** - 5+ enemy types with intent patterns, final boss, BSP dungeon with 3 floors, fog of war, room icons, tile movement
- [ ] **Phase 4: Economy and Relics** - Gold drops, card rewards, shop (cards + relics + card removal), 10+ relics with passive effects, deck viewer UI
- [ ] **Phase 5: Card Upgrades and Balance** - Card upgrade system at rest sites, card removal in shop wired to economy, balance pass using pick-rate data
- [x] **Phase 6: Meta-Progression and Save/Load** - Permadeath, unlock flow (cards + relics + permanent buffs), meta currency, death screen, full save/load with two-file system (completed 2026-05-19)
- [x] **Phase 7: UI Shell** - Main menu with New Run / Continue / Progression, meta-progression screen showing unlocks (completed 2026-05-20)
- [ ] **Phase 8: Content and Polish** - All 20-30 card .tres files authored and tuned, pixel art integrated, screen transitions, audio

## Phase Details

### Phase 1: Foundation
**Goal**: The project skeleton is in place — autoloads, card data model, save schema, and TileMapLayer conventions — so that every subsequent phase builds on a stable, non-reworkable base.
**Depends on**: Nothing (first phase)
**Requirements**: FOUN-01, FOUN-02, FOUN-03, FOUN-04, FOUN-05
**Success Criteria** (what must be TRUE):
  1. Five focused autoloads (Events, GameState, RunData, MetaData, SaveManager) exist and boot without errors; no autoload exceeds 300 lines; no logic lives inside them
  2. A CardData resource can be loaded from a .tres file and `deep_duplicate()` produces a new instance with a different `get_instance_id()` — verified by a GUT test
  3. A CardEffect subclass can be instantiated and its `apply(context)` method called without error — one concrete effect type (DamageEffect) exists as a working example
  4. The two-file save schema (run.tres / meta.tres) is defined and SaveManager stubs can write and read back a minimal RunData object without corruption
  5. A TileMapLayer node renders a test tile map in-editor; no deprecated TileMap node is used anywhere in the project
**Plans**: 7 plans
Plans:
- [x] 01-01-PLAN.md — Project scaffold: project.godot, autoload registration, .gitignore, .gutconfig.json
- [x] 01-02-PLAN.md — GUT 9.6.0 addon install (addons/gut/)
- [x] 01-03-PLAN.md — All 6 autoload stubs: Events, GameState, RunData, MetaData, SaveManager, CardRegistry
- [x] 01-04-PLAN.md — Card Resource model: CardData, CardEffect (abstract), DamageEffect (concrete example)
- [x] 01-05-PLAN.md — Save schema GUT test: full round-trip verification for SaveManager
- [x] 01-06-PLAN.md — TileMapLayer test scene (FOUN-05 grep gate + human verify)
- [x] 01-07-PLAN.md — GUT unit tests: test_card_data.gd + test_damage_effect.gd + full suite run

### Phase 2: Card Combat Sandbox
**Goal**: A playable card combat loop exists in isolation — player can draw cards, spend energy, play cards against a stub enemy, and the turn sequence advances correctly through an explicit FSM. The loop is validated as fun by external players before the dungeon is built.
**Depends on**: Phase 1
**Requirements**: COMB-01, COMB-02, COMB-03, COMB-04, COMB-05, COMB-06, COMB-07, CARD-02, UI-02
**Success Criteria** (what must be TRUE):
  1. A combat scene runs end-to-end: player draws cards, spends energy to play them, ends turn, stub enemy acts, next player turn begins — all driven by an explicit FSM with named states (PLAYER_TURN, CARD_RESOLVE, ENEMY_INTENT, ENEMY_TURN, STATUS_PHASE, COMBAT_END)
  2. Playing a card costs the correct energy; energy refills at turn start; playing a card when energy is insufficient is visually rejected
  3. Deck cycles correctly: draw from draw pile, played/discarded cards go to discard pile, empty draw pile shuffles discard back in
  4. Enemy displays a visible intent icon and value (attack / block / debuff) before its turn executes
  5. All 4 status effects (Strength, Weakness, Vulnerability, Block) apply, stack by counter, and expire correctly; Block resets at turn start
**Plans**: 6 plans
Plans:
- [x] 02-01-PLAN.md — CardEffect subclasses: BlockEffect, StrengthEffect, WeaknessEffect, VulnerabilityEffect
- [x] 02-02-PLAN.md — EnemyData Resource + CombatLogic helper + strike.tres + defend.tres + CardRegistry._ready()
- [x] 02-03-PLAN.md — GUT unit tests: test_combat_logic.gd + test_card_resources.gd
- [x] 02-04-PLAN.md — CardUI component: card_ui.tscn + card_ui.gd
- [x] 02-05-PLAN.md — CombatScene FSM: combat_scene.gd full battle loop + test_combat_fsm.gd
- [x] 02-06-PLAN.md — Combat scene assembly: combat_scene.tscn UI layout + wiring + D-12 fun gate
**UI hint**: yes

### Phase 3: Enemy System and Dungeon
**Goal**: A three-floor BSP dungeon is explorable with tile-based movement, fog of war, and room type routing; 5+ enemy types and a final boss with distinct intent patterns are available to populate combat rooms.
**Depends on**: Phase 2
**Requirements**: COMB-08, COMB-09, DUNG-01, DUNG-02, DUNG-03, DUNG-04, DUNG-05, DUNG-06, UI-03
**Success Criteria** (what must be TRUE):
  1. The dungeon generator produces a connected map of rooms and corridors using BSP; rooms are never smaller than 4x4 tiles; no room is isolated
  2. The player navigates three floors tile-by-tile (top-down view); entering a staircase/portal transitions to a freshly generated next floor
  3. Unexplored rooms are hidden by fog of war; room-type icons (combat, shop, rest, boss) are visible before entering
  4. At least 5 enemy types exist, each with a distinct intent cycle; entering a combat room starts a CombatScene with the correct enemy
  5. A final boss room exists on floor 3 with a unique multi-phase intent pattern; defeating it ends the run in victory
  6. The dungeon screen shows the current floor layout (or mini-map) so the player can orient themselves
**Plans**: 6 plans
Plans:
- [x] 03-01-PLAN.md — Foundation fixes: GameState.pending_enemy, EnemyData.phases, combat_scene.gd return path, dungeon_tileset.tres
- [x] 03-02-PLAN.md — BSPGenerator headless class + GUT tests (wave 0, independent)
- [x] 03-03-PLAN.md — New combat intent types (vulnerability, strength_buff, multi_attack, attack_and_block) + boss phase logic + tests
- [x] 03-04-PLAN.md — 6 enemy .tres data files (5 regular + dungeon_boss) + test_enemy_data_phases.gd
- [x] 03-05-PLAN.md — DungeonScene: scene tree + full controller (TileMapLayer, fog, movement, room routing, HUD)
- [x] 03-06-PLAN.md — Human verification: full dungeon exploration + combat flow + boss phase telegraph
**UI hint**: yes

### Phase 03.1: fix dungeon grid layout, enemy intent visibility during player turn, and movement (INSERTED)

**Goal:** Three targeted bug fixes: room icons positioned at correct world coordinates; enemy intent visible during PLAYER_TURN; player movement works with custom input actions that bypass GUI focus routing.
**Requirements**: DUNG-04, DUNG-06, COMB-06
**Depends on:** Phase 3
**Status:** complete
**Plans:** 3/3 plans executed

Plans:
- [x] 03.1-01-PLAN.md — Room icon fix: Node2D.new() + Label-only icons + Wave 0 tests (dungeon_scene.gd)
- [x] 03.1-02-PLAN.md — Enemy intent fix: extract _refresh_intent_display() + call at PLAYER_TURN start (combat_scene.gd)
- [x] 03.1-03-PLAN.md — Movement fix: KEY_* keycode match + atlas-coord wall collision + human verified

### Phase 4: Economy and Relics
**Goal**: The in-run economy loop is complete — enemies drop credits, post-combat rewards offer card choices, the shop sells cards and relics and removes cards, and relics with real passive effects are active during runs.
**Depends on**: Phase 3
**Requirements**: ECON-01, ECON-02, ECON-03, RELI-01, RELI-02, RELI-03, CARD-03, CARD-04, UI-04
**Success Criteria** (what must be TRUE):
  1. Killing an enemy awards credits; the credit amount is visible in the combat UI and persists in RunData
  2. After winning a combat the player is shown a RewardScene with 3 card choices; selecting one adds the card to the deck (via deep_duplicate())
  3. The shop offers 3-4 cards for purchase, 1-2 relics for purchase, and a card-removal service; all costs are deducted from credits correctly
  4. At least 10 unique relics exist as .tres files; equipping a relic activates its passive effect during combat (e.g., starting each fight with extra Block)
  5. Relic icons with tooltips are visible in the dungeon and combat UIs during the run
  6. The player can view their full current deck at any time during a run via a deck viewer
**Plans**: 9 plans
Plans:
- [x] 04-01-PLAN.md — GUT test scaffolds: test_relic_registry.gd + test_economy.gd (Wave 0, RED)
- [x] 04-02-PLAN.md — Infrastructure: RunData.gold→credits rename + CardRegistry.get_all_ids() + GameState.pending_loot_card_id + RelicRegistry stub autoload
- [x] 04-03-PLAN.md — RelicData resource + RelicRegistry full implementation + 10 relic .tres files
- [x] 04-04-PLAN.md — 6 additional card .tres files + CardRegistry expansion (pool for rewards/shop)
- [x] 04-05-PLAN.md — RewardScene (tscn + gd) + CombatScene REWARD routing + DungeonScene floor loot flag
- [x] 04-06-PLAN.md — ShopScene (tscn + gd) + DungeonScene shop room wiring
- [x] 04-07-PLAN.md — CombatScene HUD: CreditsLabel + RelicRow + DeckViewerLayer + RelicRegistry hooks
- [x] 04-08-PLAN.md — DungeonScene HUD: CreditsLabel + RelicRow + DeckViewerLayer
- [ ] 04-09-PLAN.md — Human verification: end-to-end economy + relic + deck viewer loop
**UI hint**: yes

### Phase 5: Card Upgrades and Balance
**Goal**: Each card has an upgraded variant accessible at rest sites; card removal is wired into the shop economy; pick-rate data from Phase 2's logging hook is reviewed and cards are rebalanced.
**Depends on**: Phase 4
**Requirements**: CARD-05, CARD-06
**Success Criteria** (what must be TRUE):
  1. A rest site room offers the player the choice to upgrade one card in their deck; the upgraded version has visibly improved stats or text and is stored as a distinct CardData instance
  2. The shop's card-removal service successfully removes the selected card from the deck and deducts the correct gold cost; the deck viewer reflects the change immediately
  3. No single card dominates pick-rate data to the point of making all other cards irrelevant (assessed via logged metrics from Phase 2's hook)
**Plans**: 5 plans

Plans:
- [x] 05-01-PLAN.md — Wave 0: Scaffold 3 GUT test files (overlay merge, RunStats, RestScene deck mutation) — 22 RED tests total
- [x] 05-02-PLAN.md — CardRegistry overlay merge + GameState.Phase.REST + 8 .upgrade.tres files (CARD-05)
- [x] 05-03-PLAN.md — RunStats autoload (8th) + Events.run_ended emit + RunData.reset_for_new_run hook + project.godot registration (CARD-05)
- [x] 05-04-PLAN.md — RestScene (.tscn + .gd) + DungeonScene rest routing + human-verified end-to-end loop (CARD-05)
- [x] 05-05-PLAN.md — CARD-06 verification (regression smoke + credit-block and deck-viewer manual smoke checks) (CARD-06)

### Phase 6: Meta-Progression and Save/Load
**Goal**: Permadeath is enforced, cross-run unlocks (new cards, new relics, permanent minor buffs) are earned via meta currency, both save files are fully implemented, and the death screen shows run statistics plus earned currency.
**Depends on**: Phase 5
**Requirements**: META-01, META-02, META-03, META-04, META-05, META-06
**Success Criteria** (what must be TRUE):
  1. Dying ends the run: run.tres is deleted, in-run progress is wiped, and the player is returned to the main menu — no run state leaks between runs
  2. Meta currency is awarded after each run based on floors reached and bosses defeated; the amount is shown on the death screen alongside floor, deck contents, and kill count
  3. Spending meta currency in the meta menu permanently adds new cards to the card pool and new relics to the relic pool for future runs
  4. Up to 5 permanent stat buffs (e.g., +2 max HP, +1 starting gold) are purchasable; their total effect stays within design cap
  5. Quitting mid-run and relaunching restores the run exactly from the last room transition (run.tres restore path works); launching with no active run shows correct UI state
**Plans**: 5 plans

Plans:
- [x] 06-01-PLAN.md — MetaData data_fragments + BUFF_CATALOG + mutation API + SaveManager schema extension + GUT tests (META-02/03/04/05)
- [x] 06-02-PLAN.md — RunData permanent buffs + RunStats kills_this_run + Registry get_unlocked_pool + 13 placeholder .tres + .tres smoke test + GUT tests (META-02/03/04)
- [x] 06-03-PLAN.md — GameState mid-run save trigger + main_scene Continue routing + _resolve_continue_routing helper + GUT tests (META-01/05)
- [x] 06-04-PLAN.md — Combat _finalize_run permadeath flow + RunSummaryScene + buff_starting_card_draw consumer + integration test (META-01/04/05/06)
- [x] 06-05-PLAN.md — Picker rewire to get_unlocked_pool (reward/shop/dungeon treasure loot, D-U-04) + buff_starting_relic consumer in DungeonScene._ready (D-B-03) + GUT tests (META-02/03/04)

### Phase 7: UI Shell
**Goal**: The outer game shell is complete — a main menu navigates to new/continued runs and the progression screen, and the meta-progression screen displays what has been unlocked and what is available to unlock.
**Depends on**: Phase 6
**Requirements**: UI-01, UI-05
**Success Criteria** (what must be TRUE):
  1. The main menu presents "New Run", "Continue" (greyed out when no active run.tres exists), and "Progression" buttons; each routes to the correct scene
  2. Starting a new run when run.tres exists prompts a confirmation before overwriting
  3. The meta-progression screen displays all unlockable cards and relics grouped by unlock status (locked / unlocked), shows current meta currency balance, and allows purchasing available unlocks
**Plans**: 4 plans
Plans:
- [x] 07-01-PLAN.md — Wave 0 GUT test scaffolds: test_main_scene_new_run_flow.gd + test_progression_scene_filter.gd
- [x] 07-02-PLAN.md — Extend main_scene.tscn + main_scene.gd: ContinueButton, ProgressionButton, ConfirmationDialog (UI-01)
- [x] 07-03-PLAN.md — New progression_scene.tscn + progression_scene.gd: TabContainer + purchase rows + affordability (UI-05)
- [x] 07-04-PLAN.md — Human verification: full menu flow + progression screen purchase loop
**UI hint**: yes

### Phase 8: Content and Polish
**Goal**: All 20-30 unique card .tres files are authored with tuned values and pixel art; the full run from floor 1 through the final boss is playable as a shippable v1 experience.
**Depends on**: Phase 7
**Requirements**: CARD-01
**Success Criteria** (what must be TRUE):
  1. At least 20 unique cards exist as .tres files with final pixel art, correct cost/effect values, and upgrade variants; all play correctly in combat without errors
  2. A full run (3 floors + final boss) can be completed from the main menu with no scene crashes, no save corruption, and no softlocks
  3. The game loop from new run to death (or victory) to death screen to meta menu to new run completes without errors in at least 3 consecutive test runs
**Plans**: 7 plans
Plans:
- [x] 08-01-PLAN.md — Wave 0: GUT test scaffolds (test_card_resources_phase8.gd, test_unlockable_card_authored.gd, test_heal_effect.gd, test_draw_effect.gd — all RED)
- [x] 08-02-PLAN.md — Effect infrastructure: HealEffect + DrawEffect subclasses + combat_scene.gd draw_fn context patch
- [x] 08-03-PLAN.md — Content authoring: 8 unlockable card stubs + 5 unlockable relic stubs populated with real designs
- [x] 08-04-PLAN.md — New cards: 4 new .tres + 4 upgrade .tres + CardRegistry / MetaData / ProgressionScene extension (20 total cards)
- [ ] 08-05-PLAN.md — Progression scene real names (D-D-01 resolved) + WR-01/WR-02 fixes
- [ ] 08-06-PLAN.md — CardUI ArtRect → TextureRect null-safe swap for pixel art support
- [ ] 08-07-PLAN.md — Human verification: 3 consecutive full-run loops + deferred Phase 5 smokes (rest loop UAT, shop credit-block, deck viewer sync)

## Progress

**Execution Order:**
Phases execute in numeric order: 1 → 2 → 3 → 4 → 5 → 6 → 7 → 8

| Phase | Plans Complete | Status | Completed |
|-------|----------------|--------|-----------|
| 1. Foundation | 0/7 | Not started | - |
| 2. Card Combat Sandbox | 0/6 | Not started | - |
| 3. Enemy System and Dungeon | 0/6 | Not started | - |
| 4. Economy and Relics | 0/9 | Not started | - |
| 5. Card Upgrades and Balance | 0/TBD | Not started | - |
| 6. Meta-Progression and Save/Load | 5/5 | Complete    | 2026-05-19 |
| 7. UI Shell | 4/4 | Complete   | 2026-05-20 |
| 8. Content and Polish | 0/7 | Not started | - |
