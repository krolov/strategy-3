# Phase 8: Content and Polish — Pattern Map

**Mapped:** 2026-05-20
**Files analyzed:** 12 (new/modified)
**Analogs found:** 12 / 12

---

## File Classification

| New/Modified File | Role | Data Flow | Closest Analog | Match Quality |
|-------------------|------|-----------|----------------|---------------|
| `data/cards/unlockable_card_01..08.tres` (populate stubs) | resource/data | transform | `data/cards/iron_wave.tres` | exact |
| `data/cards/battle_stance.tres` (new) | resource/data | transform | `data/cards/iron_wave.tres` | exact |
| `data/cards/dual_wield.tres` (new) | resource/data | transform | `data/cards/iron_wave.tres` | exact |
| `data/cards/power_strike.tres` (new) | resource/data | transform | `data/cards/strike.tres` | exact |
| `data/cards/iron_curtain.tres` (new) | resource/data | transform | `data/cards/iron_wave.tres` | exact |
| `data/cards/*.upgrade.tres` for 4 new cards | resource/data | transform | `data/cards/strike.upgrade.tres` | exact |
| `data/relics/unlockable_relic_01..05.tres` (populate stubs) | resource/data | event-driven | `data/relics/whetstone.tres` | exact |
| `scripts/resources/effects/heal_effect.gd` (new) | resource/utility | request-response | `scripts/resources/effects/block_effect.gd` | exact |
| `scripts/resources/effects/draw_effect.gd` (new, optional) | resource/utility | request-response | `scripts/resources/effects/block_effect.gd` | exact |
| `scenes/combat/combat_scene.gd` (1-line patch, optional) | scene/controller | request-response | self (existing) | self |
| `scripts/autoloads/CardRegistry.gd` (extend arrays) | autoload/registry | CRUD | self (existing) | self |
| `scripts/autoloads/MetaData.gd` (extend cost dictionary) | autoload/data | CRUD | self (existing) | self |
| `scenes/progression/progression_scene.gd` (name display fix + WR-01/WR-02) | scene/controller | request-response | self (existing) | self |
| `test/unit/test_card_resources_phase8.gd` (new) | test | CRUD | `test/unit/test_card_resources.gd` | exact |
| `test/unit/test_unlockable_card_authored.gd` (new) | test | CRUD | `test/unit/test_unlockable_tres_loadable.gd` | exact |
| `test/unit/test_heal_effect.gd` (new, conditional) | test | request-response | `test/unit/test_block_strength_effects.gd` | exact |
| `test/unit/test_draw_effect.gd` (new, conditional) | test | request-response | `test/unit/test_damage_effect.gd` | exact |

---

## Pattern Assignments

### `data/cards/unlockable_card_01..08.tres` — Populate stubs with real designs

**Analog:** `data/cards/iron_wave.tres` (multi-effect) and `data/cards/strike.tres` (single-effect)

**CRITICAL constraint:** NEVER change the `id` field (e.g. `"unlockable_card_01"`). Only change `card_name`, `cost`, `description`, and `effects`. The UID line (`uid="uid://unlockcard01ph6"`) must also be preserved.

**Single-effect card pattern** (`data/cards/strike.tres`, lines 1-17):
```gdresource
[gd_resource type="Resource" load_steps=4 format=3 uid="uid://comb02strike1"]

[ext_resource type="Script" path="res://scripts/resources/card_data.gd" id="1_carddata"]

[ext_resource type="Script" path="res://scripts/resources/effects/damage_effect.gd" id="2_damage"]

[sub_resource type="Resource" id="DamageEffect_1"]
script = ExtResource("2_damage")
amount = 6

[resource]
script = ExtResource("1_carddata")
id = "strike"
card_name = "Strike"
cost = 1
description = "Deal 6 damage."
effects = Array[Resource]([SubResource("DamageEffect_1")])
```

**Multi-effect card pattern** (`data/cards/iron_wave.tres`, lines 1-22):
```gdresource
[gd_resource type="Resource" load_steps=5 format=3 uid="uid://card04ironwave"]

[ext_resource type="Script" path="res://scripts/resources/card_data.gd" id="1_carddata"]
[ext_resource type="Script" path="res://scripts/resources/effects/damage_effect.gd" id="2_damage"]
[ext_resource type="Script" path="res://scripts/resources/effects/block_effect.gd" id="3_block"]

[sub_resource type="Resource" id="DamageEffect_1"]
script = ExtResource("2_damage")
amount = 4

[sub_resource type="Resource" id="BlockEffect_1"]
script = ExtResource("3_block")
amount = 4

[resource]
script = ExtResource("1_carddata")
id = "iron_wave"
card_name = "Iron Wave"
cost = 1
description = "Deal 4 damage. Gain 4 Block."
effects = Array[Resource]([SubResource("DamageEffect_1"), SubResource("BlockEffect_1")])
```

**Stub-to-real conversion rule** — the stub currently looks like (`data/cards/unlockable_card_01.tres`, lines 1-17):
```gdresource
[gd_resource type="Resource" load_steps=4 format=3 uid="uid://unlockcard01ph6"]

[ext_resource type="Script" path="res://scripts/resources/card_data.gd" id="1_carddata"]

[ext_resource type="Script" path="res://scripts/resources/effects/damage_effect.gd" id="2_damage"]

[sub_resource type="Resource" id="DamageEffect_1"]
script = ExtResource("2_damage")
amount = 1

[resource]
script = ExtResource("1_carddata")
id = "unlockable_card_01"    # NEVER CHANGE THIS
card_name = "???"             # change to real name
cost = 1                      # change if needed
description = "Locked — Phase 8 will populate."   # change to real description
effects = Array[Resource]([SubResource("DamageEffect_1")])   # replace sub_resource
```

**Effect script paths by type** (use these ext_resource paths exactly):
- DamageEffect: `res://scripts/resources/effects/damage_effect.gd`
- BlockEffect: `res://scripts/resources/effects/block_effect.gd`
- StrengthEffect: `res://scripts/resources/effects/strength_effect.gd`
- WeaknessEffect: `res://scripts/resources/effects/weakness_effect.gd`
- VulnerabilityEffect: `res://scripts/resources/effects/vulnerability_effect.gd`

**load_steps rule:** `load_steps = 2 + (number of distinct effect scripts) + (number of sub_resources)`. For a card with two distinct effect types and two sub_resources: `load_steps = 2 + 2 + 1 = 5` (as in iron_wave).

---

### `data/cards/battle_stance.tres`, `dual_wield.tres`, `power_strike.tres`, `iron_curtain.tres` — New cards

**Analog:** `data/cards/iron_wave.tres` (multi-effect) / `data/cards/strike.tres` (single-effect)

These are entirely new files. Copy the full iron_wave pattern (multi-effect) or strike pattern (single-effect). Choose UIDs that do not collide with existing ones — use a new unique string, e.g. `uid://card_battle_stance_ph8`.

For `dual_wield.tres` (two DamageEffects of the same type), both sub_resources reference the same script ext_resource, but are distinct sub_resources:
```gdresource
[gd_resource type="Resource" load_steps=4 format=3 uid="uid://card_dual_wield_ph8"]

[ext_resource type="Script" path="res://scripts/resources/card_data.gd" id="1_carddata"]
[ext_resource type="Script" path="res://scripts/resources/effects/damage_effect.gd" id="2_damage"]

[sub_resource type="Resource" id="DamageEffect_1"]
script = ExtResource("2_damage")
amount = 5

[sub_resource type="Resource" id="DamageEffect_2"]
script = ExtResource("2_damage")
amount = 5

[resource]
script = ExtResource("1_carddata")
id = "dual_wield"
card_name = "Dual Wield"
cost = 1
description = "Deal 5 damage twice."
effects = Array[Resource]([SubResource("DamageEffect_1"), SubResource("DamageEffect_2")])
```

---

### `data/cards/*.upgrade.tres` — Upgrade overlays for new cards

**Analog:** `data/cards/strike.upgrade.tres` (inherit cost) and `data/cards/body_slam.upgrade.tres` (override cost to 0)

**Sentinel rules** (`CardRegistry.gd` line 7 comment):
- `cost = -1` → inherit base cost (use this when upgrade keeps same cost)
- `cost = 0` → override to free card (use this only for genuinely free upgrades, like body_slam+)
- `id = ""` → always blank in overlay (CardRegistry forces `<base_id>_plus`)
- `card_name = ""` → inherit base card_name
- `description = ""` → inherit base description
- `effects = Array[Resource]([])` → inherit base effects (empty = inherit sentinel)

**Inherit-cost overlay pattern** (`data/cards/strike.upgrade.tres`, lines 1-17):
```gdresource
[gd_resource type="Resource" load_steps=4 format=3 uid="uid://card05strikeplus"]

[ext_resource type="Script" path="res://scripts/resources/card_data.gd" id="1_carddata"]
[ext_resource type="Script" path="res://scripts/resources/effects/damage_effect.gd" id="2_damage"]

[sub_resource type="Resource" id="DamageEffect_1"]
script = ExtResource("2_damage")
amount = 9

[resource]
script = ExtResource("1_carddata")
id = ""
card_name = ""
cost = -1
description = "Deal 9 damage."
effects = Array[Resource]([SubResource("DamageEffect_1")])
```

**Free-card overlay pattern** (`data/cards/body_slam.upgrade.tres`, line 14):
```gdresource
cost = 0    # intentional override — body_slam+ is free to play
```

**Multi-effect inherit-cost overlay** (`data/cards/iron_wave.upgrade.tres`, lines 1-22):
```gdresource
[gd_resource type="Resource" load_steps=5 format=3 uid="uid://card05ironwaveplus"]

[ext_resource type="Script" path="res://scripts/resources/card_data.gd" id="1_carddata"]
[ext_resource type="Script" path="res://scripts/resources/effects/damage_effect.gd" id="2_damage"]
[ext_resource type="Script" path="res://scripts/resources/effects/block_effect.gd" id="3_block"]

[sub_resource type="Resource" id="DamageEffect_1"]
script = ExtResource("2_damage")
amount = 5

[sub_resource type="Resource" id="BlockEffect_1"]
script = ExtResource("3_block")
amount = 5

[resource]
script = ExtResource("1_carddata")
id = ""
card_name = ""
cost = -1
description = "Deal 5 damage. Gain 5 Block."
effects = Array[Resource]([SubResource("DamageEffect_1"), SubResource("BlockEffect_1")])
```

---

### `data/relics/unlockable_relic_01..05.tres` — Populate relic stubs

**Analog:** `data/relics/whetstone.tres` (add_strength), `data/relics/blood_chalice.tres` (heal_hp)

**CRITICAL constraint:** NEVER change the `id` field (e.g. `"unlockable_relic_01"`). Only change `relic_name`, `description`, `trigger_signal`, `effect_type`, `effect_value`, and `placeholder_color`.

**Real relic pattern** (`data/relics/whetstone.tres`, lines 1-14):
```gdresource
[gd_resource type="Resource" script_class="RelicData" format=3 uid="uid://relic04whetstone"]

[ext_resource type="Script" path="res://scripts/resources/relic_data.gd" id="1_relic"]

[resource]
script = ExtResource("1_relic")
id = "whetstone"
relic_name = "Whetstone"
description = "Start each combat with 2 Strength."
trigger_signal = "combat_started"
effect_type = "add_strength"
effect_value = 2
placeholder_color = Color(0.7, 0.6, 0.2, 1)
```

**heal_hp relic pattern** (`data/relics/blood_chalice.tres`, line 10-11):
```gdresource
effect_type = "heal_hp"
effect_value = 3
```

**Stub structure to replace** (`data/relics/unlockable_relic_04.tres`, lines 1-14):
```gdresource
[gd_resource type="Resource" script_class="RelicData" format=3 uid="uid://unlockrelic04ph6"]

[ext_resource type="Script" path="res://scripts/resources/relic_data.gd" id="1_relic"]

[resource]
script = ExtResource("1_relic")
id = "unlockable_relic_04"    # NEVER CHANGE THIS
relic_name = "???"             # change to real name
description = "Locked — Phase 8 will populate."   # change to real description
trigger_signal = "combat_ended"    # change to correct trigger
effect_type = ""               # change to valid effect_type string
effect_value = 0               # change to real value
placeholder_color = Color(0.4, 0.4, 0.4, 1)   # change to thematic color
```

**Implemented effect_type strings** (from `RelicRegistry.gd` `apply_combat_start_effects()` match block, lines 86-102):
- `"add_block"` — adds block at combat start
- `"add_strength"` — adds strength at combat start
- `"heal_hp"` — restores HP at combat start
- `"draw_extra"` — draws extra card at start of first turn
- `"add_energy"` — adds energy at start of first turn
- Signal-driven (no new match arm needed): `"add_credits"` (lucky_coin pattern via `room_entered`)
- `"on_attack_add_weakness"` (serpent_fang pattern via `card_played` + custom check)

Use ONLY these 7 strings. Any new effect_type string requires a new `match` arm in `RelicRegistry.apply_combat_start_effects()`.

---

### `scripts/resources/effects/heal_effect.gd` — New HealEffect subclass

**Analog:** `scripts/resources/effects/block_effect.gd` (caster-targeted, single field)

**Full pattern to copy** (`scripts/resources/effects/block_effect.gd`, lines 1-16):
```gdscript
class_name BlockEffect
extends CardEffect

## Adds Block counter to the caster (the entity playing this card).
## Block absorbs incoming damage and resets at the start of the owner's turn.
## Asymmetry note: Block applies to CASTER, not target — opposite of DamageEffect.

@export var amount: int = 0

func apply(context: Dictionary) -> void:
	if context.get("caster") == null:
		push_error("BlockEffect.apply: context.caster is null")
		return
	var caster = context.caster
	caster.status_effects["block"] = caster.status_effects.get("block", 0) + amount
```

**HealEffect diverges** at the last line — instead of writing to `status_effects["block"]`, write:
```gdscript
caster.hp = mini(caster.hp + amount, caster.max_hp)
```
The `caster.hp` and `caster.max_hp` fields are confirmed on the `CombatEntity` inner class in `combat_scene.gd`. No `CombatScene` changes needed.

---

### `scripts/resources/effects/draw_effect.gd` — New DrawEffect subclass (optional)

**Analog:** `scripts/resources/effects/block_effect.gd` (caster-targeted via context key)

The DrawEffect diverges by consuming a Callable from context rather than a direct entity field.

**Core pattern** (from RESEARCH.md Pattern 5):
```gdscript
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

**Required companion patch** in `scenes/combat/combat_scene.gd` at line 311:
```gdscript
# CURRENT:
var context: Dictionary = {"caster": player_entity, "target": enemy_entity}

# WITH DrawEffect:
var context: Dictionary = {"caster": player_entity, "target": enemy_entity, "draw_fn": _draw_cards}
```
`_draw_cards(count: int)` already exists at `combat_scene.gd` line 353.

---

### `scripts/autoloads/CardRegistry.gd` — Extend UNLOCKABLE_CARD_IDS

**Analog:** Self. The existing array in `CardRegistry.gd` lines 20-23.

**Current array** (`CardRegistry.gd`, lines 20-23):
```gdscript
const UNLOCKABLE_CARD_IDS: Array[String] = [
	"unlockable_card_01", "unlockable_card_02", "unlockable_card_03", "unlockable_card_04",
	"unlockable_card_05", "unlockable_card_06", "unlockable_card_07", "unlockable_card_08",
]
```

**Extended form** (add 4 new IDs at the end):
```gdscript
const UNLOCKABLE_CARD_IDS: Array[String] = [
	"unlockable_card_01", "unlockable_card_02", "unlockable_card_03", "unlockable_card_04",
	"unlockable_card_05", "unlockable_card_06", "unlockable_card_07", "unlockable_card_08",
	"battle_stance", "dual_wield", "power_strike", "iron_curtain",
]
```

The `_load_unlockable_cards()` method (lines 38-42) already iterates `UNLOCKABLE_CARD_IDS` and loads `"res://data/cards/%s.tres" % uid` — no other change needed in CardRegistry for loading.

**Upgrade variants for new cards** require extending `_build_upgraded_variants()`. Currently it only iterates `BASE_CARD_IDS` (line 44). If new unlockable cards need `_plus` variants, the method must also iterate the new IDs. Check current behavior — if `_build_upgraded_variants` only handles BASE_CARD_IDS, add a parallel loop for new unlockable IDs that have `.upgrade.tres` files.

---

### `scripts/autoloads/MetaData.gd` — Extend UNLOCK_CARD_COSTS

**Analog:** Self. `MetaData.gd` lines 16-25.

**Current dictionary** (`MetaData.gd`, lines 16-25):
```gdscript
const UNLOCK_CARD_COSTS: Dictionary = {
	"unlockable_card_01": 30,
	"unlockable_card_02": 30,
	"unlockable_card_03": 30,
	"unlockable_card_04": 30,
	"unlockable_card_05": 30,
	"unlockable_card_06": 30,
	"unlockable_card_07": 30,
	"unlockable_card_08": 30,
}
```

**Extended form** (must be updated in the same commit as CardRegistry.UNLOCKABLE_CARD_IDS — Pitfall 3):
```gdscript
const UNLOCK_CARD_COSTS: Dictionary = {
	"unlockable_card_01": 30,
	"unlockable_card_02": 30,
	"unlockable_card_03": 30,
	"unlockable_card_04": 30,
	"unlockable_card_05": 30,
	"unlockable_card_06": 30,
	"unlockable_card_07": 30,
	"unlockable_card_08": 30,
	"battle_stance": 30,
	"dual_wield": 30,
	"power_strike": 40,
	"iron_curtain": 30,
}
```

`MetaData.unlock_card()` (line 72-83) checks `if not UNLOCK_CARD_COSTS.has(id): return false` — missing entry = silent failure at buy-time.

---

### `scenes/progression/progression_scene.gd` — Show real names + WR-01/WR-02 fix

**Analog:** Self. `progression_scene.gd` lines 43-61 (`_build_cards_tab`, `_build_relics_tab`).

**Current synthesized-name pattern** (`progression_scene.gd`, line 48):
```gdscript
var display_name := "Unlockable Card %d" % (i + 1)  ## D-D-01: synthesized; never "???"
```

**Phase 8 replacement** (read real name from registry with fallback):
```gdscript
var card: CardData = CardRegistry.get_card(id)
var display_name: String = card.card_name if (card != null and card.card_name != "" and card.card_name != "???") else "Unlockable Card %d" % (i + 1)
```

**Same pattern for relics** (`progression_scene.gd`, line 58):
```gdscript
# CURRENT:
var display_name := "Unlockable Relic %d" % (i + 1)
# PHASE 8 REPLACEMENT:
var relic: RelicData = RelicRegistry.get_relic(id)
var display_name: String = relic.relic_name if (relic != null and relic.relic_name != "" and relic.relic_name != "???") else "Unlockable Relic %d" % (i + 1)
```

**WR-01 fix** (`progression_scene.gd`, line 130 — `_on_buy_pressed`):
```gdscript
# CURRENT (fragile child-index filter):
_item_rows = _item_rows.filter(func(e): return e["btn"] != row.get_child(2))

# FIX: use the stored buy_btn reference directly
# The btn reference is already captured in the lambda via .bind(id, cost, row, vbox)
# Use a local variable to identify which row to remove:
_item_rows = _item_rows.filter(func(e): return e["vbox"] != vbox or e["cost"] != cost)
# OR: store buy_btn reference in the closure and match on it directly.
```

**WR-02 fix** — `_build_cards_tab` uses `get_child_count()` for empty-state check (`progression_scene.gd` line 50):
```gdscript
# CURRENT (get_child_count is deferred-unsafe):
if _cards_vbox.get_child_count() == 0:
    _add_empty_label(_cards_vbox)

# FIX: filter _item_rows by vbox instead (deferred-safe):
if _item_rows.filter(func(e): return e["vbox"] == _cards_vbox).is_empty():
    _add_empty_label(_cards_vbox)
```

Also update `_CARD_IDS` in `progression_scene.gd` (line 18-21) to include the 4 new card IDs:
```gdscript
const _CARD_IDS: Array[String] = [
	"unlockable_card_01", "unlockable_card_02", "unlockable_card_03", "unlockable_card_04",
	"unlockable_card_05", "unlockable_card_06", "unlockable_card_07", "unlockable_card_08",
	"battle_stance", "dual_wield", "power_strike", "iron_curtain",
]
```

**test_progression_scene_filter.gd** currently has Test 5 (line 98-106) that verifies synthesized names. After Phase 8 update, Test 5 must be updated to verify that real `card_name` values are returned when the stub is populated, not the synthesized fallback.

---

### `test/unit/test_card_resources_phase8.gd` — New test file

**Analog:** `test/unit/test_card_resources.gd` (lines 1-54)

**Full file structure to copy**:
```gdscript
extends GutTest

## GUT tests for Phase 8 new card .tres files (CARD-01).
## Verifies that all new/populated card .tres files load with correct fields and effects.

func test_<card_id>_has_correct_id() -> void:
	var card: CardData = load("res://data/cards/<card_id>.tres")
	assert_eq(card.id, "<card_id>", "<card_id>.tres must have id='<card_id>'")

func test_<card_id>_has_non_placeholder_card_name() -> void:
	var card: CardData = load("res://data/cards/<card_id>.tres")
	assert_false(card.card_name.is_empty(), "card_name must not be empty")
	assert_ne(card.card_name, "???", "card_name must not be placeholder '???'")

func test_<card_id>_has_correct_cost() -> void:
	var card: CardData = load("res://data/cards/<card_id>.tres")
	assert_eq(card.cost, <expected_cost>, "cost must be <expected_cost>")

func test_<card_id>_effects_have_correct_type_and_amount() -> void:
	var card: CardData = load("res://data/cards/<card_id>.tres")
	assert_false(card.effects.is_empty(), "must have at least one effect")
	var effect = card.effects[0]
	assert_true(effect is <EffectClass>, "effects[0] must be <EffectClass>")
	assert_eq((effect as <EffectClass>).amount, <amount>, "amount must be <amount>")
```

For cards with multiple effects (e.g., `battle_stance` with StrengthEffect + BlockEffect), add separate assertions for each effect index.

For upgrade overlays, add tests following `test_card_registry_overlay.gd` pattern — call `CardRegistry.get_card("<id>_plus")` and verify the merged field values.

---

### `test/unit/test_unlockable_card_authored.gd` — New test file

**Analog:** `test/unit/test_unlockable_tres_loadable.gd` (lines 1-36)

**Full file structure to copy**:
```gdscript
extends GutTest

## Verifies all 8 unlockable card stubs have been authored with real content (CARD-01).
## Phase 6 test_unlockable_tres_loadable.gd confirmed structural load; this confirms authoring.

const CARD_IDS: Array[String] = [
	"unlockable_card_01", "unlockable_card_02", "unlockable_card_03", "unlockable_card_04",
	"unlockable_card_05", "unlockable_card_06", "unlockable_card_07", "unlockable_card_08",
]

func test_all_unlockable_cards_have_real_name() -> void:
	for cid in CARD_IDS:
		var path: String = "res://data/cards/%s.tres" % cid
		var card: CardData = load(path) as CardData
		assert_not_null(card, "Failed to load %s" % path)
		if card == null:
			continue
		assert_ne(card.card_name, "???", "%s still has placeholder card_name '???'" % cid)
		assert_false(card.card_name.is_empty(), "%s has empty card_name" % cid)

func test_all_unlockable_cards_have_real_description() -> void:
	for cid in CARD_IDS:
		var card: CardData = load("res://data/cards/%s.tres" % cid) as CardData
		if card == null:
			continue
		assert_false(card.description.contains("Phase 8 will populate"),
			"%s still has stub description" % cid)
```

---

### `test/unit/test_heal_effect.gd` — New test file (conditional on HealEffect being added)

**Analog:** `test/unit/test_block_strength_effects.gd` (lines 1-111) — nearest match because HealEffect is caster-targeted like BlockEffect.

**Stub class to copy** (`test_block_strength_effects.gd`, lines 8-15):
```gdscript
class StubCaster:
	var status_effects: Dictionary = {
		"block": 0, "strength": 0, "weakness": 0, "vulnerability": 0
	}
```

**Add HP fields for HealEffect tests** (StubCaster must also have `hp` and `max_hp`):
```gdscript
class StubCaster:
	var hp: int = 10
	var max_hp: int = 30
	var status_effects: Dictionary = {
		"block": 0, "strength": 0, "weakness": 0, "vulnerability": 0
	}
```

**Test cases to cover** (mirror block_effect pattern):
1. `apply()` adds `amount` to `caster.hp`
2. `apply()` does not exceed `caster.max_hp` (clamp test)
3. `apply()` with null caster calls `push_error` exactly once (`assert_push_error_count(1, ...)`)

---

### `test/unit/test_draw_effect.gd` — New test file (conditional on DrawEffect being added)

**Analog:** `test/unit/test_damage_effect.gd` (lines 1-58) — DrawEffect reads a callable from context, similar to how DamageEffect reads a target.

**Callable stub pattern** (no existing analog — use lambda):
```gdscript
extends GutTest

func test_draw_effect_calls_draw_fn_with_amount() -> void:
	var effect := DrawEffect.new()
	effect.amount = 2
	var drawn_count: int = 0
	var draw_fn := func(count: int) -> void: drawn_count = count
	var context := {"caster": null, "target": null, "draw_fn": draw_fn}

	effect.apply(context)

	assert_eq(drawn_count, 2, "apply() must call draw_fn with effect.amount")

func test_draw_effect_with_missing_draw_fn_pushes_error() -> void:
	var effect := DrawEffect.new()
	effect.amount = 1
	var context := {"caster": null, "target": null}  ## no draw_fn key

	effect.apply(context)

	assert_push_error_count(1, "apply() with missing draw_fn must push_error exactly once")
```

---

## Shared Patterns

### CardEffect subclass structure
**Source:** All files in `scripts/resources/effects/` (read damage_effect.gd, block_effect.gd, strength_effect.gd, weakness_effect.gd)
**Apply to:** `heal_effect.gd`, `draw_effect.gd`

```gdscript
class_name <EffectName>Effect
extends CardEffect

@export var amount: int = 0

func apply(context: Dictionary) -> void:
	if context.get("<required_key>") == null:
		push_error("<EffectName>Effect.apply: context.<required_key> is null")
		return
	var entity = context.<required_key>
	# ... mutation logic
```

### Null-guard pattern
**Source:** `scripts/resources/effects/damage_effect.gd` lines 10-15
**Apply to:** All new CardEffect subclasses

Every `apply()` method guards every required context key with `context.get(key) == null` → `push_error(...)` → `return`. Never skip this for any key the effect reads.

### GUT test file structure
**Source:** `test/unit/test_block_strength_effects.gd` lines 1-7 and `test/unit/test_damage_effect.gd` lines 1-5
**Apply to:** All new test files

```gdscript
extends GutTest

## GUT tests for <Feature> (<req-id>).
## Uses inner stub class — no scene tree required.

class StubEntity:
	var <field>: <type> = <default>
```

### StubCaster/StubTarget inner class
**Source:** `test/unit/test_damage_effect.gd` lines 7-17 and `test/unit/test_block_strength_effects.gd` lines 8-15
**Apply to:** `test_heal_effect.gd`, `test_draw_effect.gd`

The standard entity stub must have `as_dict()` returning a status_effects dictionary when used with DamageEffect (which calls `context.caster.as_dict()`). For HealEffect/BlockEffect stubs, `as_dict()` is not needed — only the direct fields are accessed.

### ResourceLoader.load() pattern for .tres testing
**Source:** `test/unit/test_unlockable_tres_loadable.gd` lines 21-26
**Apply to:** `test_card_resources_phase8.gd`, `test_unlockable_card_authored.gd`

```gdscript
var path: String = "res://data/cards/%s.tres" % cid
var res: Resource = ResourceLoader.load(path)
assert_not_null(res, "Failed to load %s" % path)
if res == null:
	continue
assert_true(res is CardData, "%s is not a CardData" % path)
```

### Upgrade overlay test pattern
**Source:** `test/unit/test_card_registry_overlay.gd` lines 54-68
**Apply to:** Tests for new card `_plus` variants in `test_card_resources_phase8.gd`

```gdscript
func test_<id>_plus_is_registered_after_boot() -> void:
	assert_not_null(CardRegistry.get_card("<id>_plus"),
		"CardRegistry must register '<id>_plus' on boot")
```

---

## No Analog Found

All files in Phase 8 have strong analogs. No files require falling back to RESEARCH.md patterns exclusively.

| File | Note |
|------|------|
| `data/cards/art/*.png` | Pixel art assets — binary files, no code pattern applies. Assign to `CardData.art` field in `.tres` via `[ext_resource type="Texture2D" path="res://data/cards/art/<id>.png" id="3_art"]` then `art = ExtResource("3_art")` in the `[resource]` block. |

---

## Metadata

**Analog search scope:** `data/cards/`, `data/relics/`, `scripts/resources/effects/`, `scripts/autoloads/`, `test/unit/`, `scenes/progression/`
**Files scanned:** 28 (17 project GDScript + 11 .tres resources)
**Pattern extraction date:** 2026-05-20
