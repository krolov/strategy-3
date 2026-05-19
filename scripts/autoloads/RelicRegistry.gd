extends Node

const RelicData = preload("res://scripts/resources/relic_data.gd")

## Phase 6 D-U-02: 5 placeholder unlockable relics registered at boot.
## Effects + art are stub — Phase 8 will re-author.
## Filtered out of reward pools until MetaData.unlocked_relics.has(id) — see get_unlocked_pool().
const UNLOCKABLE_RELIC_IDS: Array[String] = [
	"unlockable_relic_01", "unlockable_relic_02", "unlockable_relic_03",
	"unlockable_relic_04", "unlockable_relic_05",
]

## RelicRegistry — 7th autoload. Mirrors CardRegistry exactly.
## Preloads all relic .tres at boot; provides get_relic(id) lookup.
## Owns relic passive effect application (combat_start, turn_start, room_entered, card_played).
##
## D-R-01: Effects are event-driven. For signals (room_entered, card_played): lambdas connected here.
## For combat_started: CombatScene calls apply_combat_start_effects() directly after _start_combat()
## because Events has no combat_started signal — room_entered is unreliable mid-combat-init.

var _relics: Dictionary = {}  # id -> RelicData
## Stored to allow disconnection on run reset (Phase 6).
var _relic_connections: Array[Callable] = []

## Serpent Fang per-combat state: true after first attack card fires the weakness.
var _serpent_fang_used: bool = false

## Pending extras — reset per combat by apply_combat_start_effects().
var _pending_extra_draws: int = 0
var _pending_extra_energy: int = 0

func _ready() -> void:
	## Explicit preloads — all 10 relics known at authoring time (no DirAccess, per A2).
	_register(load("res://data/relics/iron_plating.tres"))
	_register(load("res://data/relics/energy_crystal.tres"))
	_register(load("res://data/relics/serpent_fang.tres"))
	_register(load("res://data/relics/berserker_ring.tres"))
	_register(load("res://data/relics/thornmail.tres"))
	_register(load("res://data/relics/lucky_coin.tres"))
	_register(load("res://data/relics/blood_chalice.tres"))
	_register(load("res://data/relics/ancient_tome.tres"))
	_register(load("res://data/relics/shadow_cloak.tres"))
	_register(load("res://data/relics/whetstone.tres"))
	## Phase 6 D-U-02: placeholder unlockable relics — gated by MetaData.unlocked_relics in get_unlocked_pool().
	for uid in UNLOCKABLE_RELIC_IDS:
		_register(load("res://data/relics/%s.tres" % uid))
	_connect_signal_driven_relics()

func _register(relic: RelicData) -> void:
	if relic == null:
		push_error("RelicRegistry._register: null RelicData — check .tres file path")
		return
	_relics[relic.id] = relic

func get_relic(id: String) -> RelicData:
	return _relics.get(id, null)

func get_all_ids() -> Array:
	return _relics.keys()

## Phase 6 D-U-03: returns 10 base relics always + unlockables whose id is in MetaData.unlocked_relics.
## RewardScene/ShopScene/treasure-room pickers must call this instead of get_all_ids()
## (D-U-04 call-site rewiring is scoped to Phase 6 plan 05).
func get_unlocked_pool() -> Array:
	var pool: Array = []
	for id in _relics.keys():
		var is_base: bool = not (id as String).begins_with("unlockable_")
		if is_base or MetaData.unlocked_relics.has(id):
			pool.append(_relics[id])
	return pool

## Called from CombatScene._start_combat() after player_entity is initialized.
## Applies "combat_started" trigger relics: add_block, add_strength, heal_hp, draw_extra, add_energy.
## draw_extra and add_energy are stored as pending amounts read by apply_turn_start_effects().
func apply_combat_start_effects(player_entity) -> void:
	_serpent_fang_used = false  ## reset per-combat serpent_fang state
	_pending_extra_draws = 0
	_pending_extra_energy = 0
	for relic_id in RunData.relics:
		var relic: RelicData = get_relic(relic_id)
		if relic == null:
			push_warning("RelicRegistry: unknown relic ID in RunData.relics: %s" % relic_id)
			continue
		if relic.trigger_signal != "combat_started":
			continue
		match relic.effect_type:
			"add_block":
				player_entity.status_effects["block"] = (
					player_entity.status_effects.get("block", 0) + relic.effect_value)
			"add_strength":
				player_entity.status_effects["strength"] = (
					player_entity.status_effects.get("strength", 0) + relic.effect_value)
			"heal_hp":
				player_entity.hp = mini(
					player_entity.hp + relic.effect_value, player_entity.max_hp)
			"draw_extra":
				## Stored as pending extra draw; CombatScene reads via apply_turn_start_effects()
				## in _start_player_turn().
				_pending_extra_draws += relic.effect_value
			"add_energy":
				## Stored as pending energy bonus; CombatScene reads via apply_turn_start_effects().
				_pending_extra_energy += relic.effect_value

## Called from CombatScene._start_player_turn() to apply turn-start relic effects.
## Returns a Dictionary with keys "extra_draws" and "extra_energy".
## These are per-combat bonuses (not per-turn), so reset after first turn.
func apply_turn_start_effects() -> Dictionary:
	var result: Dictionary = {
		"extra_draws": _pending_extra_draws,
		"extra_energy": _pending_extra_energy
	}
	## Reset after first turn — combat bonuses do not repeat each turn.
	_pending_extra_draws = 0
	_pending_extra_energy = 0
	return result

## Connect signal-driven relics (lucky_coin via room_entered, serpent_fang via card_played).
## Called once in _ready() — autoload lifetime means no double-connection per game session.
func _connect_signal_driven_relics() -> void:
	## lucky_coin: room_entered → add 5 credits if lucky_coin is active
	var lucky_coin_cb := func(room_id: int, _room_type: String) -> void:
		if RunData.relics.has("lucky_coin"):
			RunData.credits += 5
	Events.room_entered.connect(lucky_coin_cb)
	_relic_connections.append(lucky_coin_cb)

	## serpent_fang: card_played — CombatScene calls serpent_fang_check() after each card play
	## instead of connecting here (simpler; avoids needing a scene reference in a lambda).
	## This method is the connection point for Phase 5+ refinement if needed.

func serpent_fang_check(card_data: CardData, enemy_entity) -> void:
	## Called by CombatScene after card_played signal emit, only during COMBAT state.
	## Applies 1 Weakness to enemy if serpent_fang is active and first attack this combat.
	if not RunData.relics.has("serpent_fang"):
		return
	if _serpent_fang_used:
		return
	## Check if card has a DamageEffect (attack card). DamageEffect has class_name declared.
	for effect in card_data.effects:
		if effect is DamageEffect:
			_serpent_fang_used = true
			enemy_entity.status_effects["weakness"] = (
				enemy_entity.status_effects.get("weakness", 0) + 1)
			return
