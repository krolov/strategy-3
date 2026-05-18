extends GutTest
## Integration tests for DungeonScene — verifies room routing, fog logic, combat handoff,
## floor transitions, and boss flow. Runs headlessly; bypasses RayCast2D by calling
## _on_player_moved() directly with known tile coordinates from BSP output.
## Uses preload() instead of class_name references to work in headless GUT mode.

const _DungeonScenePacked = preload("res://scenes/dungeon/dungeon_scene.tscn")
const ENEMY_IDS: Array = ["goblin", "orc_warrior", "witch", "shield_guard", "cursed_archer"]
const TEST_SEED := 42

var _scene: Node2D = null

# ---------------------------------------------------------------------------
# Setup / teardown
# ---------------------------------------------------------------------------

func before_each() -> void:
	RunData.floor = 1
	RunData.hp = 80
	RunData.max_hp = 80
	RunData.dungeon_seed = TEST_SEED
	GameState.pending_enemy = null
	GameState.current_phase = GameState.Phase.DUNGEON
	_scene = _DungeonScenePacked.instantiate()
	add_child_autoqfree(_scene)
	await get_tree().process_frame

func after_each() -> void:
	_scene = null

# ---------------------------------------------------------------------------
# 1. Scene loads and generates a valid dungeon
# ---------------------------------------------------------------------------

func test_dungeon_scene_loads_without_error() -> void:
	assert_not_null(_scene, "DungeonScene must instantiate from .tscn")

func test_rooms_generated_in_valid_range() -> void:
	var rooms: Array = _scene._rooms
	## BSP room count range is tested per-seed in test_bsp_generator.gd.
	## Here we verify DungeonScene successfully receives rooms from BSPGenerator.
	assert_gt(rooms.size(), 5,
		"DungeonScene must receive rooms from BSPGenerator, got %d" % rooms.size())

func test_all_rooms_have_required_keys() -> void:
	for room in _scene._rooms:
		assert_true(room.has("id"),       "room must have 'id'")
		assert_true(room.has("rect"),     "room must have 'rect'")
		assert_true(room.has("type"),     "room must have 'type'")
		assert_true(room.has("enemy_id"), "room must have 'enemy_id'")
		assert_true(room.has("cleared"),  "room must have 'cleared'")

func test_no_room_is_smaller_than_4x4() -> void:
	for room in _scene._rooms:
		assert_gte(room["rect"].size.x, 4, "room width >= 4")
		assert_gte(room["rect"].size.y, 4, "room height >= 4")

func test_room_cell_map_covers_room_centers() -> void:
	for room in _scene._rooms:
		var center := room["rect"].get_center() as Vector2i
		assert_true(_scene._room_cell_map.has(center),
			"_room_cell_map must contain center of room %d" % room["id"])

# ---------------------------------------------------------------------------
# 2. Combat room entry — sets GameState.pending_enemy, locks movement
# ---------------------------------------------------------------------------

func test_combat_room_entry_sets_pending_enemy() -> void:
	var room: Dictionary = _first_room_of_type("combat")
	if room.is_empty(): pending("no combat room in seed-42 layout"); return
	## _last_entered_room_id is set in _load_floor() via _update_fog() (not _on_player_moved).
	## rooms[0] is always "rest" (BSPGenerator._assign_room_types sets this).
	## Reset _last_entered_room_id so the combat room can be re-entered in this test.
	_scene._last_entered_room_id = -1
	GameState.pending_enemy = null
	_scene._on_player_moved(room["rect"].get_center() as Vector2i)
	assert_not_null(GameState.pending_enemy, "combat room must set GameState.pending_enemy")

func test_combat_room_enemy_is_valid_enemy_data() -> void:
	var room: Dictionary = _first_room_of_type("combat")
	if room.is_empty(): pending("no combat room"); return
	_scene._last_entered_room_id = -1
	GameState.pending_enemy = null
	_scene._on_player_moved(room["rect"].get_center() as Vector2i)
	if GameState.pending_enemy == null: pending("pending_enemy not set"); return
	assert_true(GameState.pending_enemy is EnemyData, "pending_enemy must be EnemyData")
	assert_gt(GameState.pending_enemy.enemy_name.length(), 0, "enemy_name must be non-empty")
	assert_false(GameState.pending_enemy.enemy_name == "Stub Enemy",
		"enemy must NOT be the stub (must come from .tres file)")

func test_combat_room_disables_movement() -> void:
	var room: Dictionary = _first_room_of_type("combat")
	if room.is_empty(): pending("no combat room"); return
	_scene._last_entered_room_id = -1
	_scene._on_player_moved(room["rect"].get_center() as Vector2i)
	assert_false(_scene._can_move, "_can_move must be false during combat transition")

func test_cleared_combat_room_does_not_trigger_combat() -> void:
	var room: Dictionary = _first_room_of_type("combat")
	if room.is_empty(): pending("no combat room"); return
	var rid: int = room["id"]
	_scene._rooms_by_id[rid]["cleared"] = true
	for i in range(_scene._rooms.size()):
		if _scene._rooms[i]["id"] == rid:
			_scene._rooms[i]["cleared"] = true
	GameState.pending_enemy = null
	_scene._can_move = true
	_scene._last_entered_room_id = -1
	_scene._on_player_moved(room["rect"].get_center() as Vector2i)
	assert_null(GameState.pending_enemy, "cleared room must NOT set pending_enemy")

# ---------------------------------------------------------------------------
# 3. Room deduplication (Pitfall 3 guard)
# ---------------------------------------------------------------------------

func test_same_room_does_not_retrigger() -> void:
	var room: Dictionary = _first_room_of_type("combat")
	if room.is_empty(): pending("no combat room"); return
	var center := room["rect"].get_center() as Vector2i
	_scene._on_player_moved(center)
	GameState.pending_enemy = null
	_scene._on_player_moved(center)   ## second call — same cell, same room id
	assert_null(GameState.pending_enemy, "re-entering same room must NOT re-trigger")

func test_corridor_resets_last_room_id() -> void:
	_scene._on_player_moved(Vector2i(1, 1))   ## corner — not in any room
	assert_eq(_scene._last_entered_room_id, -1,
		"non-room tile must reset _last_entered_room_id to -1")

# ---------------------------------------------------------------------------
# 4. combat_ended — mark cleared, re-enable movement
# ---------------------------------------------------------------------------

func test_combat_ended_victory_marks_room_cleared() -> void:
	var room: Dictionary = _first_room_of_type("combat")
	if room.is_empty(): pending("no combat room"); return
	_scene._on_player_moved(room["rect"].get_center() as Vector2i)
	_scene._on_combat_ended(true)
	var room_id: int = _scene._last_entered_room_id
	var cleared_room: Dictionary = _scene._rooms_by_id.get(room_id, {})
	assert_true(cleared_room.get("cleared", false),
		"room must be cleared after victory")

func test_combat_ended_victory_reenables_movement() -> void:
	_scene._can_move = false
	_scene._on_combat_ended(true)
	assert_true(_scene._can_move, "_can_move must be true after victory")

func test_combat_ended_defeat_sets_death_phase() -> void:
	_scene._on_combat_ended(false)
	assert_eq(GameState.current_phase, GameState.Phase.DEATH,
		"defeat must set GameState.current_phase to DEATH")

# ---------------------------------------------------------------------------
# 5. Staircase — increments RunData.floor, reloads dungeon
# ---------------------------------------------------------------------------

func test_staircase_increments_floor() -> void:
	var room: Dictionary = _first_room_of_type("staircase")
	if room.is_empty(): pending("no staircase in seed-42 layout"); return
	var floor_before := RunData.floor
	_scene._on_player_moved(room["rect"].get_center() as Vector2i)
	await get_tree().process_frame
	assert_eq(RunData.floor, floor_before + 1, "staircase must increment RunData.floor")

func test_staircase_generates_new_rooms() -> void:
	var room: Dictionary = _first_room_of_type("staircase")
	if room.is_empty(): pending("no staircase"); return
	_scene._on_player_moved(room["rect"].get_center() as Vector2i)
	await get_tree().process_frame
	assert_gt(_scene._rooms.size(), 0, "floor 2 must have rooms")

# ---------------------------------------------------------------------------
# 6. Floor 3 — staircase replaced by boss room
# ---------------------------------------------------------------------------

func test_floor_3_has_boss_not_staircase() -> void:
	RunData.floor = 3
	_scene._load_floor(3)
	await get_tree().process_frame
	var has_boss := false
	var has_staircase := false
	for r in _scene._rooms:
		if r["type"] == "boss": has_boss = true
		if r["type"] == "staircase": has_staircase = true
	assert_true(has_boss,      "floor 3 must have a boss room")
	assert_false(has_staircase,"floor 3 must NOT have a staircase room")

func test_floor_3_boss_room_loads_dungeon_overlord() -> void:
	RunData.floor = 3
	_scene._load_floor(3)
	await get_tree().process_frame
	GameState.pending_enemy = null
	var room: Dictionary = _first_room_of_type("boss")
	if room.is_empty(): pending("no boss room on floor 3"); return
	_scene._on_player_moved(room["rect"].get_center() as Vector2i)
	assert_not_null(GameState.pending_enemy, "boss room must set pending_enemy")
	if GameState.pending_enemy == null: return
	assert_eq(GameState.pending_enemy.enemy_name, "Dungeon Overlord",
		"boss must be 'Dungeon Overlord'")
	assert_eq(GameState.pending_enemy.phases.size(), 2,
		"Dungeon Overlord must have 2 phases")
	assert_eq(GameState.pending_enemy.phases[0].get("hp_threshold", -1.0), 0.5,
		"phase 0 hp_threshold must be 0.5")
	assert_eq(GameState.pending_enemy.phases[1].get("hp_threshold", -1.0), 0.0,
		"phase 1 hp_threshold must be 0.0 (final phase)")

# ---------------------------------------------------------------------------
# 7. Fog of war — reveal / silhouette tracking
# ---------------------------------------------------------------------------

func test_room_revealed_when_player_inside() -> void:
	if _scene._rooms.is_empty(): pending("no rooms"); return
	var room: Dictionary = _scene._rooms[0]
	var center: Vector2i = room["rect"].get_center() as Vector2i
	_scene._update_fog(center)
	assert_true(_scene._revealed_rooms.get(room["id"], false),
		"room must be revealed when player is at its center")

func test_distant_room_shows_silhouette_not_reveal() -> void:
	var far_room: Dictionary = {}
	for room in _scene._rooms:
		var c := room["rect"].get_center() as Vector2i
		if c.x + c.y > 40:
			far_room = room
			break
	if far_room.is_empty(): pending("no far room in layout"); return
	_scene._update_fog(Vector2i(2, 2))   ## player near origin, far from far_room
	var silhouette: bool = _scene._silhouette_shown.get(far_room["id"], false)
	var revealed: bool  = _scene._revealed_rooms.get(far_room["id"], false)
	assert_true(silhouette,  "distant room must show silhouette")
	assert_false(revealed,   "distant room must NOT be revealed")

func test_visited_tiles_record_player_path() -> void:
	_scene._update_fog(Vector2i(5, 5))
	_scene._update_fog(Vector2i(6, 5))
	assert_true(_scene._visited_tiles.get(Vector2i(5, 5), false), "tile (5,5) must be visited")
	assert_true(_scene._visited_tiles.get(Vector2i(6, 5), false), "tile (6,5) must be visited")

# ---------------------------------------------------------------------------
# 8. Enemy IDs — all combat rooms get a valid ID from ENEMY_IDS
# ---------------------------------------------------------------------------

func test_all_combat_rooms_have_valid_enemy_id() -> void:
	for room in _scene._rooms:
		if room.get("type", "") != "combat": continue
		var eid: String = room.get("enemy_id", "")
		assert_gt(eid.length(), 0,
			"combat room %d must have non-empty enemy_id" % room["id"])
		assert_true(eid in ENEMY_IDS,
			"enemy_id '%s' must be in ENEMY_IDS list" % eid)

# ---------------------------------------------------------------------------
# 9. HUD — floor label reflects RunData.floor
# ---------------------------------------------------------------------------

func test_hud_shows_floor_1_on_load() -> void:
	var label: Label = _scene.get_node_or_null("HUD/FloorIndicatorPanel/FloorLabel")
	if label == null: pending("FloorLabel node not wired in tscn"); return
	assert_true(label.text.contains("1"),
		"HUD must display '1' for floor 1, got: '%s'" % label.text)

func test_hud_updates_when_floor_changes() -> void:
	var label: Label = _scene.get_node_or_null("HUD/FloorIndicatorPanel/FloorLabel")
	if label == null: pending("FloorLabel node not wired"); return
	RunData.floor = 2
	_scene._update_hud()
	assert_true(label.text.contains("2"),
		"HUD must display '2' after floor change, got: '%s'" % label.text)

# ---------------------------------------------------------------------------
# Helper
# ---------------------------------------------------------------------------

func _first_room_of_type(room_type: String) -> Dictionary:
	for room in _scene._rooms:
		if room.get("type", "") == room_type:
			return room
	return {}

# ---------------------------------------------------------------------------
# Phase 03.1 — D-G-01/D-G-02/D-G-03/D-G-04 regression tests
# ---------------------------------------------------------------------------

func test_room_icons_use_node2d_not_control() -> void:
	if _scene.room_icon_layer.get_child_count() == 0:
		pending("no room icons spawned"); return
	var first_icon: Node = _scene.room_icon_layer.get_child(0)
	assert_true(first_icon is Node2D,
		"RoomIcon container must be Node2D — Control resets position on add_child (D-G-01)")
	assert_false(first_icon is Control,
		"RoomIcon container must NOT be a Control node (D-G-01)")

func test_room_icon_has_no_color_rect_child() -> void:
	if _scene.room_icon_layer.get_child_count() == 0:
		pending("no room icons spawned"); return
	var first_icon: Node = _scene.room_icon_layer.get_child(0)
	var icon_rect = first_icon.get_node_or_null("IconRect")
	assert_null(icon_rect,
		"RoomIcon must NOT have an IconRect (ColorRect) child after D-G-02 fix")

func test_room_icon_label_has_font_color_override() -> void:
	if _scene.room_icon_layer.get_child_count() == 0:
		pending("no room icons spawned"); return
	var first_icon: Node = _scene.room_icon_layer.get_child(0)
	var icon_label: Label = first_icon.get_node_or_null("IconLabel")
	if icon_label == null: pending("IconLabel not found in first icon"); return
	var color: Color = icon_label.get_theme_color("font_color", "Label")
	assert_ne(color, Color.WHITE,
		"IconLabel must have a font_color override applied via add_theme_color_override (D-G-02)")

func test_all_rooms_have_silhouette_shown_at_floor_load() -> void:
	assert_eq(_scene._silhouette_shown.size(), _scene._rooms.size(),
		"_silhouette_shown must cover all rooms after _load_floor() (D-G-03 loop)")

func test_starting_room_revealed_on_floor_load() -> void:
	if _scene._rooms.is_empty(): pending("no rooms generated"); return
	assert_eq(_scene._rooms[0].get("type", ""), "rest",
		"spawn room (rooms[0]) must be type 'rest' per BSPGenerator contract")
	var start_id: int = _scene._rooms[0]["id"]
	assert_true(_scene._revealed_rooms.get(start_id, false),
		"starting room must be revealed by _update_fog() on floor load (D-G-04)")
	assert_true(_scene._can_move,
		"_can_move must remain true after _load_floor() — spawn room must not trigger combat")
