# test/unit/test_meta_data.gd
extends GutTest

## GUT tests for Phase 6 MetaData mutation API (D-C-03/04, D-U-05, D-B-04).
## Verifies data_fragments accounting, unlock guards, buff purchase, and synchronous persistence.

func after_each() -> void:
	## Delete meta.sav and reset MetaData state so tests don't bleed.
	var meta_path := "user://meta.sav"
	if FileAccess.file_exists(meta_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(meta_path))
	MetaData.data_fragments = 0
	MetaData.unlocked_cards = []
	MetaData.unlocked_relics = []
	MetaData.permanent_buffs = {}

func test_award_data_fragments_persists_to_disk() -> void:
	MetaData.data_fragments = 0
	MetaData.award_data_fragments(25)
	assert_eq(MetaData.data_fragments, 25, "in-memory data_fragments should equal awarded amount")
	var loaded := SaveManager.load_meta()
	assert_eq(loaded.get("data_fragments"), 25, "data_fragments must persist via save_meta")

func test_unlock_card_fails_when_insufficient_funds() -> void:
	MetaData.data_fragments = 10
	MetaData.unlocked_cards = []
	var ok: bool = MetaData.unlock_card("unlockable_card_01")
	assert_false(ok, "unlock_card must return false when df < cost")
	assert_eq(MetaData.data_fragments, 10, "df must not change on failed unlock")
	assert_false(MetaData.unlocked_cards.has("unlockable_card_01"), "unlocked_cards must not contain id after failed unlock")

func test_unlock_card_success_path() -> void:
	MetaData.data_fragments = 30
	MetaData.unlocked_cards = []
	var ok: bool = MetaData.unlock_card("unlockable_card_01")
	assert_true(ok, "unlock_card must return true when df >= cost")
	assert_eq(MetaData.data_fragments, 0, "df must be deducted by cost")
	assert_true(MetaData.unlocked_cards.has("unlockable_card_01"), "unlocked_cards must include the id")

func test_unlock_card_already_unlocked_returns_false() -> void:
	MetaData.unlocked_cards = ["unlockable_card_01"]
	MetaData.data_fragments = 30
	var ok: bool = MetaData.unlock_card("unlockable_card_01")
	assert_false(ok, "unlock_card must return false on duplicate unlock")
	assert_eq(MetaData.data_fragments, 30, "df must not be deducted on duplicate unlock")

func test_purchase_buff_deducts_and_sets_flag() -> void:
	MetaData.data_fragments = 200
	MetaData.permanent_buffs = {}
	var ok: bool = MetaData.purchase_buff("buff_max_hp_1")
	assert_true(ok, "purchase_buff must return true on success")
	assert_eq(MetaData.data_fragments, 100, "df must be deducted by buff cost")
	assert_true(MetaData.permanent_buffs.get("buff_max_hp_1", false), "permanent_buffs[buff_id] must be true")

func test_purchase_buff_unknown_id_returns_false() -> void:
	MetaData.data_fragments = 200
	var ok: bool = MetaData.purchase_buff("not_real")
	assert_false(ok, "purchase_buff must return false for unknown id")
	assert_eq(MetaData.data_fragments, 200, "df must not be deducted on unknown id")

func test_can_afford_returns_true_at_exact_balance() -> void:
	MetaData.data_fragments = 30
	assert_true(MetaData.can_afford(30), "can_afford must be true when df == cost")
	assert_false(MetaData.can_afford(31), "can_afford must be false when df < cost")
