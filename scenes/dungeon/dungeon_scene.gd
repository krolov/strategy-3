class_name DungeonScene
extends Node2D

const RelicData = preload("res://scripts/resources/relic_data.gd")

## DungeonScene — exploration controller.
## Consumes BSPGenerator output; renders via TileMapLayer; manages fog, player movement,
## room entry detection, and DungeonScene ↔ CombatScene transitions.
## Per D-01..D-07, DUNG-01..DUNG-06, UI-03.

# ---------------------------------------------------------------------------
# Constants (D-04, D-07, UI-SPEC)
# ---------------------------------------------------------------------------

const TILE_SIZE: int = 16
const REVEAL_RADIUS: int = 5           ## D-04: Manhattan distance for room icon reveal
const ROOM_COUNT_RANGE := Vector2i(15, 20)   ## D-07 (informational — BSPGenerator owns this)
const MAP_SIZE := Vector2i(60, 60)

const TILE_SOURCE := 0
const WALL_ATLAS  := Vector2i(0, 0)   ## source 0, atlas (0,0) = wall (has collision)
const FLOOR_ATLAS := Vector2i(1, 0)   ## source 0, atlas (1,0) = floor (no collision)
const FOG_ATLAS   := Vector2i(2, 0)   ## source 0, atlas (2,0) = fog overlay (no collision)

# ---------------------------------------------------------------------------
# Room icon visual constants (UI-SPEC §Room Type Icons)
# ---------------------------------------------------------------------------

const ROOM_ICON_COLORS: Dictionary = {
	"combat": Color(0.898, 0.224, 0.208, 1),       ## #E53935
	"combat_cleared": Color(0.298, 0.686, 0.314, 1), ## #4CAF50
	"shop": Color(1.0, 0.843, 0.0, 1),              ## #FFD700
	"rest": Color(0.298, 0.686, 0.314, 1),          ## #4CAF50
	"boss": Color(1.0, 0.702, 0.0, 1),              ## #FFB300
	"staircase": Color(0.918, 0.918, 0.918, 1),     ## #EAEAEA
	"unknown": Color(0.533, 0.533, 0.533, 1)        ## #888888
}
const ROOM_ICON_LABELS: Dictionary = {
	"combat": "!", "shop": "$", "rest": "+", "boss": "B", "staircase": ">", "unknown": "?"
}

## Enemy IDs assigned to combat rooms by seeded RNG.
const ENEMY_IDS: Array = ["goblin", "orc_warrior", "witch", "shield_guard", "cursed_archer"]

# ---------------------------------------------------------------------------
# @onready node references (wired in dungeon_scene.tscn)
# ---------------------------------------------------------------------------

@onready var floor_layer: TileMapLayer = $FloorLayer
@onready var fog_layer: TileMapLayer = $FogLayer
@onready var player_token: Node2D = $PlayerToken
@onready var camera: Camera2D = $PlayerToken/Camera2D
@onready var ray: RayCast2D = $PlayerToken/Ray
@onready var room_icon_layer: Node2D = $RoomIconLayer
@onready var floor_label: Label = $HUD/FloorIndicatorPanel/FloorLabel
@onready var player_hp_bar: ProgressBar = $HUD/PlayerHPBar
@onready var player_hp_label: Label = $HUD/PlayerHPBar/HPLabel
## Phase 4: economy HUD, relic row, deck viewer (RELI-03, UI-04, ECON-01).
@onready var deck_viewer_layer: CanvasLayer = $DeckViewerLayer
@onready var card_list_vbox: VBoxContainer = $DeckViewerLayer/DeckPanel/PanelVBox/CardList/CardListVBox
@onready var deck_viewer_title: Label = $DeckViewerLayer/DeckPanel/PanelVBox/TitleRow/TitleLabel
@onready var deck_close_btn: Button = $DeckViewerLayer/DeckPanel/PanelVBox/TitleRow/CloseButton
@onready var deck_viewer_empty_label: Label = $DeckViewerLayer/DeckPanel/PanelVBox/EmptyLabel
@onready var relic_row: HBoxContainer = $HUD/RelicRow
@onready var credits_label_node: Label = $HUD/CreditsLabel
@onready var deck_button: Button = $HUD/DeckButton

# ---------------------------------------------------------------------------
# Runtime state
# ---------------------------------------------------------------------------

## All rooms from current floor — Array of Dictionaries (BSPGenerator output format).
var _rooms: Array = []

## Map from Vector2i tile coords → room id (built during _render_dungeon).
## Covers every tile inside each room rect.
var _room_cell_map: Dictionary = {}

## Map from room_id → room Dictionary (for fast lookup).
var _rooms_by_id: Dictionary = {}

## Rooms whose silhouette is already shown (to avoid repeated redraw).
var _silhouette_shown: Dictionary = {}   ## room_id → bool

## Rooms that have been fully revealed.
var _revealed_rooms: Dictionary = {}    ## room_id → bool

## Deduplication: last room id the player entered (Pitfall 3 mitigation).
var _last_entered_room_id: int = -1

## Track visited corridor/floor tiles (D-02: corridors stay visible).
var _visited_tiles: Dictionary = {}     ## Vector2i → bool

## Controls whether player input is accepted.
var _can_move: bool = true

# ---------------------------------------------------------------------------
# Lifecycle
# ---------------------------------------------------------------------------

func _ready() -> void:
	## Connect combat_ended signal to resume dungeon after combat.
	Events.combat_ended.connect(_on_combat_ended)
	## Phase 4: deck viewer and relic HUD connections.
	if deck_button != null:
		deck_button.pressed.connect(_on_deck_button_pressed)
	if deck_close_btn != null:
		deck_close_btn.pressed.connect(func(): deck_viewer_layer.visible = false)
	## Phase 6 D-B-03: grant a random starting relic on floor 1 entry when the buff is owned.
	## Guards: only fires once per run (RunData.relics.is_empty()) and only at floor 1 entry.
	## Revisits to floor 1 mid-run cannot occur (no staircase travels down), but the
	## relics.is_empty() guard remains the authoritative consume-once gate.
	if (MetaData.permanent_buffs.get("buff_starting_relic", false)
			and RunData.floor == 1
			and RunData.relics.is_empty()):
		_grant_starting_relic()
	_load_floor(RunData.floor)

## Phase 6 D-B-03: grant one random relic from RelicRegistry.get_unlocked_pool()
## using a per-run deterministic seed (dungeon_seed + 7777 offset).
func _grant_starting_relic() -> void:
	var pool: Array = RelicRegistry.get_unlocked_pool()
	if pool.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = max(1, RunData.dungeon_seed + 7777)
	var picked: RelicData = pool[rng.randi_range(0, pool.size() - 1)]
	if picked == null:
		return
	RunData.relics.append(picked.id)

func _exit_tree() -> void:
	## WR-02: disconnect signal to prevent stale handlers if multiple DungeonScene
	## instances ever coexist (defensive cleanup).
	if Events.combat_ended.is_connected(_on_combat_ended):
		Events.combat_ended.disconnect(_on_combat_ended)

func _load_floor(floor_num: int) -> void:
	_can_move = true   ## WR-02: reset movement lock so staircase traversal never strands the player
	## Clear existing state.
	_rooms.clear()
	_room_cell_map.clear()
	_rooms_by_id.clear()
	_silhouette_shown.clear()
	_revealed_rooms.clear()
	_last_entered_room_id = -1
	_visited_tiles.clear()

	## Clear TileMapLayers.
	floor_layer.clear()
	fog_layer.clear()

	## Clear room icon layer.
	for child in room_icon_layer.get_children():
		child.queue_free()

	## Use cached dungeon result if available for this floor; otherwise generate and cache.
	## This preserves fog/cleared/revealed state across combat and shop scene transitions.
	var result: Dictionary
	if not RunData.dungeon_result.is_empty() and RunData.dungeon_result.get("floor", -1) == floor_num:
		result = RunData.dungeon_result
	else:
		var generator := BSPGenerator.new()
		var seed_value: int = RunData.dungeon_seed + floor_num
		result = generator.generate(seed_value, MAP_SIZE)
		result["floor"] = floor_num

		## On floor 3, replace staircase room with boss room (D-13).
		if floor_num == 3:
			for i in range(result.get("rooms", []).size()):
				if result["rooms"][i]["type"] == "staircase":
					result["rooms"][i]["type"] = "boss"
					break

		## Assign enemy IDs to combat rooms (uses seeded RNG — idempotent for same seed).
		_rooms = result.get("rooms", [])
		_assign_enemy_ids()

		## CR-01: Restore cleared state from RunData.cleared_rooms.
		for room in _rooms:
			if RunData.cleared_rooms.has(room["id"]):
				room["cleared"] = true

		RunData.dungeon_result = result

	_rooms = result.get("rooms", [])

	## Build lookup dictionaries.
	for room in _rooms:
		_rooms_by_id[room["id"]] = room
		for rx in range(room["rect"].position.x, room["rect"].end.x):
			for ry in range(room["rect"].position.y, room["rect"].end.y):
				_room_cell_map[Vector2i(rx, ry)] = room["id"]

	## Render tiles.
	_render_dungeon(result)

	## Spawn room icons.
	_spawn_room_icons()

	## Dream Quest style: show all room silhouettes ("?") from the start so the player
	## can see the full map structure and plan their route.
	for room in _rooms:
		_show_silhouette(room)

	## Place player: return to combat room if coming back from battle, else spawn room.
	if not _rooms.is_empty():
		var start_room: Dictionary = _rooms[0]
		if RunData.return_room_id != -1:
			var ret: Dictionary = _rooms_by_id.get(RunData.return_room_id, {})
			if not ret.is_empty():
				start_room = ret
			RunData.return_room_id = -1
		var start_center: Vector2i = start_room["rect"].get_center() as Vector2i
		player_token.position = Vector2(start_center) * TILE_SIZE
		## Restore previously revealed rooms from cached room dicts (fog survives transitions).
		for room in _rooms:
			if room.get("revealed", false):
				_reveal_room(room)
		## Reveal the current room immediately (D-G-04) — update fog only,
		## do NOT call _on_player_moved() which would trigger combat entry.
		_update_fog(start_center)
		_update_hud()
		_last_entered_room_id = _room_cell_map.get(start_center, -1)
		_show_room_icon(start_room, true)

	## Update camera limits.
	var map_px := MAP_SIZE * TILE_SIZE
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = map_px.x
	camera.limit_bottom = map_px.y

	## Update HUD.
	_update_hud()

# ---------------------------------------------------------------------------
# Tile rendering (RESEARCH.md Pattern 2)
# ---------------------------------------------------------------------------

func _render_dungeon(result: Dictionary) -> void:
	## Fill entire map with wall tiles first.
	for x in range(MAP_SIZE.x):
		for y in range(MAP_SIZE.y):
			floor_layer.set_cell(Vector2i(x, y), TILE_SOURCE, WALL_ATLAS)

	## Carve floor tiles.
	for cell in result.get("floor_tiles", []):
		floor_layer.set_cell(cell, TILE_SOURCE, FLOOR_ATLAS)
	for cell in result.get("corridor_tiles", []):
		floor_layer.set_cell(cell, TILE_SOURCE, FLOOR_ATLAS)

	## Fill fog layer completely.
	for x in range(MAP_SIZE.x):
		for y in range(MAP_SIZE.y):
			fog_layer.set_cell(Vector2i(x, y), TILE_SOURCE, FOG_ATLAS)

	## Dream Quest style: corridors are always visible so the player can navigate.
	for cell in result.get("corridor_tiles", []):
		fog_layer.erase_cell(cell)

# ---------------------------------------------------------------------------
# Fog of war (RESEARCH.md Pattern 3, D-03)
# ---------------------------------------------------------------------------

func _update_fog(player_cell: Vector2i) -> void:
	_visited_tiles[player_cell] = true
	fog_layer.erase_cell(player_cell)

	for room in _rooms:
		var rect: Rect2i = room["rect"]
		if rect.has_point(player_cell):
			_reveal_room(room)
		else:
			var room_center: Vector2i = rect.get_center() as Vector2i
			var dist: int = absi(player_cell.x - room_center.x) + absi(player_cell.y - room_center.y)
			if dist <= REVEAL_RADIUS:
				_reveal_room(room)
			elif not _silhouette_shown.get(room["id"], false):
				_show_silhouette(room)

func _reveal_room(room: Dictionary) -> void:
	if _revealed_rooms.get(room["id"], false):
		return
	_revealed_rooms[room["id"]] = true
	room["revealed"] = true  ## persist in cached room dict so fog survives scene transitions
	for x in range(room["rect"].position.x, room["rect"].end.x):
		for y in range(room["rect"].position.y, room["rect"].end.y):
			fog_layer.erase_cell(Vector2i(x, y))
	_show_room_icon(room, true)

func _show_silhouette(room: Dictionary) -> void:
	_silhouette_shown[room["id"]] = true
	## Silhouette: erase only border cells of the room (outline visible, interior fog stays)
	for x in range(room["rect"].position.x, room["rect"].end.x):
		fog_layer.erase_cell(Vector2i(x, room["rect"].position.y))          ## top row
		fog_layer.erase_cell(Vector2i(x, room["rect"].end.y - 1))            ## bottom row
	for y in range(room["rect"].position.y, room["rect"].end.y):
		fog_layer.erase_cell(Vector2i(room["rect"].position.x, y))           ## left col
		fog_layer.erase_cell(Vector2i(room["rect"].end.x - 1, y))            ## right col
	_show_room_icon(room, false)  ## show "?" icon

# ---------------------------------------------------------------------------
# Room icons (UI-SPEC §Room Type Icons)
# ---------------------------------------------------------------------------

func _spawn_room_icons() -> void:
	for room in _rooms:
		var icon_container := Node2D.new()                          ## D-G-01: Node2D preserves position
		icon_container.name = "RoomIcon_%d" % room["id"]
		var room_center_world: Vector2 = (Vector2(room["rect"].get_center()) * TILE_SIZE)
		icon_container.position = room_center_world - Vector2(8, 24)  ## sm left, lg up above center
		icon_container.visible = false                              ## hidden until fog reveals

		var icon_label := Label.new()                              ## D-G-02: Label only, no ColorRect
		icon_label.name = "IconLabel"
		icon_label.text = "?"
		icon_label.add_theme_font_size_override("font_size", 12)
		icon_label.add_theme_color_override("font_color", ROOM_ICON_COLORS["unknown"])
		## No position offset on label — Node2D owns the world offset; label at (0,0) relative.

		icon_container.add_child(icon_label)
		room_icon_layer.add_child(icon_container)

		## Boss room on floor 3 is always revealed (UI-SPEC exception).
		if room["type"] == "boss":
			_show_room_icon(room, true)

func _show_room_icon(room: Dictionary, revealed: bool) -> void:
	var icon_container := room_icon_layer.get_node_or_null("RoomIcon_%d" % room["id"])
	if icon_container == null:
		return
	icon_container.visible = true
	var icon_label: Label = icon_container.get_node_or_null("IconLabel")
	if icon_label == null:                                ## D-G-02: guard only on Label
		return
	if revealed:
		var type_key: String = room["type"]
		if type_key == "combat" and room.get("cleared", false):
			type_key = "combat_cleared"
		icon_label.add_theme_color_override("font_color",  ## D-G-02: color on Label, not ColorRect
			ROOM_ICON_COLORS.get(type_key, Color.WHITE))
		icon_label.text = ROOM_ICON_LABELS.get(room["type"], "?")
	else:
		icon_label.add_theme_color_override("font_color", ROOM_ICON_COLORS["unknown"])
		icon_label.text = "?"

# ---------------------------------------------------------------------------
# Player movement (RESEARCH.md Pattern 4)
# ---------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not _can_move:
		return
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	var dir := Vector2i.ZERO
	match event.keycode:
		KEY_RIGHT: dir = Vector2i.RIGHT
		KEY_LEFT:  dir = Vector2i.LEFT
		KEY_UP:    dir = Vector2i.UP
		KEY_DOWN:  dir = Vector2i.DOWN
	if dir != Vector2i.ZERO:
		_try_move(dir)

func _try_move(dir: Vector2i) -> void:
	## WR-01: convert global position to floor_layer local space before mapping to tile coords.
	## player_token.position is in DungeonScene space; local_to_map() expects floor_layer space.
	var current_tile := floor_layer.local_to_map(floor_layer.to_local(player_token.global_position))
	var target_tile := current_tile + dir
	if floor_layer.get_cell_atlas_coords(target_tile) == FLOOR_ATLAS:
		player_token.position += Vector2(dir) * TILE_SIZE
		_on_player_moved(target_tile)

# ---------------------------------------------------------------------------
# Room entry detection (RESEARCH.md Pattern 5, Pitfall 3)
# ---------------------------------------------------------------------------

func _on_player_moved(cell: Vector2i) -> void:
	_update_fog(cell)
	_update_hud()

	var room_id: int = _room_cell_map.get(cell, -1)
	if room_id == -1:
		## Corridor or wall — reset last entered room so re-entering same room is allowed.
		_last_entered_room_id = -1
		return
	if room_id == _last_entered_room_id:
		return   ## Pitfall 3: same room — no re-trigger
	_last_entered_room_id = room_id
	var room: Dictionary = _rooms_by_id.get(room_id, {})
	if room.is_empty():
		return
	Events.room_entered.emit(room_id, room.get("type", ""))
	_handle_room_entry(room)

func _handle_room_entry(room: Dictionary) -> void:
	match room.get("type", ""):
		"combat":
			if not room.get("cleared", false):
				var enemy_id: String = room.get("enemy_id", "goblin")
				var enemy_res: EnemyData = load("res://data/enemies/" + enemy_id + ".tres")
				if enemy_res == null:
					push_error("DungeonScene: enemy resource not found: %s" % enemy_id)
					return   ## WR-03: keep player in dungeon; do not transition
				GameState.pending_enemy = enemy_res
				GameState.pending_room_id = room.get("id", -1)
				GameState.pending_room_type = room.get("type", "")   ## CR-01: store room type for boss-victory check
				## Phase 4: pass floor loot card ID to CombatScene via GameState (D-CR-03).
				## CombatScene reads this in _ready() and passes it back via pending_loot_card_id after victory.
				GameState.pending_loot_card_id = room.get("loot_card_id", "")
				RunData.return_room_id = room.get("id", -1)
				_can_move = false
				GameState.transition_to(GameState.Phase.COMBAT,
					"res://scenes/combat/combat_scene.tscn")
		"boss":
			var enemy_res: EnemyData = load("res://data/enemies/dungeon_boss.tres")
			if enemy_res == null:
				push_error("DungeonScene: boss resource not found: res://data/enemies/dungeon_boss.tres")
				return   ## WR-03: keep player in dungeon; do not transition
			GameState.pending_enemy = enemy_res
			GameState.pending_room_id = room.get("id", -1)
			GameState.pending_room_type = room.get("type", "")   ## CR-01: store room type for boss-victory check
			## Phase 4: bosses have no floor loot — clear any stale value.
			GameState.pending_loot_card_id = ""
			RunData.return_room_id = room.get("id", -1)
			_can_move = false
			GameState.transition_to(GameState.Phase.COMBAT,
				"res://scenes/combat/combat_scene.tscn")
		"staircase":
			RunData.floor += 1
			RunData.dungeon_result = {}  ## clear cache so new floor generates fresh
			_load_floor(RunData.floor)
		"shop":
			RunData.return_room_id = room.get("id", -1)
			_can_move = false
			GameState.transition_to(GameState.Phase.SHOP, "res://scenes/shop/shop_scene.tscn")
		"rest":
			if room.get("cleared", false):
				return   ## D-R-06: cleared rest room never re-offers
			GameState.pending_room_id = room.get("id", -1)
			GameState.pending_room_type = room.get("type", "")
			RunData.return_room_id = room.get("id", -1)
			_can_move = false
			GameState.transition_to(GameState.Phase.REST, "res://scenes/rest/rest_scene.tscn")

# ---------------------------------------------------------------------------
# Combat return (resume after combat ends)
# ---------------------------------------------------------------------------

## Called when CombatScene emits Events.combat_ended(victory).
## NOTE: DungeonScene IS freed by change_scene_to_file() before this signal fires.
## The is_instance_valid(self) guard below will return false in that path, so this
## handler only fires when DungeonScene remains in tree (e.g. future Option-A overlay model).
## CR-01 fix: cleared-room state is persisted into RunData.cleared_rooms by CombatScene's
## _on_restart_timer_timeout() path; DungeonScene._load_floor() restores it on next load.
func _on_combat_ended(victory: bool) -> void:
	if not is_instance_valid(self):
		return
	if not victory:
		## Player died — run ends. Phase 6 will handle proper death screen.
		## For Phase 3: transition to DEATH phase (no scene yet — stays in dungeon).
		GameState.current_phase = GameState.Phase.DEATH
		return
	## Mark the last-entered room as cleared.
	if _last_entered_room_id != -1 and _rooms_by_id.has(_last_entered_room_id):
		_rooms_by_id[_last_entered_room_id]["cleared"] = true
		## Persist to RunData so the cleared state survives scene transitions (CR-01).
		if not RunData.cleared_rooms.has(_last_entered_room_id):
			RunData.cleared_rooms.append(_last_entered_room_id)
		## Also update the rooms array entry.
		for i in range(_rooms.size()):
			if _rooms[i]["id"] == _last_entered_room_id:
				_rooms[i]["cleared"] = true
				break
		## Update room icon to cleared state.
		_show_room_icon(_rooms_by_id[_last_entered_room_id], true)
	## Check for run victory (boss defeated on floor 3).
	if RunData.floor == 3 and _rooms_by_id.get(_last_entered_room_id, {}).get("type", "") == "boss":
		_show_victory_overlay()
	_can_move = true

# ---------------------------------------------------------------------------
# Victory overlay (UI-SPEC §Copywriting)
# ---------------------------------------------------------------------------

func _show_victory_overlay() -> void:
	## WR-03: assert $HUD is a Control or CanvasLayer so PRESET_FULL_RECT on the overlay
	## computes correctly. A plain Node2D parent would produce zero-size anchors.
	assert($HUD is CanvasLayer or $HUD is Control,
		"DungeonScene: $HUD must be a CanvasLayer or Control for overlay to work")
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.7)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var label := Label.new()
	label.text = "Victory! Run Complete."
	label.add_theme_font_size_override("font_size", 24)
	label.add_theme_color_override("font_color", Color(0.298, 0.686, 0.314, 1))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(label)
	$HUD.add_child(overlay)
	_can_move = false
	Events.run_ended.emit({"victory": true, "floor": RunData.floor})  ## Phase 5 D-B-02: flush pick-rate stats on successful run.
	## Phase 7 will replace this with a proper victory screen.

# ---------------------------------------------------------------------------
# HUD update
# ---------------------------------------------------------------------------

func _update_hud() -> void:
	if floor_label != null:
		floor_label.text = "Floor %d / 3" % RunData.floor
	if player_hp_bar != null:
		player_hp_bar.max_value = RunData.max_hp
		player_hp_bar.value = RunData.hp
	if player_hp_label != null:
		player_hp_label.text = "%d / %d HP" % [RunData.hp, RunData.max_hp]
	## Phase 4: credits display (ECON-01).
	if credits_label_node != null:
		credits_label_node.text = "%d cr" % RunData.credits
	## Phase 4: deck button count.
	if deck_button != null:
		deck_button.text = "Deck (%d)" % RunData.deck.size()
	## Phase 4: relic row.
	_update_relic_row()

# ---------------------------------------------------------------------------
# Enemy ID assignment for combat rooms
# ---------------------------------------------------------------------------

## Assigns enemy IDs to combat rooms using seeded RNG for reproducibility.
func _assign_enemy_ids() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = max(1, RunData.dungeon_seed + RunData.floor * 1000 + 999)   ## WR-04: *1000 matches CombatScene pattern; +floor alone gives nearly identical sequences per floor
	for room in _rooms:
		if room.get("type", "") == "combat":
			var idx: int = rng.randi_range(0, ENEMY_IDS.size() - 1)
			room["enemy_id"] = ENEMY_IDS[idx]
			## Phase 4: 30% chance of floor loot card drop (D-CR-03, CARD-04).
			## Seeded deterministically so revisiting gives same result.
			room["floor_loot"] = (rng.randf() < 0.30)
			if room["floor_loot"]:
				## Phase 6 D-U-04: floor loot must respect unlock filter.
				var pool: Array = CardRegistry.get_unlocked_pool()
				if not pool.is_empty():
					var picked: CardData = pool[rng.randi_range(0, pool.size() - 1)]
					room["loot_card_id"] = picked.id
				else:
					room["floor_loot"] = false  ## guard: empty pool means no loot
					room["loot_card_id"] = ""
			else:
				room["loot_card_id"] = ""

# ---------------------------------------------------------------------------
# Deck viewer overlay (UI-04, D-DV-01)
# ---------------------------------------------------------------------------

## Phase 4: Toggle deck viewer overlay (UI-04, D-DV-01).
func _on_deck_button_pressed() -> void:
	if deck_viewer_layer == null:
		return
	if deck_viewer_layer.visible:
		deck_viewer_layer.visible = false
	else:
		_populate_deck_viewer()
		deck_viewer_layer.visible = true

## Populates the deck viewer with current RunData.deck contents.
func _populate_deck_viewer() -> void:
	if card_list_vbox == null or deck_viewer_title == null:
		return
	for child in card_list_vbox.get_children():
		child.queue_free()
	deck_viewer_title.text = "Your Deck — %d cards" % RunData.deck.size()
	if deck_viewer_empty_label != null:
		deck_viewer_empty_label.visible = RunData.deck.is_empty()
	for card_id in RunData.deck:
		var card: CardData = CardRegistry.get_card(card_id)
		if card == null:
			continue
		var row := Label.new()
		row.text = "%s  %d cr  · %s" % [card.card_name, card.cost, card.description]
		row.add_theme_font_size_override("font_size", 14)
		card_list_vbox.add_child(row)

# ---------------------------------------------------------------------------
# Relic HUD row (RELI-03)
# ---------------------------------------------------------------------------

## Phase 4: Populate relic HUD row with active relics (RELI-03).
func _update_relic_row() -> void:
	if relic_row == null:
		return
	for child in relic_row.get_children():
		child.queue_free()
	var count: int = 0
	for relic_id in RunData.relics:
		if count >= 6:  ## UI-SPEC max 6 visible
			break
		var relic: RelicData = RelicRegistry.get_relic(relic_id)
		if relic == null:
			continue
		var icon := ColorRect.new()
		icon.color = relic.placeholder_color
		icon.custom_minimum_size = Vector2(24, 24)
		icon.tooltip_text = "%s — %s" % [relic.relic_name, relic.description]
		relic_row.add_child(icon)
		count += 1

# ---------------------------------------------------------------------------
# Input handling for deck viewer close (T-04-08-01 mitigation)
# ---------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if deck_viewer_layer != null and deck_viewer_layer.visible:
		if event.is_action_pressed("ui_cancel"):
			deck_viewer_layer.visible = false
			get_viewport().set_input_as_handled()
