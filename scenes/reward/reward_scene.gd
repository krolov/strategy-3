extends Control

## RewardScene — post-combat card selection (CARD-03, CARD-04).
## Entered via GameState.transition_to(Phase.REWARD, ...) from CombatScene after victory.
## D-CR-01: Always full scene transition. D-CR-02: 3 random cards from CardRegistry pool.
## D-CR-03: 4th card (Floor Loot) shown when GameState.pending_loot_card_id is non-empty.

@onready var card_row: HBoxContainer = $CardRow
@onready var floor_loot_container: VBoxContainer = $CardRow/FloorLootContainer
@onready var skip_button: Button = $SkipButton

var _card_ui_scene: PackedScene = preload("res://scenes/combat/card_ui.tscn")
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	## Consume pending loot card ID (consume-once pattern — GameState.pending_loot_card_id).
	var loot_id: String = GameState.pending_loot_card_id
	GameState.pending_loot_card_id = ""  ## consume immediately

	## Seed RNG for card selection — different offset from combat/shop.
	_rng.seed = max(1, RunData.dungeon_seed + RunData.floor * 1000 + 100)

	## Pick 3 random cards from the unlock-filtered CardRegistry pool (D-CR-02).
	## Phase 6 D-U-04: filter unlockables out of reward picks based on MetaData.unlocked_cards.
	var pool: Array = CardRegistry.get_unlocked_pool()
	for _i in 3:
		if pool.is_empty():
			break
		var idx: int = _rng.randi_range(0, pool.size() - 1)
		var card_data: CardData = pool[idx]
		if card_data != null:
			_spawn_reward_card(card_data)

	## Show floor loot 4th card if available (D-CR-03, CARD-04).
	if not loot_id.is_empty():
		var loot_card: CardData = CardRegistry.get_card(loot_id)
		if loot_card != null:
			floor_loot_container.visible = true
			_spawn_reward_card(loot_card, true)  ## is_loot=true adds to FloorLootContainer
		else:
			floor_loot_container.visible = false
	else:
		floor_loot_container.visible = false

	skip_button.pressed.connect(_on_skip_pressed)

func _spawn_reward_card(card_data: CardData, is_loot: bool = false) -> void:
	var card_ui = _card_ui_scene.instantiate()
	if card_ui == null:
		push_error("RewardScene: card_ui.tscn failed to instantiate")
		return
	card_ui.setup(card_data)
	card_ui.set_playable(true)  ## No energy gate in reward
	card_ui.card_clicked.connect(_on_card_selected)
	if is_loot:
		floor_loot_container.add_child(card_ui)
	else:
		card_row.add_child(card_ui)

func _on_card_selected(card_data: CardData) -> void:
	## D-CR-02: deep_duplicate() before storing ID only (never store Resource in RunData.deck).
	var new_copy: CardData = card_data.deep_duplicate()
	RunData.deck.append(new_copy.id)
	GameState.transition_to(GameState.Phase.DUNGEON, "res://scenes/dungeon/dungeon_scene.tscn")

func _on_skip_pressed() -> void:
	## D-CR-02: Player may skip — no card added.
	GameState.transition_to(GameState.Phase.DUNGEON, "res://scenes/dungeon/dungeon_scene.tscn")
