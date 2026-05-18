extends Node

## RelicRegistry — 7th autoload. Stub created in Phase 4 Plan 02.
## Full implementation (preload, get_relic, apply_combat_start_effects) in Phase 4 Plan 03.

var _relics: Dictionary = {}

func get_relic(id: String):  ## untyped return until RelicData class exists (Plan 03)
	return _relics.get(id, null)

func get_all_ids() -> Array:
	return _relics.keys()

func apply_combat_start_effects(_player_entity) -> void:
	pass  ## Phase 4 Plan 03 implements this

func apply_turn_start_effects(_player_entity) -> void:
	pass  ## Phase 4 Plan 03 implements this
