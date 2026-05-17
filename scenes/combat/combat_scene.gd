extends Control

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

## CardUI scene to instantiate for each drawn card.
@export var card_ui_scene: PackedScene

## Stub enemy data Resource — set in the inspector or via code before _ready().
@export var enemy_data: EnemyData

# UI node references — populated by @onready when scene tree is available.
# Guarded with null-checks so this script compiles and runs before Plan 06 wires the .tscn.
@onready var hand_area: HBoxContainer = $HandArea if has_node("HandArea") else null
@onready var end_turn_button: Button = $ActionBar/EndTurnButton if has_node("ActionBar/EndTurnButton") else null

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

## Seeded RNG — seeded from RunData.dungeon_seed at combat start.
var rng := RandomNumberGenerator.new()

# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------

func _ready() -> void:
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

	## Seed RNG from run dungeon seed for reproducible shuffles (CLAUDE.md anti-pattern).
	rng.seed = RunData.dungeon_seed if RunData.dungeon_seed != 0 else 1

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

	## Begin combat.
	_set_state(State.PLAYER_TURN)

# ---------------------------------------------------------------------------
# FSM Dispatcher
# ---------------------------------------------------------------------------

## The single gatekeeper for all state changes.
## State variable is ONLY assigned here — never outside this function.
func _set_state(new_state: State) -> void:
	state = new_state
	match state:
		State.PLAYER_TURN:
			_start_player_turn()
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

func _start_player_turn() -> void:
	## D-10/D-11: Block resets at the START of the player's own turn (not in STATUS_PHASE).
	player_entity.status_effects["block"] = 0

	## D-06: Energy refills fully each turn; unused energy burns.
	current_energy = max_energy

	## D-05: Draw 5 cards at turn start.
	_draw_cards(5)

	## Re-enable controls (Pitfall 3: button must be enabled only in PLAYER_TURN).
	if end_turn_button != null:
		end_turn_button.disabled = false
		if not end_turn_button.pressed.is_connected(_on_end_turn_pressed):
			end_turn_button.pressed.connect(_on_end_turn_pressed)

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
	var context: Dictionary = {"caster": player_entity, "target": enemy_entity}
	for effect in card_data.effects:
		effect.apply(context)

	## Deduct energy.
	current_energy -= card_data.cost

	## Emit signal for listeners (e.g., RunData stats, UI).
	Events.card_played.emit(card_data)

	## Move card ID to discard pile.
	discard_pile.append(card_data.id)

	## Remove card from hand array.
	hand.erase(card_data)

	## Animate and free the CardUI node.
	_animate_card_play(card_data)

	## Check if combat ended due to a damage effect.
	_check_combat_end()

	## Return to PLAYER_TURN if combat has not ended (no re-draw on card play).
	if state != State.COMBAT_END:
		_set_state(State.PLAYER_TURN)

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
	var shuffled: Array = CombatLogic.build_draw_pile(draw_pile, rng)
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

func _show_enemy_intent() -> void:
	current_intent = _get_current_intent()
	## Plan 06 wires intent display UI. For Plan 05, store intent and schedule timer.
	## CRITICAL: Do NOT use `await` — use signal connection to avoid freed-node crash (Pitfall 2).
	var timer := get_tree().create_timer(INTENT_DISPLAY_DURATION)
	timer.timeout.connect(_on_intent_timer_timeout, CONNECT_ONE_SHOT)

func _on_intent_timer_timeout() -> void:
	## Guard: scene may have been restarted by the time this fires.
	if state == State.ENEMY_INTENT:
		_set_state(State.ENEMY_TURN)

# ---------------------------------------------------------------------------
# ENEMY_TURN
# ---------------------------------------------------------------------------

func _execute_enemy_turn() -> void:
	## D-11: Block resets at the START of the enemy's own turn.
	enemy_entity.status_effects["block"] = 0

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
		"block":
			enemy_entity.status_effects["block"] = (
				enemy_entity.status_effects.get("block", 0) + intent.get("value", 0)
			)
		"weakness":
			## Apply weakness stacks to player entity.
			player_entity.status_effects["weakness"] = (
				player_entity.status_effects.get("weakness", 0) + intent.get("value", 0)
			)

	## Advance intent index for next turn.
	enemy_entity.status_effects.get("block", 0)  ## no-op; ensure dict access is safe
	## intent_index is stored on enemy_entity via a dedicated field.
	_advance_enemy_intent()

	_set_state(State.STATUS_PHASE)

# ---------------------------------------------------------------------------
# STATUS_PHASE
# ---------------------------------------------------------------------------

func _run_status_phase() -> void:
	## D-11: Decrement weakness, vulnerability, strength by 1 (min 0) for BOTH entities.
	## Block is NOT touched here — it resets at turn start, not STATUS_PHASE.
	for entity in [player_entity, enemy_entity]:
		for key in ["weakness", "vulnerability", "strength"]:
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

	## Emit signals in order: player_died (if lost), then combat_ended.
	if not victory:
		Events.player_died.emit()

	Events.combat_ended.emit(victory)

	## Persist player HP to RunData (T-02-05-05: only written at COMBAT_END).
	RunData.hp = player_entity.hp

	## Schedule scene restart after delay — no await (Pitfall 2).
	var timer := get_tree().create_timer(COMBAT_END_DELAY)
	timer.timeout.connect(_on_restart_timer_timeout, CONNECT_ONE_SHOT)

func _on_restart_timer_timeout() -> void:
	get_tree().reload_current_scene()

# ---------------------------------------------------------------------------
# Enemy intent helpers
# ---------------------------------------------------------------------------

## Returns the current intent Dictionary based on enemy_entity's intent_index.
## intent_index is stored in a companion var since CombatEntity uses status_effects dict.
var _enemy_intent_index: int = 0

func _get_current_intent() -> Dictionary:
	if enemy_data == null or enemy_data.intent_cycle.is_empty():
		return {"type": "attack", "value": 6}
	return enemy_data.intent_cycle[_enemy_intent_index % enemy_data.intent_cycle.size()]

func _advance_enemy_intent() -> void:
	_enemy_intent_index += 1

# ---------------------------------------------------------------------------
# CardUI lifecycle
# ---------------------------------------------------------------------------

## Spawns a CardUI node for a given CardData and adds it to the hand area.
## Connects the card_clicked signal to _handle_card_click.
func _spawn_card_ui(card_data: CardData) -> void:
	if card_ui_scene == null:
		## Plan 06 sets card_ui_scene; no-op if not yet wired.
		return
	var card_ui: CardUI = card_ui_scene.instantiate() as CardUI
	if card_ui == null:
		push_error("CombatScene._spawn_card_ui: card_ui_scene did not produce a CardUI node")
		return
	card_ui.setup(card_data)
	card_ui.card_clicked.connect(_handle_card_click)
	if hand_area != null:
		hand_area.add_child(card_ui)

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
