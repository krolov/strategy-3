class_name BSPGenerator
extends RefCounted

## Pure dungeon layout logic — no scene tree, no autoload access.
## Instantiate: BSPGenerator.new(); call generate(seed_value, map_size) -> Dictionary.
## Per D-01/D-07: ROOM_COUNT_RANGE = Vector2i(15, 20), MIN_ROOM_SIZE = 4.

const MIN_PARTITION_SIZE := 8   # minimum half of a split — tune so 60x60 map yields 15-20 rooms
const MIN_ROOM_SIZE := 4        # ROADMAP Success Criterion 1
const ROOM_PADDING := 2
const SPLIT_DEPTH := 4          # 2^4 = 16 potential leaf nodes

# ---------------------------------------------------------------------------
# Inner class: BSP tree node
# ---------------------------------------------------------------------------

class Branch:
	var position: Vector2i
	var size: Vector2i
	var left: Branch
	var right: Branch
	var room: Rect2i      # assigned only in leaf nodes
	var room_id: int = -1

	func _init(pos: Vector2i, sz: Vector2i) -> void:
		position = pos
		size = sz

	func is_leaf() -> bool:
		return left == null and right == null

	func get_center() -> Vector2i:
		if room != Rect2i():
			return room.position + room.size / 2
		return position + size / 2

	## Returns center of the nearest actual room in this subtree.
	## Falls back to partition center only when no room exists anywhere below.
	func get_room_center() -> Vector2i:
		if room != Rect2i():
			return room.position + room.size / 2
		if left != null and left._has_any_room():
			return left.get_room_center()
		if right != null and right._has_any_room():
			return right.get_room_center()
		return position + size / 2

	func _has_any_room() -> bool:
		if room != Rect2i():
			return true
		if left != null and left._has_any_room():
			return true
		if right != null and right._has_any_room():
			return true
		return false

	func get_leaves() -> Array:
		if is_leaf():
			return [self]
		var out: Array = []
		if left:
			out.append_array(left.get_leaves())
		if right:
			out.append_array(right.get_leaves())
		return out

# ---------------------------------------------------------------------------
# Public state
# ---------------------------------------------------------------------------

var rng: RandomNumberGenerator

# ---------------------------------------------------------------------------
# Public API
# ---------------------------------------------------------------------------

func generate(seed_value: int, map_size: Vector2i) -> Dictionary:
	rng = RandomNumberGenerator.new()
	rng.seed = max(1, seed_value)   # SECURITY: never seed with 0 (T-03-02-01)

	var root := Branch.new(Vector2i.ZERO, map_size)
	_split_branch(root, SPLIT_DEPTH)

	var rooms: Array = []
	var floor_tiles: Array = []
	var corridor_tiles: Array = []

	_generate_rooms(root, rooms, floor_tiles)
	_connect_rooms(root, corridor_tiles)
	_assign_room_types(rooms)

	return {
		"rooms": rooms,
		"floor_tiles": floor_tiles,
		"corridor_tiles": corridor_tiles,
		"map_size": map_size
	}

# ---------------------------------------------------------------------------
# Splitting
# ---------------------------------------------------------------------------

func _split_branch(branch: Branch, depth: int) -> void:
	if depth <= 0:
		return
	if branch.size.x < MIN_PARTITION_SIZE * 2 and branch.size.y < MIN_PARTITION_SIZE * 2:
		return
	var split_h := branch.size.y >= branch.size.x
	var pct := rng.randf_range(0.35, 0.65)
	if split_h:
		var sy := int(branch.size.y * pct)
		if sy < MIN_PARTITION_SIZE or branch.size.y - sy < MIN_PARTITION_SIZE:
			return
		branch.left  = Branch.new(branch.position, Vector2i(branch.size.x, sy))
		branch.right = Branch.new(Vector2i(branch.position.x, branch.position.y + sy),
								  Vector2i(branch.size.x, branch.size.y - sy))
	else:
		var sx := int(branch.size.x * pct)
		if sx < MIN_PARTITION_SIZE or branch.size.x - sx < MIN_PARTITION_SIZE:
			return
		branch.left  = Branch.new(branch.position, Vector2i(sx, branch.size.y))
		branch.right = Branch.new(Vector2i(branch.position.x + sx, branch.position.y),
								  Vector2i(branch.size.x - sx, branch.size.y))
	_split_branch(branch.left, depth - 1)
	_split_branch(branch.right, depth - 1)

# ---------------------------------------------------------------------------
# Room placement
# ---------------------------------------------------------------------------

func _generate_rooms(branch: Branch, rooms: Array, floor_tiles: Array) -> void:
	## WR-06: id_counter resets to 0 on every call — room IDs are per-generation sequential
	## integers (0, 1, 2 … N-1). They are NOT stable cross-session identifiers.
	## IDs are stable within a session only because get_leaves() traversal is deterministic
	## for a given seed. Do not store these IDs in save files expecting them to match after
	## regeneration unless the seed and traversal order are both preserved.
	var id_counter := 0
	for leaf in branch.get_leaves():
		var max_w: int = leaf.size.x - ROOM_PADDING * 2
		var max_h: int = leaf.size.y - ROOM_PADDING * 2
		if max_w < MIN_ROOM_SIZE or max_h < MIN_ROOM_SIZE:
			continue
		var w: int = rng.randi_range(MIN_ROOM_SIZE, max_w)
		var h: int = rng.randi_range(MIN_ROOM_SIZE, max_h)
		var pad_x: int = maxi(ROOM_PADDING, leaf.size.x - w - ROOM_PADDING)
		var pad_y: int = maxi(ROOM_PADDING, leaf.size.y - h - ROOM_PADDING)
		var x: int = leaf.position.x + rng.randi_range(ROOM_PADDING, pad_x)
		var y: int = leaf.position.y + rng.randi_range(ROOM_PADDING, pad_y)
		leaf.room = Rect2i(x, y, w, h)
		leaf.room_id = id_counter
		# Collect floor tiles for this room
		for rx in range(x, x + w):
			for ry in range(y, y + h):
				floor_tiles.append(Vector2i(rx, ry))
		# Build room metadata dict
		rooms.append({
			"id": id_counter,
			"rect": leaf.room,
			"type": "combat",   # default; overwritten by _assign_room_types()
			"enemy_id": "",
			"cleared": false
		})
		id_counter += 1

# ---------------------------------------------------------------------------
# Corridor carving (L-shaped, connects every sibling pair)
# ---------------------------------------------------------------------------

func _carve_corridor(from: Vector2i, to: Vector2i, out: Array) -> void:
	out.append(from)   ## CR-03: include the origin tile so fog is erased at corridor start
	var cur := from
	while cur.x != to.x:
		cur.x += sign(to.x - cur.x)
		out.append(cur)
	while cur.y != to.y:
		cur.y += sign(to.y - cur.y)
		out.append(cur)

func _connect_rooms(branch: Branch, corridors: Array) -> void:
	if branch.is_leaf():
		return
	_connect_rooms(branch.left, corridors)
	_connect_rooms(branch.right, corridors)
	if branch.left != null and branch.right != null:
		_carve_corridor(branch.left.get_room_center(), branch.right.get_room_center(), corridors)

# ---------------------------------------------------------------------------
# Room type assignment
# ---------------------------------------------------------------------------

func _assign_room_types(rooms: Array) -> void:
	# rooms[0] is always "start" (player spawn) — type "combat" by default
	# Distribution per CONTEXT.md: ~60% combat, 1-2 shop, 1-2 rest, 1 staircase.
	# Boss is assigned by DungeonScene based on floor number (floor 3 only).
	if rooms.is_empty():
		return
	var n := rooms.size()
	# rooms[0] is always the spawn room — safe, no combat
	rooms[0]["type"] = "rest"
	# Reserve last index as staircase
	if n >= 2:
		rooms[n - 1]["type"] = "staircase"
	# Assign shop and rest rooms based on total count
	var shop_count := 1 if n >= 6 else 0
	var rest_count := 1 if n >= 8 else 0
	# Build shuffled candidate list (exclude index 0 = start and n-1 = staircase)
	var candidates: Array = []
	for i in range(1, n - 1):
		candidates.append(i)
	# Fisher-Yates shuffle with seeded rng for deterministic distribution
	for i in range(candidates.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = candidates[i]
		candidates[i] = candidates[j]
		candidates[j] = tmp
	var idx := 0
	for _s in range(shop_count):
		if idx < candidates.size():
			rooms[candidates[idx]]["type"] = "shop"
			idx += 1
	for _r in range(rest_count):
		if idx < candidates.size():
			rooms[candidates[idx]]["type"] = "rest"
			idx += 1
	# Remaining unassigned candidates retain "combat" type
