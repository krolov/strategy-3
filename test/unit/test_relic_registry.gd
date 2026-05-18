extends GutTest

## Phase 4 GUT tests for RelicData .tres files and RelicRegistry autoload.
## Covers: RELI-01 (RelicData loads, apply_combat_start_effects), RELI-02 (10 unique relics),
##         CARD-03 (deep_duplicate path tested in test_economy.gd instead).
## Wave 0: These tests FAIL until Wave 2 delivers RelicData and RelicRegistry.

func before_each() -> void:
	RunData.relics = []

func test_iron_plating_loads_correctly() -> void:
	var relic: RelicData = load("res://data/relics/iron_plating.tres")
	assert_not_null(relic, "iron_plating.tres must load")
	assert_eq(relic.id, "iron_plating")
	assert_eq(relic.trigger_signal, "combat_started")
	assert_eq(relic.effect_type, "add_block")
	assert_eq(relic.effect_value, 4)

func test_all_10_relics_have_unique_ids() -> void:
	var ids: Array = []
	var relic_files: Array = [
		"iron_plating", "energy_crystal", "serpent_fang", "berserker_ring", "thornmail",
		"lucky_coin", "blood_chalice", "ancient_tome", "shadow_cloak", "whetstone"
	]
	for fname in relic_files:
		var r: RelicData = load("res://data/relics/" + fname + ".tres")
		assert_not_null(r, fname + ".tres must load")
		assert_false(ids.has(r.id), "Relic ID must be unique: " + r.id)
		ids.append(r.id)
	assert_eq(ids.size(), 10, "Must have exactly 10 relics")

func test_relic_registry_get_relic_returns_iron_plating() -> void:
	var relic: RelicData = RelicRegistry.get_relic("iron_plating")
	assert_not_null(relic, "RelicRegistry.get_relic('iron_plating') must not return null")
	assert_eq(relic.relic_name, "Iron Plating")

func test_relic_registry_get_relic_returns_null_for_unknown() -> void:
	var result = RelicRegistry.get_relic("nonexistent_relic_xyz")
	assert_null(result, "get_relic with unknown ID must return null")

func test_relic_registry_get_all_ids_returns_10_ids() -> void:
	var ids: Array = RelicRegistry.get_all_ids()
	assert_eq(ids.size(), 10, "RelicRegistry must have exactly 10 relics registered")

func test_apply_combat_start_effects_adds_block_from_iron_plating() -> void:
	RunData.relics = ["iron_plating"]
	var fake_entity = {"status_effects": {"block": 0, "strength": 0}, "hp": 80, "max_hp": 80}
	RelicRegistry.apply_combat_start_effects(fake_entity)
	assert_eq(fake_entity.status_effects["block"], 4,
		"iron_plating must add 4 block at combat start")

func test_apply_combat_start_effects_adds_strength_from_berserker_ring() -> void:
	RunData.relics = ["berserker_ring"]
	var fake_entity = {"status_effects": {"block": 0, "strength": 0}, "hp": 80, "max_hp": 80}
	RelicRegistry.apply_combat_start_effects(fake_entity)
	assert_eq(fake_entity.status_effects["strength"], 1,
		"berserker_ring must add 1 strength at combat start")

func test_apply_combat_start_effects_heals_hp_from_blood_chalice() -> void:
	RunData.relics = ["blood_chalice"]
	var fake_entity = {"status_effects": {}, "hp": 50, "max_hp": 80}
	RelicRegistry.apply_combat_start_effects(fake_entity)
	assert_eq(fake_entity.hp, 53, "blood_chalice must restore 3 HP (50 + 3 = 53)")

func test_apply_combat_start_effects_does_not_exceed_max_hp() -> void:
	RunData.relics = ["blood_chalice"]
	var fake_entity = {"status_effects": {}, "hp": 79, "max_hp": 80}
	RelicRegistry.apply_combat_start_effects(fake_entity)
	assert_eq(fake_entity.hp, 80, "blood_chalice heal must not exceed max_hp")

func test_no_active_relics_does_not_crash() -> void:
	RunData.relics = []
	var fake_entity = {"status_effects": {"block": 0}, "hp": 80, "max_hp": 80}
	RelicRegistry.apply_combat_start_effects(fake_entity)
	assert_eq(fake_entity.status_effects["block"], 0, "No relics: block must stay 0")

func test_lucky_coin_room_entered_adds_5_credits() -> void:
	## Tests D-R-01: lucky_coin's room_entered signal -> credits += 5.
	## Wave 0: FAILS until Plan 03 wires lucky_coin lambda in _connect_signal_driven_relics().
	RunData.relics = ["lucky_coin"]
	RunData.credits = 0
	Events.room_entered.emit(1, "combat")
	assert_eq(RunData.credits, 5,
		"lucky_coin must add 5 credits when room_entered emits and relic is active")

func test_lucky_coin_room_entered_does_not_fire_when_not_held() -> void:
	RunData.relics = []
	RunData.credits = 0
	Events.room_entered.emit(1, "combat")
	assert_eq(RunData.credits, 0,
		"lucky_coin must not fire when relic is not in RunData.relics")
