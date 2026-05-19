extends Node

## File I/O service. The ONLY class that reads/writes user:// paths (D-04).
## Serialises to plain Dictionary — never store Resource objects in save files (CLAUDE.md).

const RUN_SAVE_PATH = "user://run.sav"
const META_SAVE_PATH = "user://meta.sav"

## Phase 6 D-R-02: maps GameState.Phase to its default scene path. Used in save_run to record
## last_scene_path so main_scene._on_continue_pressed can restore to the right scene.
func _scene_path_for_phase(phase: int) -> String:
	match phase:
		int(GameState.Phase.DUNGEON): return "res://scenes/dungeon/dungeon_scene.tscn"
		int(GameState.Phase.COMBAT):  return "res://scenes/combat/combat_scene.tscn"
		int(GameState.Phase.SHOP):    return "res://scenes/shop/shop_scene.tscn"
		int(GameState.Phase.REWARD):  return "res://scenes/reward/reward_scene.tscn"
		int(GameState.Phase.REST):    return "res://scenes/rest/rest_scene.tscn"
		_: return "res://scenes/dungeon/dungeon_scene.tscn"

func save_run(run_data: RunData) -> void:
	var file := FileAccess.open(RUN_SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: could not open run save for writing: " + str(FileAccess.get_open_error()))
		return
	## Serialize to plain Dictionary — primitives and Array[String] only, no Resource objects.
	## This keeps saves forward-compatible across schema changes in future phases.
	file.store_var({
		"hp": run_data.hp,
		"max_hp": run_data.max_hp,
		"credits": run_data.credits,  ## Phase 4 rename: key changed from "gold" to "credits" (D-S-04).
		"floor": run_data.floor,
		"deck": run_data.deck,
		"relics": run_data.relics,
		"dungeon_seed": run_data.dungeon_seed,
		"status_effects": run_data.status_effects,
		"last_phase": int(GameState.current_phase),         ## Phase 6 D-R-02
		"last_scene_path": _scene_path_for_phase(int(GameState.current_phase))  ## Phase 6 D-R-02
	})

func load_run() -> Dictionary:
	if not FileAccess.file_exists(RUN_SAVE_PATH):
		return {}
	var file := FileAccess.open(RUN_SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("SaveManager: could not open run save for reading")
		return {}
	return file.get_var()

func has_active_run() -> bool:
	return FileAccess.file_exists(RUN_SAVE_PATH)

func delete_run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(RUN_SAVE_PATH))

func save_meta(meta_data: MetaData) -> void:
	var file := FileAccess.open(META_SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: could not open meta save for writing: " + str(FileAccess.get_open_error()))
		return
	file.store_var({
		"unlocked_cards": meta_data.unlocked_cards,
		"unlocked_relics": meta_data.unlocked_relics,
		"permanent_buffs": meta_data.permanent_buffs,
		"run_count": meta_data.run_count,
		"data_fragments": meta_data.data_fragments    ## Phase 6 D-C-03
	})

func load_meta() -> Dictionary:
	if not FileAccess.file_exists(META_SAVE_PATH):
		return {}
	var file := FileAccess.open(META_SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("SaveManager: could not open meta save for reading")
		return {}
	return file.get_var()

## Phase 6 D-R-04: returns same dict as load_run() but downstream callers
## (main_scene._on_continue_pressed) read .get("last_phase", DUNGEON) and
## .get("last_scene_path", dungeon.tscn) for safe routing on legacy saves.
## Kept as a thin alias of load_run() so the routing contract is grep-able
## without complicating load_run itself.
func load_run_with_routing() -> Dictionary:
	return load_run()
