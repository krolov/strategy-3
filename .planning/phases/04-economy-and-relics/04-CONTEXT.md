# Phase 4: Economy and Relics - Context

**Gathered:** 2026-05-18
**Status:** Ready for planning

<domain>
## Phase Boundary

Complete the in-run economy loop: enemies drop credits after death, a post-combat RewardScene offers 1-of-3 card choices (with skip), the shop room sells cards + relics + card removal for credits, 10 unique relics with event-driven passive effects are implemented via a new RelicRegistry autoload, and the deck viewer UI (UI-04) lets the player inspect their current deck during a run.

No meta-progression (Phase 6), no card upgrades (Phase 5), no new dungeon room types beyond the existing BSP set. Shop and treasure card drops hook into the existing shop room type and combat flow.

</domain>

<decisions>
## Implementation Decisions

### Relic Design and Architecture (RELI-01, RELI-02)

- **D-R-01:** Relic passive effects are **event-driven via Events signals**. Relics connect to the existing Events signal bus (e.g., `combat_ended`, `card_played`, `room_entered`) in the RelicRegistry autoload at boot. No polling — pure signal-driven side effects.
- **D-R-02:** **New RelicRegistry autoload (7th autoload)**, mirroring CardRegistry exactly: `scripts/autoloads/RelicRegistry.gd`, `get_relic(id: String) -> RelicData`, `_ready()` preloads all `data/relics/*.tres` files. `RunData.relics` already stores IDs — RelicRegistry looks up the Resource by ID.
- **D-R-03:** **Claude designs 10 relics** fitting the existing mechanics (strength/weakness/vulnerability/block status system, 3-floor format, 2-card starter deck expanding during the run). Planner produces the specific list of 10 with effect values.

### Shop Scene and Economy (ECON-01, ECON-02, ECON-03)

- **D-S-01:** Shop is a **full scene transition** — `GameState.transition_to(Phase.SHOP, "res://scenes/shop/shop_scene.tscn")`. Consistent with the combat flow pattern already established. After purchasing, shop transitions back to `GameState.transition_to(Phase.DUNGEON, "res://scenes/dungeon/dungeon_scene.tscn")`.
- **D-S-02:** Shop contents are **generated once per floor using the dungeon seed** (seeded RNG). Shop room is NOT cleared on exit — player can revisit and see the same items (unsold items remain). Shop offers: **3–4 cards for purchase**, **1–2 relics for purchase**, and **a card removal service**. All costs deducted from `RunData.credits`.
- **D-S-03:** **Generous economy values:**
  - Enemy credit drops: 15–40 cr (seeded random per enemy type)
  - Card purchase cost: 40–60 cr
  - Relic purchase cost: 75–100 cr
  - Card removal service: 50 cr (fixed, does not scale in Phase 4)
- **D-S-04:** **Currency renamed from `gold` to `credits`** (abbreviated `cr` in UI). `RunData.gold` → `RunData.credits` in Phase 4. All UI labels updated. This is a Phase 4 task — downstream agents must rename the field and all references.

### Card Reward Flow (CARD-03, CARD-04)

- **D-CR-01:** Post-combat reward is a **full scene transition** — `GameState.transition_to(Phase.REWARD, "res://scenes/reward/reward_scene.tscn")`. CombatScene emits `Events.combat_ended(true)` → DungeonScene triggers transition to RewardScene → after card selection (or skip) → back to DungeonScene.
- **D-CR-02:** **3 random cards from the full CardRegistry pool** are offered. Player can **skip** ("None" option) and take no card. Duplicates allowed if the pool is small. `deep_duplicate()` is called on the selected card before adding to `RunData.deck`.
- **D-CR-03:** **CARD-04 (dungeon card drops):** ~30% of combat rooms also contain a bonus card pickup, shown **inside the existing RewardScene** as a 4th option (labelled "Floor loot"). No new room type needed. The bonus card is selected by seeded RNG from a subset of cards. The 30% chance is determined when the floor is generated.

### Deck Viewer (UI-04)

- **D-DV-01:** Deck viewer is a **button in the HUD** of both DungeonScene and CombatScene (programmer art — simple Label button "Deck"). Pressing it opens a **CanvasLayer overlay panel** listing all cards in `RunData.deck` by name and cost. No scene transition needed — this is pure UI overlay, not a game state change. Press again (or press Escape) to close.

### Claude's Discretion

- Exact 10 relic designs (names, effect values, which Events signals they connect to)
- `RelicData` Resource structure (analogous to `CardData`: `id`, `relic_name`, `description`, `art`, `effect_trigger: String`, `effect_value: int`)
- ShopScene UI layout at programmer-art level (colored panels, Label nodes — no pixel art)
- RewardScene UI layout at programmer-art level
- Whether shop card selection uses the same `data/cards/` pool as CardRegistry or a shop-specific subset

</decisions>

<canonical_refs>
## Canonical References

**Downstream agents MUST read these before planning or implementing.**

### Architecture Decisions
- `CLAUDE.md` — Primary architecture reference. Sections: §Scene Architecture (Resource vs Scene), §Card System Patterns, §Save/Load, §Card Registry Pattern.
- `.planning/phases/01-foundation/01-CONTEXT.md` — All 6 autoloads, Events signals API (combat_ended, card_played, room_entered, player_died), GameState.Phase enum, RunData fields, save schema. Phase 4 adds `credits` field (rename from `gold`) and RelicRegistry (7th autoload).
- `.planning/phases/02-card-combat-sandbox/02-CONTEXT.md` — CardEffect.apply(context) pattern. RelicData effects mirror CardEffect architecture but trigger on Events signals, not card play.
- `.planning/phases/03-enemy-system-and-dungeon/03-CONTEXT.md` — DungeonScene room types, shop room already exists in ROOM_ICON_LABELS. Phase 4 adds handling for shop room entry (trigger transition to ShopScene).

### Requirements
- `.planning/REQUIREMENTS.md` §Economy — ECON-01, ECON-02, ECON-03: credit drops, shop content, card removal.
- `.planning/REQUIREMENTS.md` §Relics — RELI-01, RELI-02, RELI-03: RelicData, 10+ unique relics, relic UI.
- `.planning/REQUIREMENTS.md` §Cards — CARD-03, CARD-04: RewardScene (pick 1 of 3), dungeon card drops.
- `.planning/REQUIREMENTS.md` §UI/UX — UI-04: deck viewer during run.
- `.planning/ROADMAP.md` §Phase 4 — goal, success criteria (6 criteria to verify).

### Existing Code (Phase 3 outputs)
- `scripts/autoloads/RunData.gd` — `gold` field to rename → `credits`. `relics: Array[String]` already present. `reset_for_new_run()` must be updated.
- `scripts/autoloads/GameState.gd` — `Phase.SHOP` and `Phase.REWARD` already declared. `transition_to()` handles all scene changes.
- `scripts/autoloads/CardRegistry.gd` — `get_card(id)` → RelicRegistry mirrors this pattern exactly.
- `scripts/autoloads/Events.gd` — `combat_ended(victory)`, `card_played(card_data)`, `room_entered(room_id, room_type)` already declared.
- `scenes/dungeon/dungeon_scene.gd` — Shop room type already in `ROOM_ICON_LABELS` ("$") and `ROOM_ICON_COLORS`. Entry routing (`_handle_room_entry`) needs a case for `"shop"` → transition to ShopScene.
- `scripts/resources/card_data.gd` — Template for RelicData structure.
- `data/cards/strike.tres`, `data/cards/defend.tres` — Template .tres format for new card and relic .tres files.

</canonical_refs>

<code_context>
## Existing Code Insights

### Reusable Assets
- `scripts/autoloads/CardRegistry.gd` — Copy structure verbatim for `RelicRegistry.gd`. Same pattern: Dictionary, `_ready()` preloads, `get_X(id)` lookup.
- `scenes/combat/combat_scene.gd:_on_restart_timer_timeout()` — After combat victory this fires; Phase 4 adds credit award logic here and triggers transition to RewardScene.
- `scenes/dungeon/dungeon_scene.gd:_handle_room_entry()` — Already routes `"combat"` and `"staircase"` rooms. Phase 4 adds `"shop"` case.
- `scripts/resources/card_data.gd` — Template for `scripts/resources/relic_data.gd` (same @export pattern, add `effect_trigger` and `effect_value` fields).

### Established Patterns
- Resources hold data, Scenes hold presentation — `RelicData` = Resource (.tres), `RelicUI` slot = visual node in HUD (Label + Tooltip).
- `deep_duplicate()` on every card added to deck via RewardScene — never the raw registry resource.
- `RunData.relics` stores IDs only — never RelicData Resource objects (mirrors `RunData.deck` pattern).
- All scene transitions via `GameState.transition_to()` — RewardScene and ShopScene follow this.
- Seeded RNG for all procedural content: shop contents and bonus card drops use `RunData.dungeon_seed + floor_number` as seed base.

### Integration Points
- `CombatScene` → `RewardScene`: `Events.combat_ended(true)` triggers DungeonScene, which sets `GameState.transition_to(REWARD, ...)`. RewardScene reads `RunData.deck` length and `CardRegistry` pool to select 3 random cards.
- `DungeonScene` → `ShopScene`: shop room entry triggers `GameState.transition_to(SHOP, ...)`. ShopScene reads `RunData.credits` and generates shop inventory using seeded RNG.
- `RelicRegistry` → `CombatScene` and `DungeonScene`: relic effects connect to `Events` signals in `RelicRegistry._ready()`. When a relic is active (`RunData.relics` contains its ID), its effect fires on the connected signal.
- `RunData.credits` (renamed from `gold`) — CombatScene awards credits on enemy death; ShopScene deducts on purchase.

</code_context>

<specifics>
## Specific Ideas

- `RunData.gold` → `RunData.credits` rename must be done atomically in one plan — `reset_for_new_run()`, `populate_from_save()`, and all scene references update together. Downstream agents: grep for `gold` in all .gd files and rename.
- Currency abbreviation "cr" used in all UI labels: e.g., "Credits: 45 cr" or just "45 cr" next to a coin icon placeholder (colored rectangle).
- RelicData structure suggestion: `@export var id: String`, `@export var relic_name: String`, `@export var description: String`, `@export var art: Texture2D`, `@export var trigger_signal: String`, `@export var effect_type: String`, `@export var effect_value: int`. The `trigger_signal` matches an Events signal name; RelicRegistry connects a lambda to it when the relic is active.
- RewardScene: three CardUI nodes (reusing the existing `scenes/combat/card_ui.tscn`) + "Skip" button + optional "Floor loot" 4th card. Return to dungeon via `GameState.transition_to(DUNGEON, ...)`.
- Deck viewer: `CanvasLayer` with `z_index` = 100, toggled by a "Deck (N)" button where N = current deck size. Lists all cards as Label rows ("[Strike] 1 cr · Deal 6 dmg"). Available in both DungeonScene and CombatScene HUDs.
- Shop card prices: seeded random within 40–60 range per card. Relic prices: seeded random within 75–100 range per relic.

</specifics>

<deferred>
## Deferred Ideas

- **Full cyberpunk/hacker setting overhaul** — User mentioned wanting a hacker-breaks-server theme. Currency renamed to 'credits' as a first step. Full setting change (enemy names, art style direction, narrative) is a project-level decision requiring PROJECT.md update and stakeholder confirmation. Use `/gsd-explore` after Phase 4 is planned to evaluate full scope.
- **Card tier/rarity system** (for weighted reward pools) — Current pool is random from all cards. A rarity system (common/uncommon/rare) would improve reward balance but is a Phase 5+ balance concern.
- **Shop price scaling** (card removal gets more expensive) — Standard in Slay the Spire. Deferred to Phase 5 balance pass.
- **Drag-and-drop for deck viewer** — Re-ordering cards in the deck viewer. Phase 8 polish.
- **Relic lore text** — Flavor text on relics. Phase 8 content pass.

</deferred>

---

*Phase: 4-Economy-and-Relics*
*Context gathered: 2026-05-18*
