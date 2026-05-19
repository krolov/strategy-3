extends GutTest

## Phase 6 (06-04) D-B-03 buff_starting_card_draw unit tests.
##
## Tests the discrete buff-gate logic added to combat_scene._start_player_turn():
##   if first_turn_pending AND MetaData.permanent_buffs.buff_starting_card_draw:
##       starting_bonus = 1
##   else: starting_bonus = 0
##
## Full integration testing of CombatScene first-turn draw is deferred to manual
## VERIFICATION — it requires a live scene tree with @onready node refs (HandArea,
## EnergyDisplay, etc.) that GUT cannot instantiate cleanly without a stub scene.
## These tests cover the gate matrix and verify the implementation contains the
## required identifiers (smoke test against source file).

func before_each() -> void:
	MetaData.permanent_buffs = {}

func after_each() -> void:
	MetaData.permanent_buffs = {}

## Mirrors the gate added in combat_scene.gd _start_player_turn:
##   if first_turn_pending AND buff_owned: bonus = 1 else 0
func _compute_starting_bonus(first_turn_pending: bool) -> int:
	if first_turn_pending and MetaData.permanent_buffs.get("buff_starting_card_draw", false):
		return 1
	return 0

func test_no_buff_no_bonus_on_first_turn() -> void:
	MetaData.permanent_buffs = {}
	assert_eq(_compute_starting_bonus(true), 0,
		"First turn without buff_starting_card_draw must NOT add a bonus draw")

func test_buff_owned_gives_bonus_on_first_turn() -> void:
	MetaData.permanent_buffs = {"buff_starting_card_draw": true}
	assert_eq(_compute_starting_bonus(true), 1,
		"First turn with buff_starting_card_draw owned must add +1 draw")

func test_buff_owned_but_not_first_turn_no_bonus() -> void:
	MetaData.permanent_buffs = {"buff_starting_card_draw": true}
	assert_eq(_compute_starting_bonus(false), 0,
		"Subsequent turns must NOT receive the +1 bonus even with buff owned")

func test_no_buff_and_not_first_turn_no_bonus() -> void:
	MetaData.permanent_buffs = {}
	assert_eq(_compute_starting_bonus(false), 0,
		"Subsequent turns without buff stay at baseline (no bonus)")

func test_buff_dict_missing_key_defaults_false() -> void:
	## Defensive: when the dict has unrelated buffs, the .get(key, false) default applies.
	MetaData.permanent_buffs = {"buff_max_hp_1": true, "buff_starting_credits": true}
	assert_eq(_compute_starting_bonus(true), 0,
		"Other permanent_buffs entries must not be mistaken for buff_starting_card_draw")

func test_combat_scene_has_first_turn_pending_field() -> void:
	## Smoke test: verify combat_scene.gd contains the required identifiers.
	var file := FileAccess.open("res://scenes/combat/combat_scene.gd", FileAccess.READ)
	assert_not_null(file, "combat_scene.gd must be readable from res://")
	var contents := file.get_as_text()
	file.close()
	assert_true(contents.contains("_first_player_turn_pending"),
		"CombatScene must declare _first_player_turn_pending field")
	assert_true(contents.contains("_first_player_turn_pending = true"),
		"CombatScene must arm _first_player_turn_pending in _start_combat")
	assert_true(contents.contains("_first_player_turn_pending = false"),
		"CombatScene must consume _first_player_turn_pending after the first draw")
	assert_true(contents.contains("buff_starting_card_draw"),
		"CombatScene must read buff_starting_card_draw from MetaData.permanent_buffs")
