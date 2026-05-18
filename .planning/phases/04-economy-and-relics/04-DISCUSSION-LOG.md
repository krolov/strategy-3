# Phase 4: Economy and Relics - Discussion Log

> **Audit trail only.** Do not use as input to planning, research, or execution agents.
> Decisions are captured in CONTEXT.md — this log preserves the alternatives considered.

**Date:** 2026-05-18
**Phase:** 04-economy-and-relics
**Areas discussed:** Relic design and effects, Shop scene and economy values, Card reward flow

---

## Relic Design and Effects

### How should relic passive effects hook into the game?

| Option | Description | Selected |
|--------|-------------|----------|
| Event-driven via Events signals | Relics connect to existing Events signals in RelicRegistry autoload | ✓ |
| Start-of-combat / end-of-combat only | Simpler scope: relics apply buffs only at combat start or end | |
| You decide | Claude picks the architecture | |

**User's choice:** Event-driven via Events signals
**Notes:** Consistent with the existing Events signal bus architecture from Phase 1.

---

### Where should RelicRegistry live?

| Option | Description | Selected |
|--------|-------------|----------|
| New RelicRegistry autoload (7th) | Mirrors CardRegistry exactly — small, focused autoload | ✓ |
| Expand CardRegistry to handle relics too | Fewer autoloads but mixes two concerns | |
| You decide | Claude picks based on project conventions | |

**User's choice:** New RelicRegistry autoload (7th autoload)
**Notes:** Mirrors the CardRegistry pattern exactly.

---

### Which 10 relics for v1?

| Option | Description | Selected |
|--------|-------------|----------|
| Slay the Spire classics adapted | Genre-proven set (Buckler, Coffee Dripper, Gold Nugget, etc.) | |
| Dream Quest style — simpler and stranger | Unique, memorable items closer to Dream Quest feel | |
| Claude designs 10 fitting ones | Claude picks relics balancing with existing mechanics | ✓ |

**User's choice:** Claude designs 10 fitting ones
**Notes:** Relic list to be designed by planner, fitting the strength/weakness/vulnerability/block system and 3-floor format.

---

## Shop Scene and Economy Values

### When the player enters a shop room, how should the shop appear?

| Option | Description | Selected |
|--------|-------------|----------|
| Full scene transition (GameState.Phase.SHOP) | Like combat — DungeonScene triggers transition to ShopScene | ✓ |
| Overlay within DungeonScene | Popup over the dungeon map, no scene transition | |

**User's choice:** Full scene transition
**Notes:** Consistent with combat transition pattern already established in Phase 3.

---

### What should the shop offer, and can the player visit it more than once?

| Option | Description | Selected |
|--------|-------------|----------|
| One visit per run entry, 3-4 cards + 1-2 relics + card removal | Standard approach, contents persist on revisit | ✓ |
| One visit only — consumed on exit | Room cleared after first exit | |
| You decide | Claude picks | |

**User's choice:** One visit per run entry, 3-4 cards + 1-2 relics + card removal
**Notes:** Player can revisit same shop room and see same unsold items.

---

### Economy values and currency name

| Option | Description | Selected |
|--------|-------------|----------|
| Slay the Spire-style (tight economy) | Drops 10-30 cr, cards 50-75 cr, relics 100-150 cr | |
| Generous economy | Drops 15-40 cr, cards 40-60 cr, relics 75-100 cr, removal 50 cr | ✓ |
| You decide | Claude picks for 3-floor format | |

**User's choice:** Generous economy
**Notes:** User also specified currency should NOT be called "gold" — cyberpunk setting preference. Currency renamed to "credits" (abbreviated "cr"). `RunData.gold` → `RunData.credits`.

Currency question:

| Option | Description | Selected |
|--------|-------------|----------|
| Credits (cr) | Classic cyberpunk currency | ✓ |
| Bits | Digital/hacker aesthetic | |
| Data shards | More abstract sci-fi | |

**User's choice:** Credits (cr)

---

## Card Reward Flow

### Post-combat reward scene integration

| Option | Description | Selected |
|--------|-------------|----------|
| Full scene transition (GameState.Phase.REWARD) | RewardScene replaces CombatScene, consistent pattern | ✓ |
| Inline in CombatScene (overlay) | Reward panel within same scene | |
| You decide | Claude picks | |

**User's choice:** Full scene transition
**Notes:** Consistent with shop approach, uses Phase.REWARD already declared in GameState.

---

### Card pool and skip option

| Option | Description | Selected |
|--------|-------------|----------|
| Random from all registered cards, skip allowed | 3 random cards, player can take none | ✓ |
| Random from all registered cards, no skip | Player must pick one | |
| You decide | Claude picks | |

**User's choice:** Random from all registered cards, skip allowed
**Notes:** Thin deck strategy is valid — skip should always be available.

---

### CARD-04: Dungeon card drops

| Option | Description | Selected |
|--------|-------------|----------|
| Some combat rooms drop bonus card (~30%) | Bonus card shown inside RewardScene as 4th option | ✓ |
| Dedicated treasure room type | New room type with card loot, no combat | |
| You decide | Claude picks | |

**User's choice:** Some combat rooms drop bonus card (~30%)
**Notes:** No new room type needed. Bonus card appears as "Floor loot" option in RewardScene alongside the normal 3 choices.

---

## Claude's Discretion

- Exact 10 relic designs (names, effect values, which Events signals they connect to)
- `RelicData` Resource structure (id, relic_name, description, art, trigger_signal, effect_type, effect_value)
- ShopScene UI layout at programmer-art level
- RewardScene UI layout at programmer-art level
- Whether shop card selection uses full CardRegistry pool or shop-specific subset

## Deferred Ideas

- **Full cyberpunk/hacker setting overhaul** — User mentioned "hacker breaks server" theme and "not gold". Currency renamed to 'credits' as first step. Full theme change requires PROJECT.md update — use `/gsd-explore` to evaluate scope.
- **Card tier/rarity system** — Phase 5+ balance concern.
- **Shop price scaling** (card removal gets more expensive) — Phase 5 balance pass.
- **Drag-and-drop for deck viewer** — Phase 8 polish.
- **Relic lore/flavor text** — Phase 8 content pass.
