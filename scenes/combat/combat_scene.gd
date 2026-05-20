extends Control

const RelicData = preload("res://scripts/resources/relic_data.gd")

## CombatScene — full FSM game loop coordinator for card-based combat.
## Owns all state transitions, entity state, energy, hand/draw/discard management,
## card play resolution, enemy turn execution, status phase, and combat end detection.
##
## COMB-01: six explicit FSM states, single _set_state() dispatcher.
## COMB-02: energy resets to 3 per PLAYER_TURN; decrements on card play; gates plays.
## COMB-03: draw/discard cycle; empty draw reshuffles discard; Events.deck_reshuffled emitted.
## COMB-05: Block absorbs damage; resets at owner's turn start.
## COMB-06: Enemy intent displayed in ENEMY_INTENT state.
## COMB-07: Status effects (Strength, Weakness, Vulnerability, Block) managed in STATUS_PHASE.

# ---------------------------------------------------------------------------
# Inner class: CombatEntity
# ---------------------------------------------------------------------------

## Lightweight combat entity — NOT a Node. Holds hp, max_hp, status_effects,
## and a direct take_damage() method that handles Block absorption inline.
## Avoids the sync issue of delegating to CombatLogic.apply_damage_to() on a
## temporary dictionary copy: mutation happens directly on this object's fields.
class CombatEntity:
	var hp: int = 0
	var max_hp: int = 0
	## Status effect counters: block, strength, weakness, vulnerability
	var status_effects: Dictionary = {"block": 0, "strength": 0, "weakness": 0, "vulnerability": 0}

	## Absorbs `amount` damage through Block first; remainder hits hp (floored at 0).
	## Block is decremented by the absorbed portion only (D-10, D-11).
	func take_damage(amount: int) -> void:
		var block: int = status_effects.get("block", 0)
		var absorbed: int = mini(block, amount)
		status_effects["block"] = block - absorbed
		hp = maxi(0, hp - (amount - absorbed))

	## Returns a Dictionary snapshot of this entity for passing to CombatLogic static helpers.
	func as_dict() -> Dictionary:
		return {"hp": hp, "max_hp": max_hp, "status_effects": status_effects}

# ---------------------------------------------------------------------------
# FSM State Enum
# ---------------------------------------------------------------------------

enum State {
	PLAYER_TURN,
	CARD_RESOLVE,
	ENEMY_INTENT,
	ENEMY_TURN,
	STATUS_PHASE,
	COMBAT_END
}

# ---------------------------------------------------------------------------
# Constants
# ---------------------------------------------------------------------------

## Starter test deck (D-03): 5 strikes and 4 defends.
const TEST_DECK: Array[String] = [
	"strike", "strike", "strike", "strike", "strike",
	"defend", "defend", "defend", "defend"
]

## Base energy per turn (D-06).
const MAX_ENERGY: int = 3

## Enemy intent display delay in seconds before auto-advancing to ENEMY_TURN.
const INTENT_DISPLAY_DURATION: float = 0.8

## Delay before restarting combat scene after COMBAT_END.
const COMBAT_END_DELAY: float = 1.5

# ---------------------------------------------------------------------------
# Exports / Onready nodes
# (Plan 06 wires these in the .tscn; Plan 05 declares with null-safe guards)
# ---------------------------------------------------------------------------

## Stub enemy data Resource — set in the inspector or via code before _ready().
@export var enemy_data: EnemyData

# UI node references — all wired in combat_scene.tscn via @onready.
# Null-safe guards in all _update_ui() methods per T-02-06-01 threat mitigation.
@onready var hand_area: HBoxContainer = $HandArea
@onready var end_turn_button: Button = $ActionBar/EndTurnButton
@onready var player_hp_bar: ProgressBar = $PlayerArea/PlayerHPBar
@onready var player_hp_label: Label = $PlayerArea/PlayerHPBar/HPLabel
@onready var energy_label: Label = $PlayerArea/EnergyDisplay/EnergyLabel
@onready var draw_count_label: Label = $ActionBar/DeckPileInfo/DrawCountLabel
@onready var discard_count_label: Label = $ActionBar/DeckPileInfo/DiscardCountLabel
@onready var enemy_hp_bar: ProgressBar = $EnemyArea/EnemyPanel/EnemyHPBar
@onready var enemy_hp_label: Label = $EnemyArea/EnemyPanel/EnemyHPBar/HPLabel
@onready var enemy_name_label: Label = $EnemyArea/EnemyPanel/EnemyNameLabel
@onready var enemy_intent_display: HBoxContainer = $EnemyArea/EnemyPanel/EnemyIntentDisplay
@onready var intent_icon: ColorRect = $EnemyArea/EnemyPanel/EnemyIntentDisplay/IntentIcon
@onready var intent_label: Label = $EnemyArea/EnemyPanel/EnemyIntentDisplay/IntentLabel
@onready var result_label: Label = $ResultLabel
## Phase 4: deck viewer, relic row, credits display (Plan 07).
@onready var deck_viewer_layer: CanvasLayer = $DeckViewerLayer
@onready var card_list_vbox: VBoxContainer = $DeckViewerLayer/DeckPanel/PanelVBox/CardList/CardListVBox
@onready var deck_viewer_title: Label = $DeckViewerLayer/DeckPanel/PanelVBox/TitleRow/TitleLabel
@onready var deck_close_btn: Button = $DeckViewerLayer/DeckPanel/PanelVBox/TitleRow/CloseButton
@onready var deck_viewer_empty_label: Label = $DeckViewerLayer/DeckPanel/PanelVBox/EmptyLabel
@onready var relic_row: HBoxContainer = $ActionBar/RelicRow
@onready var credits_label: Label = $PlayerArea/CreditsLabel
@onready var deck_button: Button = $ActionBar/DeckButton

# ---------------------------------------------------------------------------
# Entity and game-loop state
# ---------------------------------------------------------------------------

var player_entity: CombatEntity
var enemy_entity: CombatEntity

## Card ID arrays — ephemeral combat state; never saved mid-combat.
var draw_pile: Array[String] = []
var discard_pile: Array[String] = []
## Hand holds deep-duplicated CardData instances (one per card in hand).
var hand: Array[CardData] = []

var current_energy: int = 0
var max_energy: int = MAX_ENERGY

## Private FSM state — never set directly; always via _set_state().
var state: State = State.PLAYER_TURN

## Tracks the current enemy intent Dictionary being displayed.
var current_intent: Dictionary = {}

## CR-03: stored tween reference for the telegraph pulse animation.
## Killed and replaced each time a new telegraph intent is displayed.
var _telegraph_tween: Tween = null

## Seeded RNG — seeded from RunData.dungeon_seed at combat start.
var rng := RandomNumberGenerator.new()

## Phase 4: floor loot card ID set by DungeonScene via pending_loot_card_id before combat transition.
## Consumed in _ready() (consume-once pattern). Passed back via pending_loot_card_id to RewardScene.
var _combat_loot_card_id: String = ""

## Phase 6 D-B-03 (buff_starting_card_draw half): tracks whether the first PLAYER_TURN
## of this combat has happened yet. The buff applies ONLY on the first turn — set to
## true in _start_combat, consumed (set to false) in _start_player_turn after the draw.
var _first_player_turn_pending: bool = true

# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------

func _ready() -> void:
	# Phase 3: consume pending_enemy set by DungeonScene before transition.
	# Cleared immediately (consume-once) to avoid Pitfall 7 (persistent pending_enemy).
	if enemy_data == null and GameState.pending_enemy != null:
		enemy_data = GameState.pending_enemy
		GameState.pending_enemy = null
	# Phase 4: consume floor loot card ID (consume-once pattern, D-CR-03).
	_combat_loot_card_id = GameState.pending_loot_card_id
	GameState.pending_loot_card_id = ""
	# Fallback: create stub enemy if still null (standalone combat scene launch in tests).
	if enemy_data == null:
		enemy_data = EnemyData.new()
		enemy_data.enemy_name = "Stub Enemy"
		enemy_data.max_hp = 40
		enemy_data.intent_cycle = [
			{"type": "attack",   "value": 6},
			{"type": "block",    "value": 5},
			{"type": "weakness", "value": 1}
		]
	## Phase 4: deck viewer and relic HUD button connections (Plan 07).
	if deck_button != null:
		deck_button.pressed.connect(_on_deck_button_pressed)
	if deck_close_btn != null:
		deck_close_btn.pressed.connect(func(): deck_viewer_layer.visible = false)
	_start_combat()

# ---------------------------------------------------------------------------
# Combat initialization
# ---------------------------------------------------------------------------

func _start_combat() -> void:
	## Build player entity from RunData.
	player_entity = CombatEntity.new()
	player_entity.max_hp = RunData.max_hp
	player_entity.hp = RunData.hp if RunData.hp > 0 else RunData.max_hp

	## Build enemy entity from EnemyData resource (D-09: stub hp=40).
	enemy_entity = CombatEntity.new()
	if enemy_data != null:
		enemy_entity.max_hp = enemy_data.max_hp
	else:
		enemy_entity.max_hp = 40
	enemy_entity.hp = enemy_entity.max_hp

	## WR-05: mix floor into seed so combats on different floors produce different shuffles.
	## Using raw dungeon_seed alone caused floor 1 and floor 2 initial hands to be identical.
	rng.seed = max(1, RunData.dungeon_seed + RunData.floor * 1000)

	## WR-04: validate enemy phase data contract before combat begins.
	_validate_enemy_phases()

	## Build draw pile from RunData.deck; fall back to hardcoded test deck if empty (D-03).
	var source_deck: Array[String]
	if RunData.deck.is_empty():
		source_deck = TEST_DECK.duplicate()
	else:
		source_deck = RunData.deck.duplicate()

	## Use CombatLogic.build_draw_pile for seeded shuffle.
	var shuffled: Array = CombatLogic.build_draw_pile(source_deck, rng)
	draw_pile.clear()
	for id in shuffled:
		draw_pile.append(id as String)

	discard_pile.clear()
	hand.clear()

	## Phase 4: apply relic combat-start effects (D-R-01, RELI-01).
	RelicRegistry.apply_combat_start_effects(player_entity)

	## Phase 6 D-B-03: arm the first-turn buff gate so buff_starting_card_draw
	## fires exactly once at the start of the first PLAYER_TURN of this combat.
	_first_player_turn_pending = true

	## Begin combat.
	_set_state(State.PLAYER_TURN)

# ---------------------------------------------------------------------------
# FSM Dispatcher
# ---------------------------------------------------------------------------

## The single gatekeeper for all state changes.
## State variable is ONLY assigned here — never outside this function.
## skip_draw: only meaningful for State.PLAYER_TURN; when true, skips block/energy reset
## and card draw (mid-turn resume after a card play — not a genuine new turn).
func _set_state(new_state: State, skip_draw: bool = false) -> void:
	state = new_state
	match state:
		State.PLAYER_TURN:
			_start_player_turn(skip_draw)
		State.CARD_RESOLVE:
			pass  # Transition only; resolution is synchronous in _handle_card_click().
		State.ENEMY_INTENT:
			_show_enemy_intent()
		State.ENEMY_TURN:
			_execute_enemy_turn()
		State.STATUS_PHASE:
			_run_status_phase()
		State.COMBAT_END:
			_end_combat()

# ---------------------------------------------------------------------------
# PLAYER_TURN
# ---------------------------------------------------------------------------

## skip_draw=false is the normal turn-start path (block reset, energy reset, draw 5 cards).
## skip_draw=true is the mid-turn resume path (after a card play): skips reset and draw,
## only re-enables controls and refreshes UI. Use _set_state(State.PLAYER_TURN) for both paths.
func _start_player_turn(skip_draw: bool = false) -> void:
	if not skip_draw:
		## D-10/D-11: Block resets at the START of the player's own turn (not in STATUS_PHASE).
		player_entity.status_effects["block"] = 0

		## D-06: Energy refills fully each turn; unused energy burns.
		current_energy = max_energy

		## Phase 4: apply relic turn-start effects (energy_crystal, ancient_tome first turn).
		var relic_bonuses: Dictionary = RelicRegistry.apply_turn_start_effects()
		current_energy += relic_bonuses.get("extra_energy", 0)
		## extra_draws: added to draw count below.
		var extra_draws: int = relic_bonuses.get("extra_draws", 0)

		## D-05: Draw 3 cards at turn start (plus any relic bonus draws).
		## Phase 6 D-B-03: +1 if buff_starting_card_draw owned AND this is the first player turn of the combat.
		## Subsequent turns receive only the base 3 + relic bonuses (no buff bonus).
		var starting_bonus: int = 0
		if _first_player_turn_pending and MetaData.permanent_buffs.get("buff_starting_card_draw", false):
			starting_bonus = 1
		_first_player_turn_pending = false   ## consume — first-turn flag clears regardless of buff ownership
		_draw_cards(3 + extra_draws + starting_bonus)

		## D-I-02: Show intent at every genuine turn start so player can see upcoming attack.
		_refresh_intent_display()

	## Re-enable controls (Pitfall 3: button must be enabled only in PLAYER_TURN).
	if end_turn_button != null:
		end_turn_button.disabled = false

	_update_ui()
	_update_hand_playability()

# ---------------------------------------------------------------------------
# Card Click Handling
# ---------------------------------------------------------------------------

## Called when a CardUI emits card_clicked. Only acts during PLAYER_TURN.
func _handle_card_click(card_data: CardData) -> void:
	if state != State.PLAYER_TURN:
		return

	if current_energy < card_data.cost:
		## D-02: Insufficient energy — flash warning on the card UI.
		## CardUI's flash_unplayable() is called via signal from the CardUI itself.
		## CombatScene signals back via find matching UI node.
		_flash_card_ui(card_data)
		return

	## Transition to CARD_RESOLVE to gate further input.
	_set_state(State.CARD_RESOLVE)

	## Resolve all effects on the card.
	var context: Dictionary = {"caster": player_entity, "target": enemy_entity, "draw_fn": _draw_cards}
	for effect in card_data.effects:
		effect.apply(context)

	## Deduct energy.
	current_energy -= card_data.cost

	## Emit signal for listeners (e.g., RunData stats, UI).
	Events.card_played.emit(card_data)

	## Phase 4: serpent_fang relic — first attack played each combat applies 1 Weakness (D-R-03).
	RelicRegistry.serpent_fang_check(card_data, enemy_entity)

	## Move card ID to discard pile.
	discard_pile.append(card_data.id)

	## Remove card from hand array.
	hand.erase(card_data)

	## Animate and free the CardUI node.
	_animate_card_play(card_data)

	## Update UI to reflect new energy/HP values.
	_update_ui()

	## Check if combat ended due to a damage effect.
	_check_combat_end()
	## CR-02: guard phase transition — skip if combat already ended this card play.
	## Without this guard, a killing blow triggers both _check_combat_end (→ COMBAT_END)
	## and _check_phase_transition, leaving _phase_transitioning = true as dangling state.
	if state != State.COMBAT_END:
		_check_phase_transition()

	## Return to PLAYER_TURN without redrawing cards (draw only happens at turn start).
	## skip_draw=true skips block/energy reset and card draw — mid-turn resume only.
	if state != State.COMBAT_END:
		_set_state(State.PLAYER_TURN, true)

# ---------------------------------------------------------------------------
# Draw / Discard cycle (COMB-03)
# ---------------------------------------------------------------------------

func _draw_cards(count: int) -> void:
	for _i in count:
		if draw_pile.is_empty():
			if discard_pile.is_empty():
				return  # No cards anywhere — stop drawing.
			_reshuffle_discard()
		var card_id: String = draw_pile.pop_back()
		var card_data: CardData = CardRegistry.get_card(card_id)
		if card_data == null:
			push_error("CombatScene._draw_cards: Unknown card ID in draw pile: " + card_id)
			continue
		## CRITICAL: deep_duplicate() prevents shared Resource mutation (D-12 / Phase 1).
		hand.append(card_data.deep_duplicate())
		_spawn_card_ui(hand.back())

## Reshuffles discard pile into draw pile (seeded Fisher-Yates via CombatLogic).
## Pitfall 4 mitigation: discard_pile.clear() called immediately after assign().
func _reshuffle_discard() -> void:
	draw_pile.assign(discard_pile)
	discard_pile.clear()
	## Re-shuffle using seeded RNG for reproducibility.
	## WR-05: typed intermediate surfaces element-type mismatches at the assignment site
	## rather than silently at the first pop_back() call far from the cause.
	var shuffled: Array[String] = []
	shuffled.assign(CombatLogic.build_draw_pile(draw_pile, rng))
	draw_pile.assign(shuffled)
	Events.deck_reshuffled.emit()

# ---------------------------------------------------------------------------
# End Turn
# ---------------------------------------------------------------------------

func _on_end_turn_pressed() -> void:
	if state != State.PLAYER_TURN:
		return

	## Pitfall 3: Disable button immediately to prevent double-transition.
	if end_turn_button != null:
		end_turn_button.disabled = true

	## Discard all remaining hand cards to discard pile.
	for card_data in hand:
		discard_pile.append(card_data.id)

	## Free all CardUI nodes in the hand area.
	if hand_area != null:
		for child in hand_area.get_children():
			child.queue_free()

	hand.clear()

	## Advance FSM.
	_set_state(State.ENEMY_INTENT)

# ---------------------------------------------------------------------------
# ENEMY_INTENT
# ---------------------------------------------------------------------------

func _refresh_intent_display() -> void:
	current_intent = _get_current_intent()
	## Show intent UI.
	if enemy_intent_display:
		enemy_intent_display.visible = true
	## Update intent icon and label for all 7 intent types (UI-SPEC.md §Intent Display Contract).
	if intent_icon and intent_label:
		match current_intent.get("type", ""):
			"attack":
				intent_icon.color = Color(0.898, 0.224, 0.208, 1)   # #E53935
				intent_label.text = "Attack %d" % current_intent.get("value", 0)
			"block":
				intent_icon.color = Color(0.118, 0.533, 0.898, 1)   # #1E88E5
				intent_label.text = "Block %d" % current_intent.get("value", 0)
			"weakness":
				intent_icon.color = Color(0.612, 0.153, 0.690, 1)   # #9C27B0
				intent_label.text = "Weakness %d" % current_intent.get("value", 0)
			"vulnerability":
				intent_icon.color = Color(1.0, 0.439, 0.263, 1)     # #FF7043
				intent_label.text = "Vulnerability %d" % current_intent.get("value", 0)
			"strength_buff":
				intent_icon.color = Color(0.957, 0.263, 0.212, 1)   # #F44336
				intent_label.text = "Strength +%d" % current_intent.get("value", 0)
			"multi_attack":
				intent_icon.color = Color(0.898, 0.224, 0.208, 1)   # #E53935
				intent_label.text = "x%d Attack %d" % [
					current_intent.get("hits", 1), current_intent.get("value", 0)]
			"attack_and_block":
				intent_icon.color = Color(0.898, 0.224, 0.208, 1)   # #E53935 (primary)
				intent_label.text = "Attack %d+Block %d" % [
					current_intent.get("value", 0), current_intent.get("block_value", 0)]
			"telegraph":
				intent_icon.color = Color(1.0, 0.702, 0.0, 1)       # #FFB300 Warning amber
				intent_label.text = "Rage!"
				## Boss phase telegraph banner — full-width panel over enemy area (UI-SPEC.md §Boss Phase Telegraph Contract).
				var banner := Panel.new()
				banner.name = "TelegraphBanner"
				banner.custom_minimum_size = Vector2(0, 48)   # 2xl height per UI-SPEC
				var panel_style := StyleBoxFlat.new()
				panel_style.bg_color = Color(0.1, 0.08, 0.0, 0.9)
				banner.add_theme_stylebox_override("panel", panel_style)
				banner.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
				var banner_label := Label.new()
				banner_label.text = "Rage!"
				banner_label.add_theme_font_size_override("font_size", 24)   # Display size per UI-SPEC
				banner_label.add_theme_color_override("font_color", Color(1.0, 0.702, 0.0, 1))
				banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				banner_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				banner.add_child(banner_label)
				$EnemyArea.add_child(banner)
				## CR-03: kill any existing telegraph tween before creating a new one.
				if _telegraph_tween != null and _telegraph_tween.is_valid():
					_telegraph_tween.kill()
				_telegraph_tween = create_tween().bind_node(self)
				_telegraph_tween.set_loops(3)   # CR-02: must precede any tween_property() calls
				_telegraph_tween.tween_property(intent_icon, "modulate:a", 0.0, 0.2).set_trans(Tween.TRANS_SINE)
				_telegraph_tween.tween_property(intent_icon, "modulate:a", 1.0, 0.2).set_trans(Tween.TRANS_SINE)
			_:
				intent_icon.color = Color(0.533, 0.533, 0.533, 1)
				intent_label.text = "???"

func _show_enemy_intent() -> void:
	_refresh_intent_display()   ## D-I-03: call extracted function first
	## Disable end turn button during intent display.
	if end_turn_button:
		end_turn_button.disabled = true
	## CRITICAL: Do NOT use `await` — use signal connection to avoid freed-node crash (Pitfall 2).
	var timer := get_tree().create_timer(INTENT_DISPLAY_DURATION)
	timer.timeout.connect(_on_intent_timer_timeout, CONNECT_ONE_SHOT)

func _on_intent_timer_timeout() -> void:
	## Guard: node may have been freed if the scene exited while the timer was pending.
	if not is_instance_valid(self):
		return
	## Guard: scene may have been restarted by the time this fires.
	if state == State.ENEMY_INTENT:
		_set_state(State.ENEMY_TURN)

# ---------------------------------------------------------------------------
# ENEMY_TURN
# ---------------------------------------------------------------------------

func _execute_enemy_turn() -> void:
	## D-11: Block resets at the START of the enemy's own turn.
	enemy_entity.status_effects["block"] = 0

	## WR-01: free ALL TelegraphBanner children, not just the first one found.
	## get_node_or_null() returns only the first match; get_children() catches duplicates
	## that could accumulate from unexpected double-fires.
	for child in $EnemyArea.get_children():
		if child.name == "TelegraphBanner":
			child.queue_free()

	var intent: Dictionary = _get_current_intent()

	match intent.get("type", ""):
		"attack":
			var base_damage: int = intent.get("value", 0)
			## CombatLogic.calculate_damage applies Strength/Weakness/Vulnerability modifiers.
			var final_damage: int = CombatLogic.calculate_damage(
				base_damage,
				enemy_entity.as_dict(),
				player_entity.as_dict()
			)
			player_entity.take_damage(final_damage)
			_flash_damage_on_hp_bar(player_hp_bar)
		"block":
			enemy_entity.status_effects["block"] = (
				enemy_entity.status_effects.get("block", 0) + intent.get("value", 0)
			)
		"weakness":
			## Apply weakness stacks to player entity.
			player_entity.status_effects["weakness"] = (
				player_entity.status_effects.get("weakness", 0) + intent.get("value", 0)
			)
		"vulnerability":
			## Apply vulnerability stacks to player entity (COMB-08).
			player_entity.status_effects["vulnerability"] = (
				player_entity.status_effects.get("vulnerability", 0) + intent.get("value", 0)
			)
		"strength_buff":
			## Increase enemy strength permanently (COMB-08).
			enemy_entity.status_effects["strength"] = (
				enemy_entity.status_effects.get("strength", 0) + intent.get("value", 0)
			)
		"multi_attack":
			## Deal damage N times, each hit processed through block separately (COMB-08).
			var hits: int = intent.get("hits", 1)
			var hit_dmg: int = intent.get("value", 0)
			for _h in range(hits):
				var dmg: int = CombatLogic.calculate_damage(
					hit_dmg, enemy_entity.as_dict(), player_entity.as_dict())
				player_entity.take_damage(dmg)
				_flash_damage_on_hp_bar(player_hp_bar)
		"attack_and_block":
			## Deal damage AND add block to self in one action (COMB-08).
			var base_dmg: int = intent.get("value", 0)
			var shield: int = intent.get("block_value", 0)
			var final_dmg: int = CombatLogic.calculate_damage(
				base_dmg, enemy_entity.as_dict(), player_entity.as_dict())
			player_entity.take_damage(final_dmg)
			_flash_damage_on_hp_bar(player_hp_bar)
			enemy_entity.status_effects["block"] = (
				enemy_entity.status_effects.get("block", 0) + shield
			)
		"telegraph":
			pass  # Zero damage — visual only. Banner shown in _show_enemy_intent(). (D-11, COMB-09)

	_clear_intent_display()

	## Advance intent index for next turn.
	_advance_enemy_intent()

	_update_ui()
	_set_state(State.STATUS_PHASE)

# ---------------------------------------------------------------------------
# STATUS_PHASE
# ---------------------------------------------------------------------------

func _run_status_phase() -> void:
	## D-11: Weakness and Vulnerability decay by 1 per turn (min 0) for BOTH entities.
	## Strength is a permanent buff (D-10) — NOT decremented here.
	## Block is NOT touched here — it resets at turn start, not STATUS_PHASE.
	for entity in [player_entity, enemy_entity]:
		for key in ["weakness", "vulnerability"]:
			entity.status_effects[key] = maxi(0, entity.status_effects.get(key, 0) - 1)

	_check_combat_end()

	if state != State.COMBAT_END:
		_set_state(State.PLAYER_TURN)

# ---------------------------------------------------------------------------
# Combat end detection
# ---------------------------------------------------------------------------

func _check_combat_end() -> void:
	if player_entity.hp <= 0 or enemy_entity.hp <= 0:
		_set_state(State.COMBAT_END)

# ---------------------------------------------------------------------------
# COMBAT_END
# ---------------------------------------------------------------------------

func _end_combat() -> void:
	## Disable all controls to prevent further input.
	if end_turn_button != null:
		end_turn_button.disabled = true

	var victory: bool = (enemy_entity.hp <= 0)

	## Show result overlay.
	_show_result(victory)
	_clear_intent_display()
	_update_ui()

	## Emit signals in order: player_died (if lost), then combat_ended.
	if not victory:
		Events.player_died.emit()

	Events.combat_ended.emit(victory)

	## Persist player HP to RunData (T-02-05-05: only written at COMBAT_END).
	RunData.hp = player_entity.hp

	## Schedule scene restart after delay — no await (Pitfall 2).
	var timer := get_tree().create_timer(COMBAT_END_DELAY)
	timer.timeout.connect(_on_restart_timer_timeout, CONNECT_ONE_SHOT)

## Phase 6 D-P-01 / D-P-02: end-of-run finalize for both loss and floor-3 boss victory.
## Order (D-S-06 / R-01 critical): compute df → award meta → snapshot → delete_run → reset → transition.
## Snapshot MUST happen BEFORE reset_for_new_run() wipes floor/deck/kills.
func _finalize_run(victory: bool) -> void:
	## 1. Compute Data Fragments earned (D-C-02): 5 per floor + 20 per boss + 50 victory bonus.
	var df_earned: int = 5 * RunData.floor
	if GameState.pending_room_type == "boss":
		df_earned += 20
	if victory:
		df_earned += 50
	## 2. Award df (persists meta.sav synchronously inside award_data_fragments).
	MetaData.award_data_fragments(df_earned)
	## 3. Snapshot for RunSummaryScene (R-01: BEFORE reset_for_new_run wipes state).
	GameState.pending_run_outcome = {
		"victory": victory,
		"floor": RunData.floor,
		"kills": RunStats.kills_this_run,
		"df_earned": df_earned,
		"deck": RunData.deck.duplicate(),
	}
	## 4. Delete run save (permadeath D-P-01 step 2).
	SaveManager.delete_run()
	## 5. Reset in-run state (applies permanent buffs via 06-02 RunData changes).
	RunData.reset_for_new_run()
	## 6. Consume pending_room_* before scene change so a dungeon reload reads cleanly.
	GameState.pending_room_id = -1
	GameState.pending_room_type = ""
	## 7. Transition to RunSummaryScene with the correct terminal phase.
	var target_phase: GameState.Phase = GameState.Phase.VICTORY if victory else GameState.Phase.DEATH
	GameState.transition_to(target_phase, "res://scenes/run_summary/run_summary_scene.tscn")

func _on_restart_timer_timeout() -> void:
	## Guard: node may have been freed if the scene exited while the timer was pending.
	if not is_instance_valid(self):
		return
	## CR-01 fix: DungeonScene is freed before combat_ended fires, so _on_combat_ended()
	## is an unreachable dead path. Persist the cleared room ID into RunData here instead,
	## using GameState.pending_room_id that DungeonScene set before the scene transition.
	var victory: bool = (enemy_entity != null and enemy_entity.hp <= 0)
	if victory:
		var room_id: int = GameState.pending_room_id
		if room_id != -1 and not RunData.cleared_rooms.has(room_id):
			RunData.cleared_rooms.append(room_id)
		## Phase 4: award credits on victory (D-S-03: 15–40 cr per enemy).
		var award_amount: int = rng.randi_range(15, 40)
		RunData.credits += award_amount
		_show_credit_award_popup(award_amount)
		## Phase 6 D-P-02: floor-3 boss kill = full-run victory → finalize, no RewardScene.
		if RunData.floor == 3 and GameState.pending_room_type == "boss":
			_finalize_run(true)
			return
		## Phase 4: non-boss victory → RewardScene (D-CR-01).
		## Pass floor loot card ID to RewardScene via GameState (consume-once pattern).
		GameState.pending_loot_card_id = _combat_loot_card_id
		_combat_loot_card_id = ""  ## consume
		GameState.pending_room_id = -1    # consume
		GameState.pending_room_type = ""  # consume
		GameState.transition_to(GameState.Phase.REWARD, "res://scenes/reward/reward_scene.tscn")
		return
	GameState.pending_room_id = -1    # consume
	GameState.pending_room_type = ""  # consume
	## Phase 6 D-P-01: loss path → finalize run (delete save, award df, snapshot, reset, transition to DEATH).
	_finalize_run(false)
	return

# ---------------------------------------------------------------------------
# Enemy intent helpers
# ---------------------------------------------------------------------------

## Returns the current intent Dictionary based on enemy_entity's intent_index.
## intent_index is stored in a companion var since CombatEntity uses status_effects dict.
var _enemy_intent_index: int = 0

## Phase index tracking for multi-phase bosses (D-11). Starts at 0 (first phase).
var _current_phase_index: int = 0
## True when a phase transition just fired and the next _get_current_intent() call
## must return the telegraph intent. Guards against double-fire (Pitfall 4).
var _phase_transitioning: bool = false

func _get_current_intent() -> Dictionary:
	if _phase_transitioning:
		_phase_transitioning = false
		return {"type": "telegraph", "value": 0, "message": "Rage!"}
	if enemy_data == null:
		return {"type": "attack", "value": 6}
	# Multi-phase boss: use current phase cycle
	if not enemy_data.phases.is_empty() and _current_phase_index < enemy_data.phases.size():
		var phase_cycle: Array = enemy_data.phases[_current_phase_index].get("cycle", [])
		if not phase_cycle.is_empty():
			return phase_cycle[_enemy_intent_index % phase_cycle.size()]
	# Regular enemy: use intent_cycle
	if enemy_data.intent_cycle.is_empty():
		return {"type": "attack", "value": 6}
	return enemy_data.intent_cycle[_enemy_intent_index % enemy_data.intent_cycle.size()]

func _advance_enemy_intent() -> void:
	_enemy_intent_index += 1

## Checks if enemy HP has crossed a phase threshold. Guards against double-fire (Pitfall 4).
## Called from _handle_card_click() after _check_combat_end().
## Reads phases[_current_phase_index].hp_threshold — "transition when HP drops to this fraction".
func _check_phase_transition() -> void:
	if enemy_data == null or enemy_data.phases.is_empty():
		return
	if _phase_transitioning:
		return   # Already transitioning — prevent double-fire (Pitfall 4)
	if _current_phase_index >= enemy_data.phases.size() - 1:
		return   # Already on final phase
	var current_phase: Dictionary = enemy_data.phases[_current_phase_index]
	var threshold: float = current_phase.get("hp_threshold", 0.0)
	var next_index: int = _current_phase_index + 1
	if float(enemy_entity.hp) / float(enemy_entity.max_hp) <= threshold:
		_current_phase_index = next_index
		_enemy_intent_index = 0   # Reset cycle index for new phase
		_phase_transitioning = true

## WR-04: validate the enemy phase data contract. Logs push_warning() for:
## - intermediate phases (not the last) with hp_threshold <= 0.0 (boss never transitions)
## - last phase with hp_threshold != 0.0 (sentinel value required by _check_phase_transition)
## Called from _start_combat() before the first state transition.
func _validate_enemy_phases() -> void:
	if enemy_data == null or enemy_data.phases.is_empty():
		return
	for i in range(enemy_data.phases.size() - 1):
		var t: float = enemy_data.phases[i].get("hp_threshold", 0.0)
		if t <= 0.0:
			push_warning("EnemyData '%s': phase[%d].hp_threshold is %f — intermediate phases must be > 0.0" % [enemy_data.enemy_name, i, t])
	var last_t: float = enemy_data.phases.back().get("hp_threshold", -1.0)
	if last_t != 0.0:
		push_warning("EnemyData '%s': last phase hp_threshold is %f — must be 0.0" % [enemy_data.enemy_name, last_t])

# ---------------------------------------------------------------------------
# CardUI lifecycle
# ---------------------------------------------------------------------------

## Spawns a CardUI node for a given CardData and adds it to the hand area.
## Uses preload() for the card_ui scene; connects card_clicked to _on_card_clicked.
func _spawn_card_ui(card_data: CardData) -> void:
	var card_ui_scene: PackedScene = preload("res://scenes/combat/card_ui.tscn")
	var card_ui: CardUI = card_ui_scene.instantiate() as CardUI
	if card_ui == null:
		push_error("CombatScene._spawn_card_ui: card_ui.tscn did not produce a CardUI node")
		return
	card_ui.setup(card_data)
	card_ui.card_clicked.connect(_on_card_clicked)
	if hand_area != null:
		hand_area.add_child(card_ui)
	## Update playability state immediately after adding to tree.
	card_ui.set_playable(current_energy >= card_data.cost)

## Receives card_clicked signal from CardUI; guards on PLAYER_TURN (T-02-06-02).
func _on_card_clicked(card_data: CardData) -> void:
	if state != State.PLAYER_TURN:
		return
	_handle_card_click(card_data)

## Updates playability visual on all CardUI nodes currently in the hand.
func _update_hand_playability() -> void:
	if hand_area == null:
		return
	for child in hand_area.get_children():
		if child is CardUI:
			child.set_playable(current_energy >= child.card_data.cost)

# ---------------------------------------------------------------------------
# UI Update Methods (Plan 06 — wired via @onready to combat_scene.tscn)
# ---------------------------------------------------------------------------

## Refreshes all UI labels and bars from current entity/energy/pile state.
## All node refs guarded with null checks per T-02-06-01 (silent missing update on wrong path).
func _update_ui() -> void:
	if player_hp_bar:
		player_hp_bar.max_value = player_entity.max_hp
		player_hp_bar.value = player_entity.hp
	if player_hp_label:
		player_hp_label.text = "%d / %d HP" % [player_entity.hp, player_entity.max_hp]
	if enemy_hp_bar:
		enemy_hp_bar.max_value = enemy_entity.max_hp
		enemy_hp_bar.value = enemy_entity.hp
	if enemy_hp_label:
		enemy_hp_label.text = "%d / %d HP" % [enemy_entity.hp, enemy_entity.max_hp]
	if energy_label:
		energy_label.text = "%d / %d Energy" % [current_energy, max_energy]
		energy_label.modulate = Color("#888888") if current_energy == 0 else Color("#EAEAEA")
	if draw_count_label:
		draw_count_label.text = "Draw: %d" % draw_pile.size()
	if discard_count_label:
		discard_count_label.text = "Discard: %d" % discard_pile.size()
	if enemy_name_label and enemy_data:
		enemy_name_label.text = enemy_data.enemy_name
	## Phase 4: credits display (ECON-01).
	if credits_label != null:
		credits_label.text = "%d cr" % RunData.credits
	## Phase 4: deck button count (UI-04).
	if deck_button != null:
		var total: int = draw_pile.size() + hand.size() + discard_pile.size()
		deck_button.text = "Deck (%d)" % total
	## Phase 4: relic row (RELI-03).
	_update_relic_row()

## Hides the intent display (called after ENEMY_TURN completes and at COMBAT_END).
func _clear_intent_display() -> void:
	if enemy_intent_display:
		enemy_intent_display.visible = false

## Flashes a ProgressBar with Destructive red to indicate damage taken.
## Uses bind_node() so the tween is cleaned up if the bar node is freed.
func _flash_damage_on_hp_bar(bar: ProgressBar) -> void:
	if bar == null:
		return
	var tween := create_tween().bind_node(bar)
	tween.tween_property(bar, "modulate", Color("#FF4444"), 0.1)
	tween.tween_property(bar, "modulate", Color.WHITE, 0.1)

## Shows the victory or defeat overlay label at COMBAT_END.
func _show_result(victory: bool) -> void:
	if result_label:
		result_label.visible = true
		if victory:
			result_label.text = "You Win!"
			result_label.modulate = Color("#4CAF50")
		else:
			result_label.text = "You Lose!"
			result_label.modulate = Color("#E53935")

## Flashes the unplayable warning on the CardUI corresponding to card_data.
func _flash_card_ui(card_data: CardData) -> void:
	if hand_area == null:
		return
	for child in hand_area.get_children():
		if child is CardUI and child.card_data == card_data:
			child.flash_unplayable()
			return

## Triggers the play animation and frees the CardUI for the given card_data.
func _animate_card_play(card_data: CardData) -> void:
	if hand_area == null:
		return
	for child in hand_area.get_children():
		if child is CardUI and child.card_data == card_data:
			child.animate_play_and_free()
			return

## Phase 4: Toggle deck viewer overlay (UI-04, D-DV-01).
func _on_deck_button_pressed() -> void:
	if deck_viewer_layer == null:
		return
	if deck_viewer_layer.visible:
		deck_viewer_layer.visible = false
	else:
		_populate_deck_viewer()
		deck_viewer_layer.visible = true

## Populates the deck viewer with current RunData.deck contents.
func _populate_deck_viewer() -> void:
	if card_list_vbox == null or deck_viewer_title == null:
		return
	for child in card_list_vbox.get_children():
		child.queue_free()
	deck_viewer_title.text = "Your Deck — %d cards" % RunData.deck.size()
	if deck_viewer_empty_label != null:
		deck_viewer_empty_label.visible = RunData.deck.is_empty()
	for card_id in RunData.deck:
		var card: CardData = CardRegistry.get_card(card_id)
		if card == null:
			continue
		var row := Label.new()
		row.text = "%s  %d cr  · %s" % [card.card_name, card.cost, card.description]
		row.add_theme_font_size_override("font_size", 14)
		card_list_vbox.add_child(row)

## Phase 4: Populate relic HUD row with active relics (RELI-03).
func _update_relic_row() -> void:
	if relic_row == null:
		return
	for child in relic_row.get_children():
		child.queue_free()
	var count: int = 0
	for relic_id in RunData.relics:
		if count >= 6:  ## UI-SPEC max 6 visible (Surface 3 constraint)
			break
		var relic: RelicData = RelicRegistry.get_relic(relic_id)
		if relic == null:
			continue
		var icon := ColorRect.new()
		icon.color = relic.placeholder_color
		icon.custom_minimum_size = Vector2(24, 24)
		icon.tooltip_text = "%s — %s" % [relic.relic_name, relic.description]
		relic_row.add_child(icon)
		count += 1

## Phase 4: Escape key closes deck viewer overlay (T-04-07-01).
func _input(event: InputEvent) -> void:
	if deck_viewer_layer != null and deck_viewer_layer.visible:
		if event.is_action_pressed("ui_cancel"):
			deck_viewer_layer.visible = false
			get_viewport().set_input_as_handled()

## Phase 4: Shows a floating "+N cr" label after combat victory (UI-SPEC §Surface 6).
## Uses bind_node() Tween — never await (Pitfall 2 pattern).
func _show_credit_award_popup(amount: int) -> void:
	var award_label := Label.new()
	award_label.text = "+%d cr" % amount
	award_label.add_theme_font_size_override("font_size", 24)
	award_label.add_theme_color_override("font_color", Color(1.0, 0.843, 0.0, 1))
	award_label.z_index = 10
	add_child(award_label)
	award_label.position = get_viewport_rect().size / 2
	var tween := create_tween().bind_node(self)
	tween.tween_property(award_label, "modulate:a", 1.0, 0.1)
	tween.tween_interval(0.8)
	tween.tween_property(award_label, "position:y", award_label.position.y - 24.0, 0.5)
	tween.tween_property(award_label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(award_label.queue_free)
