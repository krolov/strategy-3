class_name RelicData
extends Resource

## Relic definition — loaded from .tres files in data/relics/.
## NEVER store RelicData Resource objects in RunData.relics.
## Always store the .id string. Look up via RelicRegistry.get_relic(id).

@export var id: String = ""
@export var relic_name: String = ""
@export var description: String = ""
@export var art: Texture2D          ## null in Phase 4 (programmer art — placeholder_color used instead)
@export var trigger_signal: String = ""   ## Matches Events signal name: "combat_started", "card_played", "room_entered", or "none"
@export var effect_type: String = ""      ## e.g. "add_block", "add_strength", "add_credits", "heal_hp", "draw_extra", "add_energy", "on_attack_add_weakness"
@export var effect_value: int = 0
@export var placeholder_color: Color = Color(0.533, 0.533, 0.533, 1)  ## ColorRect icon tint for programmer art
