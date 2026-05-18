extends Node

## Scene phase tracker. The ONLY place that calls change_scene_to_file().
## Does NOT hold in-run content (hp, deck, gold) — that belongs in RunData.
enum Phase { MAIN_MENU, DUNGEON, COMBAT, SHOP, REWARD, DEATH, VICTORY }

var current_phase: Phase = Phase.MAIN_MENU

## Pending enemy Resource for DungeonScene → CombatScene handoff (D-11, Phase 3).
## Set by DungeonScene before calling transition_to(COMBAT, ...).
## Cleared by CombatScene._ready() immediately after reading (consume-once pattern).
var pending_enemy: EnemyData = null

## Transition to a new game phase and optionally swap the scene.
## All scene transitions in the game MUST go through this method.
func transition_to(phase: Phase, scene_path: String = "") -> void:
	current_phase = phase
	if scene_path != "":
		get_tree().change_scene_to_file(scene_path)
