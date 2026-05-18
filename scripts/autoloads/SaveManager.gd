extends Node

## File I/O service. The ONLY class that reads/writes user:// paths (D-04).
## Serialises to plain Dictionary — never store Resource objects in save files (CLAUDE.md).

const RUN_SAVE_PATH = "user://run.sav"
const META_SAVE_PATH = "user://meta.sav"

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
		"status_effects": run_data.status_effects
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
		"run_count": meta_data.run_count
	})

func load_meta() -> Dictionary:
	if not FileAccess.file_exists(META_SAVE_PATH):
		return {}
	var file := FileAccess.open(META_SAVE_PATH, FileAccess.READ)
	if file == null:
		push_error("SaveManager: could not open meta save for reading")
		return {}
	return file.get_var()
