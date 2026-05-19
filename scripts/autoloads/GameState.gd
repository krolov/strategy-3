extends Node

## Scene phase tracker. The ONLY place that calls change_scene_to_file().
## Does NOT hold in-run content (hp, deck, gold) — that belongs in RunData.
enum Phase { MAIN_MENU, DUNGEON, COMBAT, SHOP, REWARD, REST, DEATH, VICTORY }

var current_phase: Phase = Phase.MAIN_MENU

## Pending enemy Resource for DungeonScene → CombatScene handoff (D-11, Phase 3).
## Set by DungeonScene before calling transition_to(COMBAT, ...).
## Cleared by CombatScene._ready() immediately after reading (consume-once pattern).
var pending_enemy: EnemyData = null

## Pending room ID for the combat transition (CR-01 fix).
## Set by DungeonScene._handle_room_entry() before transitioning to combat.
## Read by CombatScene._on_restart_timer_timeout() to persist cleared state to RunData.
## Reset to -1 after consumption.
var pending_room_id: int = -1

## Pending room type for the combat transition (CR-01 fix).
## Set by DungeonScene._handle_room_entry() before transitioning to combat.
## Read by CombatScene._on_restart_timer_timeout() to detect boss victory.
## Reset to "" after consumption.
var pending_room_type: String = ""

## Pending floor loot card ID for DungeonScene → RewardScene handoff (D-CR-03, Phase 4).
## Set by CombatScene._on_restart_timer_timeout() when the cleared room had floor_loot=true.
## Cleared by RewardScene._ready() immediately after reading (consume-once pattern).
var pending_loot_card_id: String = ""

## Transition to a new game phase and optionally swap the scene.
## All scene transitions in the game MUST go through this method.
func transition_to(phase: Phase, scene_path: String = "") -> void:
	current_phase = phase
	if scene_path != "":
		get_tree().change_scene_to_file(scene_path)
