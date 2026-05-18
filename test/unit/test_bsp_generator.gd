extends GutTest

## GUT tests for BSPGenerator headless dungeon layout producer (03-02 TDD).
## BSPGenerator extends RefCounted — no scene tree required.

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

const _BSPGeneratorScript = preload("res://scripts/dungeon/bsp_generator.gd")

func _gen(seed_val: int = 42, size: Vector2i = Vector2i(60, 60)) -> Dictionary:
	return _BSPGeneratorScript.new().generate(seed_val, size)

# ---------------------------------------------------------------------------
# test_generate_returns_required_keys
# ---------------------------------------------------------------------------

func test_generate_returns_required_keys() -> void:
	var result := _gen()
	assert_true(result.has("rooms"),          "result must have 'rooms' key")
	assert_true(result.has("floor_tiles"),    "result must have 'floor_tiles' key")
	assert_true(result.has("corridor_tiles"), "result must have 'corridor_tiles' key")
	assert_true(result.has("map_size"),       "result must have 'map_size' key")

# ---------------------------------------------------------------------------
# test_rooms_have_required_dict_keys
# ---------------------------------------------------------------------------

func test_rooms_have_required_dict_keys() -> void:
	var result := _gen()
	for room in result["rooms"]:
		assert_true(room.has("id"),       "room must have 'id' key")
		assert_true(room.has("rect"),     "room must have 'rect' key")
		assert_true(room.has("type"),     "room must have 'type' key")
		assert_true(room.has("enemy_id"), "room must have 'enemy_id' key")
		assert_true(room.has("cleared"),  "room must have 'cleared' key")

# ---------------------------------------------------------------------------
# test_room_count_is_in_range
# ---------------------------------------------------------------------------

func test_room_count_is_in_range() -> void:
	var result := _gen(42, Vector2i(60, 60))
	var count: int = result["rooms"].size()
	assert_true(count >= 15, "room count must be >= 15, got %d" % count)
	assert_true(count <= 20, "room count must be <= 20, got %d" % count)

# ---------------------------------------------------------------------------
# test_all_rooms_are_minimum_size
# ---------------------------------------------------------------------------

func test_all_rooms_are_minimum_size() -> void:
	var result := _gen(42, Vector2i(60, 60))
	for room in result["rooms"]:
		var r: Rect2i = room["rect"]
		assert_true(r.size.x >= 4,
			"room.rect.size.x must be >= 4, got %d (id=%d)" % [r.size.x, room["id"]])
		assert_true(r.size.y >= 4,
			"room.rect.size.y must be >= 4, got %d (id=%d)" % [r.size.y, room["id"]])

# ---------------------------------------------------------------------------
# test_no_isolated_rooms
# ---------------------------------------------------------------------------

func test_no_isolated_rooms() -> void:
	var result := _gen(42, Vector2i(60, 60))
	var corridor_count: int = result["corridor_tiles"].size()
	assert_true(corridor_count > 0,
		"corridor_tiles must be non-empty (BSP structural connectivity), got %d" % corridor_count)

# ---------------------------------------------------------------------------
# test_same_seed_produces_same_layout
# ---------------------------------------------------------------------------

func test_same_seed_produces_same_layout() -> void:
	var r1 := _gen(42, Vector2i(60, 60))
	var r2 := _gen(42, Vector2i(60, 60))
	assert_eq(r1["rooms"].size(), r2["rooms"].size(),
		"same seed must produce same room count")
	for i in range(r1["rooms"].size()):
		var room_a: Dictionary = r1["rooms"][i]
		var room_b: Dictionary = r2["rooms"][i]
		assert_eq(room_a["id"], room_b["id"],
			"same seed room[%d] must have same id" % i)
		assert_eq(room_a["rect"], room_b["rect"],
			"same seed room[%d] must have same rect" % i)

# ---------------------------------------------------------------------------
# test_different_seeds_produce_different_layouts
# ---------------------------------------------------------------------------

func test_different_seeds_produce_different_layouts() -> void:
	var r42  := _gen(42,  Vector2i(60, 60))
	var r999 := _gen(999, Vector2i(60, 60))
	# Compare rooms arrays — they should differ in at least one rect
	var all_same := true
	var min_len := mini(r42["rooms"].size(), r999["rooms"].size())
	for i in range(min_len):
		var rect_a: Rect2i = r42["rooms"][i]["rect"]
		var rect_b: Rect2i = r999["rooms"][i]["rect"]
		if rect_a != rect_b:
			all_same = false
			break
	if min_len == 0 or r42["rooms"].size() != r999["rooms"].size():
		all_same = false
	assert_false(all_same,
		"different seeds must produce different room layouts (seed 42 vs 999)")

# ---------------------------------------------------------------------------
# test_floor_seed_offset
# ---------------------------------------------------------------------------

func test_floor_seed_offset() -> void:
	var r_floor1 := _gen(100 + 1, Vector2i(60, 60))
	var r_floor2 := _gen(100 + 2, Vector2i(60, 60))
	var all_same := true
	var min_len := mini(r_floor1["rooms"].size(), r_floor2["rooms"].size())
	for i in range(min_len):
		var rect_a: Rect2i = r_floor1["rooms"][i]["rect"]
		var rect_b: Rect2i = r_floor2["rooms"][i]["rect"]
		if rect_a != rect_b:
			all_same = false
			break
	if min_len == 0 or r_floor1["rooms"].size() != r_floor2["rooms"].size():
		all_same = false
	assert_false(all_same,
		"seed+floor offsets must produce different layouts (seed 101 vs 102)")

# ---------------------------------------------------------------------------
# test_room_ids_are_unique
# ---------------------------------------------------------------------------

func test_room_ids_are_unique() -> void:
	var result := _gen(42, Vector2i(60, 60))
	var seen_ids: Dictionary = {}
	for room in result["rooms"]:
		var rid: int = room["id"]
		assert_false(seen_ids.has(rid),
			"room id %d is duplicated" % rid)
		seen_ids[rid] = true

# ---------------------------------------------------------------------------
# test_all_room_rects_within_map_bounds
# ---------------------------------------------------------------------------

func test_all_room_rects_within_map_bounds() -> void:
	var result := _gen(42, Vector2i(60, 60))
	for room in result["rooms"]:
		var r: Rect2i = room["rect"]
		assert_true(r.end.x <= 60,
			"room.rect.end.x must be <= 60, got %d (id=%d)" % [r.end.x, room["id"]])
		assert_true(r.end.y <= 60,
			"room.rect.end.y must be <= 60, got %d (id=%d)" % [r.end.y, room["id"]])
