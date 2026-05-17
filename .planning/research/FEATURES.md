# FEATURES.md — Roguelike Deckbuilder Features

**Domain:** Roguelike deckbuilder (Dream Quest-style)
**Researched:** 2026-05-17
**Confidence:** HIGH (cross-verified across Wikipedia, Game Developer, community analysis, and genre reference games)

---

## Table Stakes

Features that every player of the genre expects. Absence of any of these causes immediate abandonment.

| Feature | Why Expected | Complexity | v1 Scope | Dependencies |
|---------|--------------|------------|----------|--------------|
| Turn-based card combat | Core genre mechanic — this IS the game | High | Yes | Card data model, hand/draw/discard piles |
| Draw/play/discard cycle per turn | Universal card game convention since Magic: The Gathering | Medium | Yes | Card combat system |
| Energy/mana system per turn | Prevents playing entire hand; forces prioritization — every genre entry has this | Low | Yes | Card combat system |
| Player HP + enemy HP display | Moment-to-moment survival clarity | Low | Yes | Combat UI |
| Permadeath on HP=0 | Defines roguelike half of the genre — no permadeath = different genre | Low | Yes | Save/run state |
| Procedural dungeon per run | No two runs identical — table stakes for "roguelike" label | High | Yes (BSP) | Dungeon generator |
| Card reward after combat | Primary deckbuilding loop — this IS how the deck grows | Low | Yes | Card pool, combat resolution |
| Starting deck | Player has something to fight with immediately | Low | Yes | Card data model |
| Multiple floor structure with boss | Genre convention: acts/floors with climactic boss fight | Medium | Yes (3 floors + boss) | Dungeon generator, enemy system |
| Enemy intent display | Tells player what enemy will do next turn — transparency prevents "it felt unfair" death; Slay the Spire made this standard | Medium | Yes | Enemy AI, combat UI |
| Status effects (buffs/debuffs) | Block, Strength, Weak, Vulnerable etc. — cards reference these keywords, depth comes from interactions | Medium | Yes | Card combat system |
| Block/defense mechanic | Counter to damage — without it, combat is binary attack spam | Low | Yes | Combat system |
| In-run shop for cards/relics | Explicit in PROJECT.md; genre standard since Dream Quest's in-dungeon headshrinker | Medium | Yes | Gold economy, card/relic pool |
| Relics as passive run modifiers | Every major genre entry uses this pattern; transforms a run's feel without code complexity | Medium | Yes | Relic data model, event hooks |
| Gold economy | Enables shop, creates choice between fighting for gold vs risk avoidance | Low | Yes | Enemy drop system |
| Deck viewable during run | Player must be able to see current deck contents at any time | Low | Yes | UI |

---

## Differentiators

Features not universally expected but that make a v1 worth playing over alternatives. These are competitive advantages or the specific "why this game" hook.

| Feature | Value Proposition | Complexity | v1 Scope | Dependencies | Notes |
|---------|-------------------|------------|----------|--------------|-------|
| BSP dungeon as spatial exploration | Dream Quest's defining trait vs Slay the Spire's node-map — player walks a maze, fog-of-war reveals map tile by tile, creating tension | High | Yes | BSP generator, tile map, fog-of-war | This IS the v1 differentiator vs Slay the Spire clones |
| Pixel art with readable clarity | Dream Quest had ASCII; this game's stated upgrade is "normal pixel art + improved UX" — visual identity matters in a saturated market (860+ deckbuilders on Steam) | Medium (ongoing) | Yes | Sprite pipeline | Bottleneck: art speed |
| Meta-progression: card unlocks | Expand pool of cards available across runs — players unlock new cards, not power; preserves run fairness | Medium | Yes | Persistent save, card pool |
| Meta-progression: relic unlocks | Same philosophy — breadth not power | Low | Yes | Persistent save, relic pool |
| Meta-progression: permanent buffs | Small starting bonuses (e.g. +1 max HP) — controversial but motivating for casual players; keep modest | Medium | Yes | Persistent save, buff system |
| Card upgrade system (in-run) | Upgrading cards at rest sites gives build expression beyond adding new cards — Slay the Spire proved this is critical for depth | Medium | Recommended (not in PROJECT.md active list) | Rest site room, card data model | Should be added to scope |
| Card removal service (in-run) | Deck thinning is a strategic layer; without it, deck bloats and build identity dilutes — Slay the Spire optimal deck is 18-22 cards | Low | Recommended (not in PROJECT.md active list) | Shop or dedicated room | Could be part of shop |
| Fog-of-war dungeon reveal | Dream Quest's signature tension mechanic — unknown encounters create risk-reward decisions | Medium | Yes (implied by BSP navigation) | Tile map, BSP generator |
| Room type variety beyond combat | Treasure rooms, event/mystery rooms, rest rooms — breaks combat monotony, adds narrative texture | Medium | Recommended | Room type router, event scripting |
| Post-run summary / cause of death | "Players drop after a failed run if they have no clue how they lost" — genre research finding; simple screen showing floor reached, cards held, death cause | Low | Recommended | Run state tracking |

---

## Anti-Features (Scope Creep Traps)

Features to deliberately NOT build for v1. Each has a documented reason.

| Anti-Feature | Why Avoid | What to Do Instead | Risk if Built |
|--------------|-----------|-------------------|---------------|
| Multiple playable classes | PROJECT.md explicitly out-of-scope — one class lets you deeply balance ~20-30 cards before adding more | One highly polished class | Doubles card design work, delays launch |
| Online leaderboards | Infrastructure complexity (backend, auth, anti-cheat) — explicitly out-of-scope in PROJECT.md | Local run history screen | Weeks of backend work with no gameplay value |
| Multiplayer / co-op | Entire genre is solo by design; Dream Quest, Slay the Spire, Monster Train — all solo PvE | N/A | Fundamental architecture change |
| 100+ cards at launch | "Better 20-30 well-balanced than 100 raw" — PROJECT.md decision + genre research confirms | 20-30 cards with card upgrades creating 40-60 effective variants | Balance cost grows quadratically with card count |
| Branching narrative / dialogue trees | Dream Quest had zero story; genre players skip text; narrative requires writing + art | Short flavor text on event cards only | Massive content pipeline for zero gameplay value |
| Achievements / trophy system | Platform API integration complexity; no gameplay value in v1 | Internal unlock tracking already needed for meta-progression | Wasted dev time; add post-launch |
| Animated card artwork | Art bottleneck is already the constraint — animation per card is unsustainable | Pixel art still frames with VFX particles for attacks | Multiplies art effort per card |
| Difficulty modes / Ascension system | Slay the Spire's Ascension has 20 levels and came post-launch; designing balance at N difficulties before v1 is self-defeating | One balanced difficulty; add Ascension equivalent in v2 | Pre-launch balancing nightmare |
| Card crafting / combining | Complicated meta-economy; novel enough to confuse genre players expecting standard deckbuilder | Card upgrade (simpler, expected) | Design complexity + tutorial burden |
| Poison / complex DOT stacking edge cases | Classic roguelike deckbuilder time sink — "one more status effect type" explodes into interaction matrix | Design ~3-4 status effects (Block, Strength, Weak, Vulnerable) and stop | Uncontrolled interaction complexity |
| Procedural card generation | Randomized card text is fascinating but creates unplayable combinations 30% of the time | Handcrafted cards with a data-driven card system | Massive QA burden |
| Save anywhere / pause mid-combat | Players will always have mixed feelings; mid-run saves across sessions are sufficient | Save run state at room transitions only | Complex save serialization; exploit surface |

---

## Feature Dependency Map

```
BSP Dungeon Generator
  └── Room Type Router
        ├── Combat Room → Card Combat System
        │     ├── Card Data Model
        │     │     ├── Hand / Draw / Discard Piles
        │     │     ├── Energy System (per turn)
        │     │     └── Card Upgrade System [RECOMMENDED]
        │     ├── Enemy AI + Intent System
        │     ├── Status Effect System (Block, Strength, Weak, Vulnerable)
        │     ├── Gold Drop
        │     └── Card Reward Screen
        │           └── Card Pool
        ├── Shop Room → Gold Economy
        │     ├── Card Purchase
        │     ├── Relic Purchase
        │     └── Card Removal Service [RECOMMENDED]
        ├── Treasure Room → Relic Pool
        │     └── Relic Data Model + Event Hooks
        ├── Rest Site Room
        │     ├── HP Restore
        │     └── Card Upgrade System [RECOMMENDED]
        └── Event Room [RECOMMENDED]
              └── Event Script Pool

Fog-of-War Tile Map
  └── BSP Dungeon Generator

Player State (HP, Gold, Deck, Relics)
  └── Combat System
  └── Shop System
  └── Relic Event Hooks

Permadeath + Run Reset
  └── Player State

Persistent Save (Meta-Progression)
  ├── Unlocked Cards (expand card pool per run)
  ├── Unlocked Relics (expand relic pool per run)
  └── Permanent Buffs (starting HP bonus etc.)
```

---

## v1 Scope Validation

### What PROJECT.md Has Right

The stated v1 scope is well-reasoned and matches genre research.

- 1 class + 20-30 cards is the right call. Genre research confirms card count grows complexity quadratically; Dream Quest proved 300 cards across 14 classes, not 300 in one class.
- BSP dungeon is a meaningful differentiator vs the node-map pattern Slay the Spire established. It aligns with Dream Quest's spatial exploration identity.
- Meta-progression with 3 unlock types (cards + relics + buffs) is genre-appropriate.
- Shop inside run is expected; confirmed by Dream Quest's in-dungeon headshrinker and Slay the Spire's merchant.
- 3 floors + boss gives ~30-45 minute runs, matching genre research on optimal run length.
- Permadeath is non-negotiable.

### Gaps to Address

Two features are strongly recommended for v1 but absent from PROJECT.md's active requirements list:

1. **Card upgrade system** — rest sites should offer card upgrades (upgrade a card in your deck to its enhanced version). This is a table-stakes feature in modern deckbuilders. Without it, runs feel flat after floor 1 because deck improvement is only additive (add new cards) not transformative (improve what you have). Complexity: Medium. Dependency: rest site room + card data model (each card needs an "upgraded" variant).

2. **Card removal service** — at the shop or a dedicated shrine room, spend gold to remove a card from your deck. Without deck thinning, the starting Strike/Block equivalents dilute the deck by floor 3. The optimal Slay the Spire deck is 18-22 cards; without removal, players hit 25-30+ cards by floor 2 and feel their strategy dissolve. Complexity: Low. Dependency: shop room (can fold into the existing shop).

3. **Post-run death summary** — a minimal screen showing floor reached, enemies killed, cards in deck, cause of death. Low complexity. Directly addresses the genre's primary retention failure mode: "I don't know what I did wrong."

4. **Room type variety** — beyond combat rooms, at minimum: treasure rooms (relic drop), rest sites (HP or upgrade), and optionally one mystery/event room type. Without this the BSP dungeon becomes "walk from fight to fight" which reduces Dream Quest's dungeon to its weakest element.

### Features Already Out-of-Scope (Confirmed)

Per PROJECT.md, correctly excluded: multiplayer, multiple classes, online leaderboards, 100+ cards.

### Priority Order for v1 Build

1. Card combat system (draw/play/discard/energy) — everything hangs on this
2. Card data model + 20-30 cards + status effects
3. BSP dungeon generator + room routing (combat, shop, rest, treasure)
4. Enemy AI + intent display
5. Gold economy + shop (cards + relics + card removal)
6. Relic system (data model + event hooks)
7. Permadeath + run reset
8. Meta-progression persistent save
9. Card upgrade at rest sites [ADD TO SCOPE]
10. Fog-of-war tile reveal
11. Post-run summary screen [ADD TO SCOPE]
12. Pixel art pass on all sprites

---

## Sources

- [Roguelike deck-building game — Wikipedia](https://en.wikipedia.org/wiki/Roguelike_deck-building_game)
- [Why Slay the Spire Still Rules the Roguelike Deckbuilder Genre — VideoGamer](https://www.videogamer.com/features/why-slay-the-spire-still-rules-the-roguelike-deckbuilder-genre/)
- [How Slay the Spire's devs use data to balance their roguelike deck-builder — Game Developer](https://www.gamedeveloper.com/design/how-i-slay-the-spire-i-s-devs-use-data-to-balance-their-roguelike-deck-builder)
- [Tackling deckbuilding and roguelite design in Abrakam's Roguebook — Game Developer](https://www.gamedeveloper.com/design/tackling-deckbuilding-design-in-abrakam-s-roguebook)
- [Fun and Frustration in Roguelike Deckbuilding Games — Nerdlab Games](https://nerdlab-games.com/061-fun-and-frustration-in-roguelike-deckbuilding-games-like-monster-train-and-slay-the-spire/)
- [Dream Quest Review — TouchArcade](https://toucharcade.com/2014/06/27/dream-quest-review/)
- [RDBG #2: Dream Quest (2014) — Shrunken Shrine](https://shrunkenshrine.com/2022/12/17/rdbg-2-dream-quest-2014/)
- [Why did this excellent roguelike deckbuilder fail to scale? — GameDiscoverCo](https://newsletter.gamediscover.co/p/why-did-this-excellent-roguelike)
- [Meta-progression with gradual tutorial in roguelike games — Juhis Notes](https://notes.hamatti.org/gaming/video-games/meta-progression-with-gradual-tutorial-in-roguelike-games)
- [Roguelite Games With The Best Progression Systems — Game Rant](https://gamerant.com/roguelite-games-with-best-progression-systems/)
- [Roguelike Deckbuilder Mechanics Explained — Gunslingers Revenge](https://www.gunslingersrevenge.com/posts/deckbuilders/roguelike-deckbuilder-mechanics-explained.html)
- [Slay the Spire Map Generation — Wiki](https://slaythespire.wiki.gg/wiki/Map_Generation)
- [Basic BSP Dungeon Generation — RogueBasin](https://www.roguebasin.com/index.php/Basic_BSP_Dungeon_generation)
