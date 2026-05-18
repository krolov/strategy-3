class_name EnemyData
extends Resource

## Stub enemy definition for Phase 2. Phase 3 extends this with more enemy types.
## intent_cycle format: Array of Dictionaries, each: {"type": "attack"|"block"|"weakness", "value": int}
## Example for stub enemy (D-07/D-04): [{"type":"attack","value":6}, {"type":"block","value":5}, {"type":"weakness","value":1}]
##
## NOTE: Array[Dictionary] typed arrays are not supported in GDScript for @export.
## Use plain Array — intent_cycle entries are validated at runtime by CombatScene.

@export var enemy_name: String = ""
@export var max_hp: int = 40
@export var intent_cycle: Array = []
@export var phases: Array = []
## Format: [ { "cycle": Array[Dictionary], "hp_threshold": float }, ... ]
## Empty array = regular enemy (no phase transitions). Per D-11.
## Last entry hp_threshold must be 0.0 (final phase — never transitions further).
