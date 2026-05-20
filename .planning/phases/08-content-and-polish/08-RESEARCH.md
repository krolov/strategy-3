# Phase 8: Content and Polish — Research

**Researched:** 2026-05-20
**Domain:** Card content authoring (GDScript .tres), effect infrastructure extension, end-to-end integration smoke testing, pixel art integration
**Confidence:** HIGH

---

## Summary

Phase 8 is primarily a **content authoring and integration verification** phase, not a new-systems phase. The entire Godot infrastructure (CardData, CardEffect subclasses, CardRegistry, upgrade overlay system, RelicRegistry, all scenes) is already in place from Phases 1–7. What is missing is: (1) 12 additional authored cards to reach the 20-card minimum, (2) real names/effects/art for 8 unlockable card stubs and 5 unlockable relic stubs, (3) a small code update to `progression_scene.gd` to display real names once stubs are populated, and (4) an end-to-end integration verification of the full run loop (new run → 3 floors → boss → death/victory → run summary → main menu).

Two optional new `CardEffect` subclasses would unlock richer card designs: `HealEffect` (trivial — `caster.hp` mutation) and `DrawEffect` (requires adding a `"draw_fn"` callable to the card-play context in `combat_scene.gd`). Without these, 20 unique cards is achievable using the five existing effect types (Damage, Block, Strength, Weakness, Vulnerability) and composite multi-effect cards. The planner should decide whether to add these effects as a Wave 0 infrastructure task or to stay within the current effect set.

One structural bug is already identified: `body_slam.upgrade.tres` has `cost = 0` (makes it a free card) while the sentinel for "inherit base cost" is `-1`. The test `test_card_registry_overlay.gd` confirms `cost = 0` IS the override path and explicitly tests it — so this is **intentional game design** (Body Slam+ is free), not a bug.

**Primary recommendation:** Structure Phase 8 as three sequential waves: (Wave 0) new effect subclasses + test scaffolds for all new cards; (Wave 1) author all 20-card set with .tres files + upgrade variants; (Wave 2) art integration + progression scene name display + full-run integration verification smoke loop.

---

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| Card .tres authoring | Data layer (`data/cards/`) | — | CardData + CardEffect subclasses; no scene changes needed |
| New CardEffect subclasses | Scripts (`scripts/resources/effects/`) | CombatScene context | HealEffect/DrawEffect are new files; DrawEffect requires 1-line context extension |
| Upgrade .tres authoring | Data layer (`data/cards/*.upgrade.tres`) | CardRegistry overlay system | Existing overlay merge handles all fields |
| Unlockable card/relic population | Data layer (.tres files) | ProgressionScene (display name) | Stubs exist; need real values + progression_scene.gd update |
| Progression screen real names | `scenes/progression/progression_scene.gd` | CardRegistry / RelicRegistry | Currently hardcodes "Unlockable Card N" — needs to read .tres `card_name` once stubs are real |
| Pixel art integration | `data/cards/` PNG imports | CardData.art (Texture2D) | One PNG per card assigned to `.art` field in .tres |
| End-to-end smoke loop | All scenes (integration) | — | No single tier — cross-scene state machine (GameState, RunData, SaveManager) |
| Deferred manual smokes (05-04, 05-05) | Human verification | Rest scene, Shop scene | REST loop UAT and shop credit-block smoke were deferred to v1.0 sign-off |

---

## Current Card Inventory

[VERIFIED: codebase grep]

### Base cards (always in reward pool)

| ID | Cost | Effects | Upgrade (ID_plus) | Upgrade change |
|----|------|---------|-------------------|----------------|
| quick_slash | 0 | Deal 3 dmg | cost=-1(inherit), 5 dmg | +2 damage |
| strike | 1 | Deal 6 dmg | cost=-1, 9 dmg | +3 damage |
| body_slam | 1 | Deal 7 dmg | **cost=0 (FREE)**, 7 dmg | free to play |
| iron_wave | 1 | Deal 4 dmg + Gain 4 Block | cost=-1, 5 dmg + 5 Block | +1/+1 |
| defend | 1 | Gain 5 Block | cost=-1, 8 Block | +3 block |
| shrug_it_off | 1 | Gain 10 Block | cost=-1, 14 Block | +4 block |
| fireball | 2 | Deal 8 dmg | cost=-1, 11 dmg | +3 damage |
| heavy_blow | 2 | Deal 14 dmg | cost=-1, 18 dmg | +4 damage |

**Note on body_slam.upgrade.tres `cost = 0`:** Intentional — confirmed by `test_card_registry_overlay.gd` which explicitly tests that `overlay.cost == 0` overrides base cost (the sentinel for "inherit" is `-1`, not `0`). Body Slam+ is a free 7-damage card, which is a genuine upgrade. [VERIFIED: test_card_registry_overlay.gd line `assert_eq(result.cost, 0, "overlay.cost == 0 must override base.cost")`]

### Unlockable card stubs (8 slots, gated by MetaData.unlocked_cards)

All 8 have: `card_name = "???"`, `cost = 1`, `description = "Locked — Phase 8 will populate."`, `effects = [DamageEffect(amount=1)]`. Unlock cost = 30 df each. [VERIFIED: data/cards/unlockable_card_01..08.tres]

### Gap analysis: cards needed for CARD-01 (20 minimum)

Current unique card IDs (excluding _plus variants): 16 (8 base + 8 unlockable stubs).

To satisfy CARD-01 (20–30 unique cards), Phase 8 must author real content for **all 8 unlockable stubs** (reaching 16 real base cards) **plus add 4 more new .tres files** (for 20 total), or alternatively author all 8 stubs with richer designs and count them as the remaining 12 needed over the 8 base cards.

The simplest path: populate all 8 unlockable stubs with real card designs, then create 4 additional new card .tres files (no stubs exist for these — they need new IDs, new registration in `CardRegistry.UNLOCKABLE_CARD_IDS`, and new `MetaData.UNLOCK_CARD_COSTS` entries).

**Alternatively (simpler):** Keep exactly 16 unique cards (8 base + 8 unlockable) — but this falls short of CARD-01's "at least 20 unique cards" requirement. New .tres files must be created.

---

## Current Relic Inventory

[VERIFIED: data/relics/*.tres + RelicRegistry.gd]

### Base relics (10, always in pool)

| ID | Effect type | Effect value | Trigger |
|----|-------------|-------------|---------|
| iron_plating | add_block | 4 | combat_started |
| shadow_cloak | add_block | 2 | combat_started |
| thornmail | add_block | 6 | combat_started |
| berserker_ring | add_strength | 1 | combat_started |
| whetstone | add_strength | 2 | combat_started |
| blood_chalice | heal_hp | 3 | combat_started |
| energy_crystal | add_energy | 1 | combat_started |
| ancient_tome | draw_extra | 1 | combat_started |
| lucky_coin | add_credits | 5 | room_entered |
| serpent_fang | on_attack_add_weakness | 1 | card_played (custom check) |

### Unlockable relic stubs (5 slots)

All 5 have: `relic_name = "???"`, `description = "Locked — Phase 8 will populate."`, `effect_type = ""`, `effect_value = 0`. Unlock cost = 60 df each. [VERIFIED: data/relics/unlockable_relic_01..05.tres]

**Relic effect type coverage gap:** The 5 unlockable relics currently have `effect_type = ""`. `RelicRegistry.apply_combat_start_effects()` ignores unknown effect types (the `match` falls through). This means populated stubs whose effect type is in the `match` block will work automatically; any new `effect_type` string requires adding a new `match` arm in `RelicRegistry`. [VERIFIED: RelicRegistry.gd `apply_combat_start_effects()` method]

---

## Available CardEffect Infrastructure

[VERIFIED: scripts/resources/effects/*.gd]

Five effect subclasses exist and are tested:

| Class | Key field | What it does | Context keys used |
|-------|-----------|-------------|-------------------|
| DamageEffect | amount: int | Deal damage via CombatLogic.calculate_damage() (respects Strength/Weakness/Vulnerability) | caster, target |
| BlockEffect | amount: int | Add block counter to caster | caster |
| StrengthEffect | amount: int | Add strength counter to caster | caster |
| WeaknessEffect | amount: int | Add weakness counter to target | target |
| VulnerabilityEffect | amount: int | Add vulnerability counter to target | target |

The context dict when a card is played: `{"caster": player_entity, "target": enemy_entity}` — only two keys. [VERIFIED: combat_scene.gd line 311]

### Effect types NOT yet implemented (ASSUMED design needs)

| Effect | Complexity | Infrastructure change required |
|--------|------------|-------------------------------|
| HealEffect (restore N HP to caster) | Trivial | New file only; `caster.hp = mini(caster.hp + amount, caster.max_hp)` |
| DrawEffect (draw N cards mid-turn) | Low | New file + 1-line change to `_handle_card_click`: add `"draw_fn": _draw_cards` to context dict |

`_draw_cards(count: int)` already exists in CombatScene. Exposing it via context is a minimal, non-breaking change. [VERIFIED: combat_scene.gd line 353]

Cards that would unlock with HealEffect: healing cards (self-sustain archetype).
Cards that unlock with DrawEffect: cantrips ("draw 1" on attack, Pommel Strike type).

**Decision for planner:** Whether to add HealEffect + DrawEffect as Wave 0 infrastructure is a design decision — it determines the card design space. Without them, 20 unique cards using pure combinations of existing effects is fully achievable (see Card Design Space section below).

---

## Card Design Space (20-Card Set)

Using only 5 existing effect types, a 20-card minimum set is achievable with diverse archetypes:

[ASSUMED: card names inspired by roguelike deckbuilder genre conventions; exact values are design decisions, not researched facts]

### Starter pool (stays as-is, 8 cards — no changes to existing .tres)

quick_slash, strike, body_slam, iron_wave, defend, shrug_it_off, fireball, heavy_blow

### 8 unlockable stubs → real designs (design recommendations)

| Slot | Proposed Name | Cost | Effects | Archetype |
|------|---------------|------|---------|-----------|
| unlockable_card_01 | Flex | 1 | StrengthEffect(4) | Strength buff |
| unlockable_card_02 | Inflame | 1 | StrengthEffect(2) | Cheap strength |
| unlockable_card_03 | Bash | 2 | DamageEffect(8) + VulnerabilityEffect(2) | Dmg + debuff setup |
| unlockable_card_04 | Clothesline | 2 | DamageEffect(12) + WeaknessEffect(1) | Dmg + weakness |
| unlockable_card_05 | Uppercut | 2 | DamageEffect(13) + WeaknessEffect(1) | Heavy attack debuff |
| unlockable_card_06 | Disarm | 1 | WeaknessEffect(2) | Pure debuff |
| unlockable_card_07 | Blind | 1 | WeaknessEffect(1) + VulnerabilityEffect(1) | Dual debuff |
| unlockable_card_08 | Fortify | 2 | BlockEffect(20) | Big defense |

### 4 additional new cards (new .tres files, new IDs)

| Proposed ID | Cost | Effects | Archetype |
|-------------|------|---------|-----------|
| battle_stance | 0 | StrengthEffect(1) + BlockEffect(3) | Zero-cost hybrid |
| dual_wield | 1 | DamageEffect(5) + DamageEffect(5) | Multi-hit (two DamageEffects) |
| power_strike | 3 | DamageEffect(20) | Big damage |
| iron_curtain | 2 | BlockEffect(15) + StrengthEffect(1) | Defensive buff |

**Total: 20 unique cards** (8 base always-available + 8 populated unlockables + 4 new). All 20 use only the 5 existing effect types. [ASSUMED: specific card values — balancing requires playtesting]

**If HealEffect is added (optional):** Replace or supplement some of the above with healing variants (e.g., "Second Breath: 1 cost, Heal 8HP").

---

## Standard Stack

[VERIFIED: project.godot, .gutconfig.json, confirmed from prior phases]

### Core (no changes from prior phases)

| Tool | Version | Purpose |
|------|---------|---------|
| Godot | 4.6.2.stable | Engine — already installed at `/opt/homebrew/bin/godot` |
| GUT | v9.x (addons/gut/) | Test runner — 250 tests currently passing |
| GDScript | — | All code; no C# |

### Test run commands

```bash
# Targeted test file:
cd /Users/krolov/study/strategy-3 && godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_NEW_FILE.gd 2>&1 | tail -20

# Full suite:
cd /Users/krolov/study/strategy-3 && godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://test/unit/ 2>&1 | tail -20
```

---

## Architecture Patterns

### Pattern 1: Populating an existing stub .tres file

When converting `unlockable_card_01.tres` from a stub to a real card:
1. Change `card_name`, `description`, `cost` fields.
2. Replace the stub `DamageEffect(amount=1)` sub_resource with the actual effect(s).
3. The UID `uid://unlockcard01ph6` must stay unchanged (CardRegistry loads by path, not UID, but changing UIDs corrupts references).
4. Do NOT change the `id = "unlockable_card_01"` string — the MetaData unlock catalog keys, test files, and progression scene all reference this exact string.

Example (converting stub to real card):
```
# Before (stub):
[sub_resource type="Resource" id="DamageEffect_1"]
script = ExtResource("2_damage")
amount = 1

[resource]
script = ExtResource("1_carddata")
id = "unlockable_card_01"
card_name = "???"
cost = 1
description = "Locked — Phase 8 will populate."
effects = Array[Resource]([SubResource("DamageEffect_1")])

# After (real card — Flex):
[sub_resource type="Resource" id="StrengthEffect_1"]
script = ExtResource("2_strength")   # change ext_resource path
amount = 4

[resource]
script = ExtResource("1_carddata")
id = "unlockable_card_01"            # NEVER change this
card_name = "Flex"                   # real name
cost = 1
description = "Gain 4 Strength."
effects = Array[Resource]([SubResource("StrengthEffect_1")])
```

[VERIFIED: CardRegistry.gd shows stubs are loaded by path `"res://data/cards/%s.tres" % uid`]

### Pattern 2: Adding a new card beyond the 8 stubs

New cards (the 4 additional ones needed for 20 total) need:
1. New .tres file in `data/cards/`
2. New entry in `CardRegistry.UNLOCKABLE_CARD_IDS` array
3. New entry in `MetaData.UNLOCK_CARD_COSTS` dictionary
4. Corresponding `.upgrade.tres` file (for CARD-01 criterion 1: "upgrade variants")
5. New entry in `MetaData.UNLOCK_CARD_COSTS` for the cost (or keep cost catalog in sync)

```gdscript
# CardRegistry.gd — extend UNLOCKABLE_CARD_IDS:
const UNLOCKABLE_CARD_IDS: Array[String] = [
    "unlockable_card_01", ..., "unlockable_card_08",
    "battle_stance", "dual_wield", "power_strike", "iron_curtain",  # new
]

# MetaData.gd — extend UNLOCK_CARD_COSTS:
const UNLOCK_CARD_COSTS: Dictionary = {
    "unlockable_card_01": 30, ..., "unlockable_card_08": 30,
    "battle_stance": 30, "dual_wield": 30, "power_strike": 40, "iron_curtain": 30,  # new
}
```

[VERIFIED: CardRegistry.gd, MetaData.gd structure confirmed by codebase read]

### Pattern 3: Progression screen must show real names in Phase 8

The progression scene currently synthesizes display names as `"Unlockable Card N"` per Phase 7 Decision D-D-01, explicitly because `.tres` card_name was `"???"`. Once real names are authored, the progression screen must be updated to read `CardRegistry.get_card(id).card_name` instead of the synthesized string.

```gdscript
# scenes/progression/progression_scene.gd — _build_cards_tab()
# CURRENT (Phase 7 — D-D-01):
var display_name := "Unlockable Card %d" % (i + 1)

# PHASE 8 UPDATE: read real name from registry
var card: CardData = CardRegistry.get_card(id)
var display_name: String = card.card_name if (card != null and card.card_name != "" and card.card_name != "???") else "Unlockable Card %d" % (i + 1)
```

The same pattern applies to relics: `RelicRegistry.get_relic(id).relic_name`.

[VERIFIED: progression_scene.gd lines 16–49; Phase 7 CONTEXT D-D-01]

### Pattern 4: HealEffect (if added)

```gdscript
# scripts/resources/effects/heal_effect.gd
class_name HealEffect
extends CardEffect

@export var amount: int = 0

func apply(context: Dictionary) -> void:
    if context.get("caster") == null:
        push_error("HealEffect.apply: context.caster is null")
        return
    var caster = context.caster
    caster.hp = mini(caster.hp + amount, caster.max_hp)
```

No CombatScene changes needed — `caster.hp` and `caster.max_hp` are already accessible on the `CombatEntity` inner class. [VERIFIED: combat_scene.gd CombatEntity class `var hp: int = 0; var max_hp: int = 0`]

### Pattern 5: DrawEffect (if added)

Requires a 1-line context change in `_handle_card_click`:

```gdscript
# combat_scene.gd — _handle_card_click() line 311 (current):
var context: Dictionary = {"caster": player_entity, "target": enemy_entity}

# With DrawEffect support:
var context: Dictionary = {"caster": player_entity, "target": enemy_entity, "draw_fn": _draw_cards}
```

```gdscript
# scripts/resources/effects/draw_effect.gd
class_name DrawEffect
extends CardEffect

@export var amount: int = 1

func apply(context: Dictionary) -> void:
    var draw_fn: Callable = context.get("draw_fn", Callable())
    if not draw_fn.is_valid():
        push_error("DrawEffect.apply: context.draw_fn not set")
        return
    draw_fn.call(amount)
```

[VERIFIED: combat_scene.gd `_draw_cards(count: int)` at line 353 — callable signature matches]

### Pattern 6: Pixel art integration (CardData.art field)

```gdscript
# In .tres file — assign art texture:
[ext_resource type="Texture2D" path="res://data/cards/art/quick_slash.png" id="3_art"]

[resource]
...
art = ExtResource("3_art")
```

The `CardUI` scene already has a TextureRect or similar for `card.art` display. [ASSUMED: CardUI scene renders art — not verified by reading card_ui.tscn, but CardData.art: Texture2D field exists and art is listed as a CARD-01 requirement]

---

## Don't Hand-Roll

| Problem | Don't Build | Use Instead |
|---------|-------------|-------------|
| Upgrade merging | Custom overlay system | CardRegistry._build_upgraded_variant() — already handles all 5 field sentinels |
| Card loading | DirAccess scan | Explicit IDs in CardRegistry.BASE_CARD_IDS + UNLOCKABLE_CARD_IDS — already established pattern |
| Relic effect dispatch | New signal system | RelicRegistry.apply_combat_start_effects() — add new match arms, not new architecture |
| Draw-card effect | Passing scene reference into effect | Callable in context dict (Pattern 5 above) — keeps effects pure, no scene coupling |
| Seeded randomness for test card draws | `Array.shuffle()` | CombatLogic.build_draw_pile(deck, rng) — already seeded Fisher-Yates |

---

## Common Pitfalls

### Pitfall 1: Changing stub .tres `id` field

**What goes wrong:** If `unlockable_card_01.tres`'s `id` field is changed to e.g. `"flex"`, MetaData.unlocked_cards entries holding `"unlockable_card_01"` will no longer match, breaking the unlock gate in `CardRegistry.get_unlocked_pool()`.

**Why it happens:** The MetaData save file uses the original `id` string as the unlock token.

**How to avoid:** NEVER change the `id` field of existing stubs. Only change `card_name`, `description`, `cost`, and `effects`. [VERIFIED: CardRegistry.get_unlocked_pool() uses UNLOCKABLE_CARD_IDS strings to gate access]

### Pitfall 2: Breaking the upgrade sentinel contract

**What goes wrong:** A new `.upgrade.tres` with `cost = 0` will set the upgraded card's cost to 0 (free). A new `.upgrade.tres` with `cost = 1` will set cost to 1. Only `cost = -1` means "inherit base".

**Why it happens:** The sentinel is documented only in CardRegistry's comment block. A developer authoring .tres files in the editor may not know `0` is a valid override.

**How to avoid:** For upgrade variants that should keep the same cost, always use `cost = -1`. For free upgrades (like body_slam+), use `cost = 0`. [VERIFIED: CardRegistry.gd comment `cost == -1 → inherit base (sentinel MUST be -1; 0 is a legitimate value)`]

### Pitfall 3: Adding cards to get_unlocked_pool() without MetaData cost entry

**What goes wrong:** If a new card ID is in `UNLOCKABLE_CARD_IDS` but not in `MetaData.UNLOCK_CARD_COSTS`, `MetaData.unlock_card()` will return false (unknown ID guard), and the progression screen will either crash or show no cost.

**How to avoid:** Add the cost entry to `MetaData.UNLOCK_CARD_COSTS` in the same commit as the ID to `CardRegistry.UNLOCKABLE_CARD_IDS`. [VERIFIED: MetaData.gd `unlock_card()` has `if not UNLOCK_CARD_COSTS.has(id): return false`]

### Pitfall 4: Progression scene still shows "Unlockable Card N" after stubs populated

**What goes wrong:** Phase 7 locked `progression_scene.gd` to synthesize display names. Real names in .tres files will not appear in the progression screen until `progression_scene.gd` is updated (see Pattern 3).

**Why it happens:** The Phase 7 design explicitly synthesized names because stubs had "???" — the fix was intentionally deferred to Phase 8.

**How to avoid:** Update `_build_cards_tab()` and `_build_relics_tab()` to read from registry after .tres files are authored. [VERIFIED: Phase 7 CONTEXT D-D-01: "Phase 8 переименует placeholder .tres"]

### Pitfall 5: WR-01 in progression_scene.gd (fragile child-index filter)

**What goes wrong:** Phase 7 Code Review found `_on_buy_pressed` filters `_item_rows` using `row.get_child(2)` instead of the stored `buy_btn` reference. This works today but will silently break if any node is inserted before the buy button in the row.

**Why it happens:** Phase 7 was a UI-only plan; this was flagged as a warning, not fixed.

**How to avoid:** When modifying `progression_scene.gd` in Phase 8 (to show real names), also fix WR-01 and WR-02 from the Phase 7 code review. [VERIFIED: 07-REVIEW.md WR-01 and WR-02]

### Pitfall 6: Deferred manual smokes from Phase 5 remain unverified

**What goes wrong:** Three human-verified integration paths were deferred at Phase 5 and 6 to v1.0 sign-off: (1) Rest site 9-step UAT, (2) Shop Remove blocked when credits < 50, (3) Deck viewer sync after shop removal.

**Why it matters for Phase 8:** The Phase 8 success criterion "full run from main menu with no crashes/softlocks" implicitly includes these paths. Phase 8 must include a plan step that covers these deferred smokes.

[VERIFIED: STATE.md "Deferred Items (carry forward to v1.0 sign-off)" section; 05-05-SUMMARY.md]

---

## Deferred Items from Prior Phases (Must Address in Phase 8)

[VERIFIED: STATE.md + 05-05-SUMMARY.md + 07-CONTEXT.md]

| Item | Source | What's needed |
|------|--------|---------------|
| Rest loop 9-step UAT | Phase 5 Plan 04 deferred | Manual: enter rest → pick → return → cleared; re-entry blocked; upgraded card damage correct in combat |
| Shop Remove: credit-block guard | Phase 5 Plan 05 Smoke A deferred | Manual: verify "Remove" button disabled/blocked when credits < 50 |
| Shop Remove: deck viewer sync | Phase 5 Plan 05 Smoke B deferred | Manual: verify deck viewer reflects removal immediately |
| Real names in progression screen | Phase 7 CONTEXT D-D-01 | Code: update `progression_scene.gd` to read CardData.card_name / RelicData.relic_name |
| WR-01 progression_scene buy filter | Phase 7 REVIEW | Code: fix `row.get_child(2)` → stored `buy_btn` reference |
| WR-02 empty-state check inconsistency | Phase 7 REVIEW | Code: replace `get_child_count()` in `_build_*_tab()` with `_item_rows.filter()` |
| Pixel art (CARD-01 criterion 1) | Phase 8 CARD-01 | Create PNG art files for cards; assign to CardData.art in .tres files |

---

## Runtime State Inventory

This is not a rename/refactor phase. No runtime state migration is required.

However, the `data_fragments` and `unlocked_cards`/`unlocked_relics` fields in `meta.sav` are live on disk from Phase 6/7 runs. When Phase 8 replaces stub IDs (which it must NOT do — see Pitfall 1), any existing meta saves would break. Since stub `id` strings are preserved, no migration is needed. [VERIFIED: id fields in all 8 unlockable_card_*.tres are unchanged]

---

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | GUT 9.x (addons/gut/) |
| Config file | `.gutconfig.json` in project root |
| Quick run command | `cd /Users/krolov/study/strategy-3 && godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_NEW_FILE.gd 2>&1 \| tail -20` |
| Full suite command | `cd /Users/krolov/study/strategy-3 && godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://test/unit/ 2>&1 \| tail -20` |

Current suite: 250 tests / 32 scripts / 885 asserts — all green as of Phase 7 gate. [VERIFIED: 07-04-SUMMARY.md]

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| CARD-01 | All new card .tres files load correctly | unit | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_card_resources_phase8.gd` | ❌ Wave 0 |
| CARD-01 | Upgrade variants for new cards have correct sentinel/override | unit | same file | ❌ Wave 0 |
| CARD-01 | unlockable stubs now have real card_name (not "???") | unit | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_unlockable_card_authored.gd` | ❌ Wave 0 |
| CARD-01 | HealEffect applies HP correctly (if added) | unit | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_heal_effect.gd` | ❌ Wave 0 (conditional) |
| CARD-01 | DrawEffect draws correct count (if added) | unit | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_draw_effect.gd` | ❌ Wave 0 (conditional) |
| CARD-01 | Progression scene shows real card/relic names | unit | extend `test_progression_scene_filter.gd` | ✅ exists, needs new tests |
| CARD-01 | Full run loop smoke (3 floors + boss) | manual | Human verification — 3 consecutive runs | ❌ manual only |

### Sampling Rate

- **Per task commit:** `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_RELEVANT.gd`
- **Per wave merge:** Full suite: `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://test/unit/`
- **Phase gate:** Full suite green + 3 consecutive manual run loops passing before `/gsd-verify-work`

### Wave 0 Gaps

- [ ] `test/unit/test_card_resources_phase8.gd` — covers new card .tres load + field validation for all 12+ new cards
- [ ] `test/unit/test_unlockable_card_authored.gd` — verifies all 8 stubs have non-"???" card_name and non-stub description after authoring
- [ ] `test/unit/test_heal_effect.gd` — conditional: only if HealEffect is added
- [ ] `test/unit/test_draw_effect.gd` — conditional: only if DrawEffect is added
- [ ] Additional tests in `test_progression_scene_filter.gd` for real name display

*(Existing test infrastructure covers all prior requirements. Wave 0 adds Phase 8-specific coverage.)*

---

## Open Questions (RESOLVED)

1. **Should Phase 8 add HealEffect and DrawEffect?**
   - What we know: 20 unique cards is achievable with the 5 existing effect types. HealEffect is trivial to add. DrawEffect requires 1 line in combat_scene.gd + a new file.
   - What's unclear: Whether the game design benefits from a self-healing card (sustain archetype) or a cantrip card (draw 1 on attack). These are design decisions, not technical constraints.
   - Recommendation: Add HealEffect (trivially safe, opens a card archetype). Decide on DrawEffect based on whether the designer wants cantrip cards. Both are low-risk additions.
   - **RESOLVED:** Both HealEffect and DrawEffect added. Plans 08-01/08-02 implement and test them. DrawEffect requires 1-line context patch to combat_scene.gd (included in Plan 08-02 Task 2).

2. **Pixel art: per-card art or programmer art for v1 shipping?**
   - What we know: The CLAUDE.md states "Pixel art created by developer — tempo limited by drawing speed." The Phase 8 goal says "final pixel art." CARD-01 requires "final pixel art."
   - What's unclear: Whether the developer will have 20+ card art assets ready within this phase, or whether "final pixel art" can be deferred for some cards.
   - Recommendation: The binding constraint is stated in CLAUDE.md. Phase 8 plan should include art as a task but treat it as the critical path constraint. Cards without art still function (CardData.art is null-safe in the existing CardUI). The planner should note that CARD-01 criterion 1 requires "final pixel art" — so this is a gate, not optional.
   - **RESOLVED:** Plan 08-06 wires CardUI to display art via TextureRect when CardData.art != null. Plan 08-07 Task 2 (human-action checkpoint) gates the developer creating all 20 PNGs. Plan 08-07 Task 3 assigns art= in .tres files. Art render verified in Smoke B of 08-07 Task 4.

3. **How many additional new cards (beyond 8 stubs) are needed?**
   - What we know: 8 base + 8 unlockable stubs = 16 unique IDs. CARD-01 requires "at least 20 unique cards." Gap = 4 cards minimum.
   - Recommendation: Create 4 new .tres files with new IDs, register them in CardRegistry.UNLOCKABLE_CARD_IDS, and add their costs to MetaData.UNLOCK_CARD_COSTS. This brings total to 20 (minimum acceptable).
   - If aiming for 25 for buffer: 9 new cards beyond the 8 stubs.
   - **RESOLVED:** 4 new cards created (battle_stance, dual_wield, power_strike, iron_curtain) in Plan 08-04 Task 1. Total = 20 unique cards (8 base + 12 unlockable). CARD-01 minimum satisfied.

4. **What new `effect_type` strings (if any) do unlockable relics need?**
   - What we know: Current `effect_type` strings handled in RelicRegistry: `"add_block"`, `"add_strength"`, `"heal_hp"`, `"draw_extra"`, `"add_energy"`, `"add_credits"`, `"on_attack_add_weakness"`.
   - What's unclear: The 5 unlockable relic stubs have `effect_type = ""` — the designer must choose real effect types. If any new effect type strings are needed (e.g., `"add_vulnerability_on_attack"`), a new `match` arm must be added to RelicRegistry.
   - Recommendation: Design all 5 unlockable relics using the 7 already-implemented effect types to avoid requiring RelicRegistry changes.
   - **RESOLVED:** All 5 unlockable relics authored using only the 7 existing effect_type strings (Plan 08-03 Task 2). No RelicRegistry changes required.

---

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| Godot 4 | All game tasks | ✓ | 4.6.2.stable | — |
| GUT addon | Test runner | ✓ | v9.x (addons/gut/) | — |
| Pixel art tool | Card art creation | Not probed (human dependency) | — | Programmer art (colored rectangles) — functional but CARD-01 requires final art |

**Missing dependencies with no fallback:** None from a code perspective. The pixel art tool is a human workflow dependency, not an automated tool dependency.

---

## Security Domain

Phase 8 is content authoring only. No new network calls, authentication, or user input surfaces are introduced. No ASVS categories apply. [VERIFIED: phase description, no new security surface]

---

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | 20 unique cards achievable with existing 5 effect types via composites | Card Design Space | Low — if proved wrong, only HealEffect is needed (trivial add) |
| A2 | CardUI already renders CardData.art via TextureRect | Pattern 6 (pixel art) | Medium — if CardUI doesn't expose art, a CardUI scene change is needed |
| A3 | Specific card names/costs/values in design proposal | Card Design Space table | LOW — these are design recommendations, not constraints; exact values require playtesting |
| A4 | Unlockable relics can all be designed using the 7 existing effect_type strings | Open Question 4 | Low — 7 effect types cover common passive patterns; unusual effects need RelicRegistry change |
| A5 | STS Ironclad is an appropriate design reference for this game's card archetypes | Card Design Space rationale | LOW — game is inspired by Dream Quest, not STS; exact design is developer's call |

---

## Sources

### Primary (HIGH confidence)
- Codebase: `data/cards/*.tres` — verified all 8 base + 8 unlockable stubs + 8 upgrade variants [VERIFIED]
- Codebase: `scripts/resources/effects/*.gd` — all 5 effect classes read [VERIFIED]
- Codebase: `scripts/autoloads/CardRegistry.gd` — upgrade overlay logic and unlockable gating [VERIFIED]
- Codebase: `scripts/autoloads/MetaData.gd` — UNLOCK_CARD_COSTS, BUFF_CATALOG, data_fragments [VERIFIED]
- Codebase: `scripts/autoloads/RelicRegistry.gd` — effect_type dispatch, all 10 base relics [VERIFIED]
- Codebase: `scenes/progression/progression_scene.gd` — D-D-01 synthesized name pattern [VERIFIED]
- Codebase: `scenes/combat/combat_scene.gd` — context dict structure, _draw_cards signature [VERIFIED]
- Codebase: `data/relics/*.tres` — all 10 base + 5 stub relics [VERIFIED]
- `.planning/phases/07-ui-shell/07-REVIEW.md` — WR-01/WR-02 warnings [VERIFIED]
- `.planning/phases/05-card-upgrades-and-balance/05-05-SUMMARY.md` — deferred smoke tests [VERIFIED]
- `.planning/STATE.md` — deferred items carry-forward list [VERIFIED]
- `.planning/phases/07-ui-shell/07-CONTEXT.md` — D-D-01 decision [VERIFIED]

### Tertiary (LOW confidence)
- STS Ironclad card archetypes referenced for card design inspiration [ASSUMED — training knowledge, not verified this session]

---

## Metadata

**Confidence breakdown:**
- Card inventory / gap analysis: HIGH — read all .tres files directly
- Effect infrastructure: HIGH — read all effect .gd files + combat_scene context dict
- Card design proposal (names/values): LOW — design decisions, not technical facts
- Relic inventory / effect type coverage: HIGH — read all relic .tres + RelicRegistry
- Deferred items to address: HIGH — verified in STATE.md and SUMMARY files
- Pixel art path: MEDIUM — CardData.art field exists; CardUI art rendering not directly verified

**Research date:** 2026-05-20
**Valid until:** Stable — all findings are based on committed codebase state; no external dependencies
