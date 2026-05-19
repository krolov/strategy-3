extends GutTest

## Phase 6 D-R-03 + D-R-05: tests for main_scene._resolve_continue_routing pure helper.
##
## The helper converts a save dict into a routing decision {phase, scene_path}
## with no side effects (no autoload mutations, no scene changes). Tests instantiate
## main_scene.gd directly so they never call change_scene_to_file.
##
## D-R-05 limitation tested: last_phase == COMBAT cannot be resumed because
## GameState.pending_enemy is in-memory only; helper falls back to DUNGEON.

const MainScene = preload("res://scenes/main/main_scene.gd")

func _make_scene() -> Node:
	return MainScene.new()

func test_resolve_continue_empty_dict_returns_sentinel() -> void:
	var scene := _make_scene()
	var result: Dictionary = scene._resolve_continue_routing({})
	assert_eq(result.get("phase"), -1, "empty dict → sentinel phase -1 (no save)")
	assert_eq(result.get("scene_path"), "", "empty dict → empty scene_path (no save)")
	scene.free()

func test_resolve_continue_dungeon_phase_passes_through() -> void:
	var scene := _make_scene()
	var data := {
		"last_phase": int(GameState.Phase.DUNGEON),
		"last_scene_path": "res://scenes/dungeon/dungeon_scene.tscn"
	}
	var result: Dictionary = scene._resolve_continue_routing(data)
	assert_eq(result.get("phase"), int(GameState.Phase.DUNGEON), "DUNGEON phase passes through")
	assert_eq(result.get("scene_path"), "res://scenes/dungeon/dungeon_scene.tscn", "DUNGEON scene path passes through")
	scene.free()

func test_resolve_continue_combat_falls_back_to_dungeon() -> void:
	## D-R-05: COMBAT cannot resume — pending_enemy is in-memory only.
	## Helper must rewrite the routing to DUNGEON so player returns to room.
	var scene := _make_scene()
	var data := {
		"last_phase": int(GameState.Phase.COMBAT),
		"last_scene_path": "res://scenes/combat/combat_scene.tscn"
	}
	var result: Dictionary = scene._resolve_continue_routing(data)
	assert_eq(result.get("phase"), int(GameState.Phase.DUNGEON), "COMBAT falls back to DUNGEON (D-R-05)")
	assert_eq(result.get("scene_path"), "res://scenes/dungeon/dungeon_scene.tscn", "COMBAT scene rewritten to dungeon scene (D-R-05)")
	scene.free()

func test_resolve_continue_missing_keys_use_defaults() -> void:
	## Legacy save without last_phase / last_scene_path keys: defensive defaults to DUNGEON.
	var scene := _make_scene()
	var data := {"hp": 30}  ## partial dict — no last_phase / last_scene_path
	var result: Dictionary = scene._resolve_continue_routing(data)
	assert_eq(result.get("phase"), int(GameState.Phase.DUNGEON), "missing last_phase → DUNGEON default")
	assert_eq(result.get("scene_path"), "res://scenes/dungeon/dungeon_scene.tscn", "missing last_scene_path → dungeon default")
	scene.free()
