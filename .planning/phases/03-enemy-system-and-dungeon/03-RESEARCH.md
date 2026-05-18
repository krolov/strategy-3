# Phase 3: Enemy System and Dungeon - Research

**Researched:** 2026-05-18
**Domain:** Godot 4.4 GDScript — BSP dungeon generation, TileMapLayer, fog of war, tile-based movement, multi-phase boss, enemy intent extension
**Confidence:** HIGH

---

<user_constraints>
## User Constraints (from CONTEXT.md)

### Locked Decisions

- D-01: Room entry triggers on ANY tile tagged as room. No central tile or doorway special case.
- D-02: Corridor tiles stay visible after traversal. Fog only covers unexplored zones.
- D-03: Fog hybrid: room outlines (silhouettes) visible from start, type hidden as "?".
- D-04: Type icon revealed at REVEAL_RADIUS ≈ 4–5 tiles (Manhattan distance). Constant in DungeonScene.
- D-05: Room contents (enemies, items) not visible until entered.
- D-06: No minimap. Camera2D follows player. All 15–20 rooms reachable via scroll.
- D-07: 15–20 rooms per floor (BSP constant ROOM_COUNT_RANGE). Three floors; floor 3 ends with boss.
- D-08: All regular enemies use a fixed intent cycle. Predictability is a design feature.
- D-09: Seven intent types — inherited: attack, block, weakness; new: vulnerability, strength_buff, multi_attack, attack_and_block.
- D-10: Minimum 5 unique enemy archetypes. Specific HP/damage values are planner's discretion.
- D-11: EnemyData extended with `phases: Array` field. Phase entry: `{ "cycle": Array, "hp_threshold": float }`. Phase transition emits a telegraph turn. Regular enemies leave `phases` empty.
- D-12: Final boss v1 — 2 phases (50% threshold). Schema supports N phases without code change.
- D-13: Boss room always on floor 3, unique. Victory: `Events.combat_ended(true)` → run_victory.

### Claude's Discretion

- BSP algorithm parameters: partition depth, minimum leaf size, iteration count.
- Tile size (recommendation: 32×32 px) and Camera2D smoothing/limits.
- Room type distribution (~60% combat, 1–2 shop, 1–2 rest, 1 boss).
- Specific HP, damage, intent cycles for 5+ archetypes.
- Visited-tile tracking approach (Dictionary visited_tiles).

### Deferred Ideas (OUT OF SCOPE)

- Minimap — deferred to Phase 7/8.
- Full-screen map (M key) — deferred to Phase 7.
- Elite rooms — v2 requirement (CONT-04).
- Event rooms — v2 requirement (CONT-03).
- Drag-and-drop cards — Phase 8 polish.
</user_constraints>

---

<phase_requirements>
## Phase Requirements

| ID | Description | Research Support |
|----|-------------|------------------|
| COMB-08 | 5+ unique enemy types with distinct intent patterns | EnemyData .tres files; fixed intent cycle pattern; 4 new intent types implemented in combat_logic.gd |
| COMB-09 | Final boss on floor 3 with unique multi-phase intent pattern | EnemyData.phases extension; HP threshold check in CombatScene._check_combat_end(); telegraph intent type |
| DUNG-01 | BSP procedural dungeon — rooms + corridors, tile map | BSP Branch class; recursive split_branch(); room placement in leaf nodes; L-shaped corridor carving; TileMapLayer.set_cell() |
| DUNG-02 | 3 floors per run, each separate generation; boss on floor 3 | RunData.floor counter; dungeon_seed + floor_number seeding; floor transition via staircase room |
| DUNG-03 | Fog of war — unexplored rooms hidden until visited | Separate fog TileMapLayer node; set_cell() to place/erase fog tiles; visited_tiles Dictionary |
| DUNG-04 | Room-type icons visible before entering | Control nodes anchored to room center; Manhattan distance check vs REVEAL_RADIUS constant |
| DUNG-05 | Room types: combat, shop, rest, boss; floor transition via staircase | Room metadata in BSPGenerator output (room_data Dictionary); staircase as special room type |
| DUNG-06 | Tile-by-tile player movement, top-down view | Area2D + RayCast2D pattern; WASD/arrows; snap to 32px grid; local_to_map() for room detection |
| UI-03 | Dungeon screen with tile map; player orientation via camera | Camera2D child of player; position_smoothing_enabled; limit_left/right/top/bottom set to map bounds |
</phase_requirements>

---

## Summary

Phase 3 introduces the dungeon exploration layer and expands the enemy system. Two independent work streams converge: (1) a BSP dungeon generator that outputs a connected tile map with room metadata and fog of war, and (2) an enemy content pass that adds 5+ enemy .tres files and extends EnemyData with multi-phase boss support.

The dungeon generator is a pure-logic GDScript class (extends RefCounted) that produces a data structure — an Array of room Dictionaries and a 2D tile array — which DungeonScene then renders via TileMapLayer. The generator has no scene tree dependencies, making it fully unit-testable with GUT. The fog of war implementation uses a second TileMapLayer node stacked above the floor layer; fog tiles are erased cell-by-cell as the player moves within REVEAL_RADIUS.

The combat extension is an additive pass: four new intent types are added to CombatLogic; EnemyData gains a backward-compatible `phases: Array` field; the CombatScene FSM is extended with a phase-transition check after each COMBAT_END detection. The DungeonScene → CombatScene handoff uses a `pending_enemy: EnemyData` field on GameState before calling `transition_to(Phase.COMBAT, path)`.

**Primary recommendation:** Implement BSPGenerator as a headless GDScript class with a seeded RNG; build DungeonScene to consume its output; keep all fog-of-war state in DungeonScene (not in the generator). Extend EnemyData and CombatScene as additive changes — no existing Phase 2 code is deleted.

---

## Architectural Responsibility Map

| Capability | Primary Tier | Secondary Tier | Rationale |
|------------|-------------|----------------|-----------|
| BSP dungeon layout generation | Logic (BSPGenerator class) | — | No scene tree needed; pure math; makes it GUT-testable |
| TileMapLayer rendering (floor + fog) | Scene (DungeonScene) | — | Requires Node tree; consumes BSPGenerator output |
| Player tile movement + collision | Scene (PlayerToken node in DungeonScene) | — | Physics/input lives in scene; position snapped to 32px grid |
| Room type detection on player entry | Scene (DungeonScene, polling in _physics_process) | Events autoload (emit) | Convert player global_pos to map coords; lookup room_data dict |
| Fog of war state + reveal | Scene (DungeonScene, fog_layer TileMapLayer) | — | Stateful; driven by player position each frame |
| Camera following | Scene (Camera2D child of PlayerToken) | — | Reparenting is the Godot 4 idiomatic pattern |
| Room-type icons | Scene (DungeonScene, Control nodes as children) | — | Positioned at room centers; shown/hidden by reveal logic |
| Enemy intent cycle | Data (EnemyData .tres) | Logic (CombatScene FSM) | Data defines the cycle; CombatScene executes it |
| Multi-phase boss transition | Logic (CombatScene._check_phase_transition()) | Data (EnemyData.phases) | HP check triggers phase switch; telegraph is a special intent |
| New intent types (vulnerability etc.) | Logic (CombatLogic + CombatScene._execute_enemy_turn) | — | Additive match cases; no new classes needed |
| DungeonScene → CombatScene handoff | Autoload (GameState.pending_enemy) | Logic (GameState.transition_to) | Standard pattern: store data in autoload, then change scene |

---

## Standard Stack

### Core

| Library | Version | Purpose | Why Standard |
|---------|---------|---------|--------------|
| Godot 4.4 TileMapLayer | Built-in (4.3+) | Tile-based dungeon rendering | TileMap deprecated in 4.3; TileMapLayer is the replacement `[VERIFIED: docs.godotengine.org]` |
| GDScript (only) | 4.4 | All game logic | CLAUDE.md mandate; GDScript-only project |
| GUT | v9.x (installed Phase 1) | Unit testing BSPGenerator, new intents, phase logic | Already installed; covers headless logic `[VERIFIED: codebase]` |

### Supporting

| Library | Version | Purpose | When to Use |
|---------|---------|---------|-------------|
| Camera2D (built-in) | 4.4 | Player-following camera with smooth scroll | Child of PlayerToken; set limits to map bounds |
| RandomNumberGenerator (built-in) | 4.4 | Seeded BSP generation | Seed = RunData.dungeon_seed + RunData.floor |
| RayCast2D (built-in) | 4.4 | Wall collision check before tile movement | Player movement — check target cell before moving |
| Area2D (built-in) | 4.4 | Alternative player root node for room detection | If collision-based room entry is preferred over coordinate polling |

### Alternatives Considered

| Instead of | Could Use | Tradeoff |
|------------|-----------|----------|
| Two separate TileMapLayer nodes (floor + fog) | Single TileMapLayer with modulate per tile | Per-tile modulate removed in Godot 4.5; two-node approach is more maintainable `[VERIFIED: github.com/godotengine/godot-proposals/issues/6947]` |
| Area2D player for room detection | Coordinate polling in _process | Polling is simpler (no collision shapes per room); sufficient for turn-based game |
| RayCast2D for wall check | Physics collision only | RayCast2D is explicit and testable; matches kidscancode.org Godot 4 recipe `[CITED: kidscancode.org/godot_recipes/4.x/2d/grid_movement]` |

---

## Architecture Patterns

### System Architecture Diagram

```
  [Input: WASD/Arrows]
          │
          ▼
  [PlayerToken Node2D]
    - RayCast2D → check wall tile at target cell
    - position snapped to 32px grid
    - Camera2D child (follows automatically)
          │
          ▼ (every step)
  [DungeonScene._on_player_moved()]
    - local_to_map(player.global_position) → current_cell
    - room_data[current_cell] → room_type (if any)
    - update fog_layer (erase fog within REVEAL_RADIUS)
    - update icon visibility (show/hide room icons)
    - if room_type changed → Events.room_entered(room_id, room_type)
          │
          ├──► room_type == "combat" / "boss"
          │      GameState.pending_enemy = enemy_data_for_room
          │      GameState.transition_to(COMBAT, "res://scenes/combat/combat_scene.tscn")
          │
          ├──► room_type == "staircase"
          │      RunData.floor += 1
          │      BSPGenerator.generate(dungeon_seed + floor)
          │      DungeonScene reloads / regenerates tiles
          │
          └──► room_type == "shop" | "rest" (Phase 4 stub — no action in Phase 3)

  [BSPGenerator (headless RefCounted)]
    Input: rng (seeded), map_size, min_room_size, room_count_range
    Output: { "rooms": Array[Dict], "floor_tiles": Array[Vector2i], "corridor_tiles": Array[Vector2i] }
    - split_branch() recursive partition
    - generate_rooms() places Rect2i in leaf nodes
    - connect_rooms() L-shaped corridors between sibling centers
    - assign_room_types() distributes combat/shop/rest/boss/staircase
    - room Dict: { id, rect, type, enemy_id, cleared }

  [TileMapLayer: floor_layer]  ←── BSPGenerator output → set_cell() for floor + wall tiles
  [TileMapLayer: fog_layer]    ←── DungeonScene: set_cell() fog / erase revealed cells

  [EnemyData .tres files]  ←── GameState.pending_enemy → CombatScene
  [CombatScene FSM]
    - Extended: _check_phase_transition() after enemy HP change
    - Extended: _execute_enemy_turn() handles 4 new intent types
    - Extended: _show_enemy_intent() renders 4 new intent UI colors
```

### Recommended Project Structure

```
scenes/
├── dungeon/
│   ├── dungeon_scene.tscn       # DungeonScene root (Node2D)
│   └── dungeon_scene.gd
scripts/
├── dungeon/
│   └── bsp_generator.gd         # Headless BSPGenerator (RefCounted)
├── resources/
│   └── enemy_data.gd            # Extended with phases field
data/
├── enemies/
│   ├── goblin.tres
│   ├── orc_warrior.tres
│   ├── witch.tres
│   ├── shield_guard.tres
│   ├── cursed_archer.tres
│   └── dungeon_boss.tres
test/
└── unit/
    ├── test_bsp_generator.gd    # BSP connectivity, room size, no isolated rooms
    ├── test_enemy_data_phases.gd
    └── test_combat_new_intents.gd
```

### Pattern 1: BSP Generator (Headless)

**What:** A RefCounted class with no Node dependencies that builds the dungeon layout.
**When to use:** Called from DungeonScene._ready() and on each floor transition.

```gdscript
# Source: slashskill.com/procedural-dungeon-generation-in-godot-4 + project adaptation
class_name BSPGenerator
extends RefCounted

const MIN_PARTITION_SIZE := 10   # tiles
const MIN_ROOM_SIZE := 4          # tiles — ROADMAP Success Criterion 1
const ROOM_PADDING := 2

var rng: RandomNumberGenerator

class Branch:
    var position: Vector2i
    var size: Vector2i
    var left: Branch
    var right: Branch
    var room: Rect2i      # assigned in leaf nodes only
    var room_id: int = -1

    func is_leaf() -> bool:
        return left == null and right == null

    func get_center() -> Vector2i:
        if room != Rect2i():
            return room.position + room.size / 2
        return position + size / 2

    func get_leaves() -> Array:
        if is_leaf():
            return [self]
        var leaves := []
        if left:  leaves.append_array(left.get_leaves())
        if right: leaves.append_array(right.get_leaves())
        return leaves

func generate(seed_value: int, map_size: Vector2i) -> Dictionary:
    rng = RandomNumberGenerator.new()
    rng.seed = seed_value
    # ... split, place, connect, assign types
    # Returns: { "rooms": Array[Dictionary], "floor_tiles": Array[Vector2i],
    #             "corridor_tiles": Array[Vector2i] }
```

### Pattern 2: TileMapLayer Rendering

**What:** DungeonScene consumes BSPGenerator output and calls set_cell().
**When to use:** After BSPGenerator.generate() returns.

```gdscript
# Source: Verified against docs.godotengine.org/en/stable/classes/class_tilemaplayer.html
# and slashskill.com BSP tutorial

# Source IDs and atlas coords depend on the TileSet resource.
# For programmer art: create a TileSet with two AtlasSources:
#   source 0, atlas (0,0) = wall tile (dark ColorRect)
#   source 0, atlas (1,0) = floor tile (lighter ColorRect)
const TILE_SOURCE := 0
const WALL_ATLAS  := Vector2i(0, 0)
const FLOOR_ATLAS := Vector2i(1, 0)

func _render_dungeon(result: Dictionary) -> void:
    # Fill map with walls first
    for x in range(MAP_SIZE.x):
        for y in range(MAP_SIZE.y):
            floor_layer.set_cell(Vector2i(x, y), TILE_SOURCE, WALL_ATLAS)
    # Carve floor tiles
    for cell in result.floor_tiles:
        floor_layer.set_cell(cell, TILE_SOURCE, FLOOR_ATLAS)
    for cell in result.corridor_tiles:
        floor_layer.set_cell(cell, TILE_SOURCE, FLOOR_ATLAS)
    # Fill fog layer completely (all cells = fog tile)
    for x in range(MAP_SIZE.x):
        for y in range(MAP_SIZE.y):
            fog_layer.set_cell(Vector2i(x, y), TILE_SOURCE, FOG_ATLAS)
```

### Pattern 3: Fog of War with Two TileMapLayer Nodes

**What:** Separate `fog_layer` TileMapLayer sits above `floor_layer`; erasing a fog cell reveals the floor below.
**When to use:** Called every time the player moves.

```gdscript
# Source: Godot Forum fog-of-war discussion + proposal #6947 (per-tile modulate removed)
# Two-node approach: floor_layer (z=0) + fog_layer (z=1, no collision)
const REVEAL_RADIUS := 5       # Manhattan distance

func _update_fog(player_cell: Vector2i) -> void:
    for room in current_rooms:
        var room_center := room.rect.get_center() as Vector2i
        var dist := absi(player_cell.x - room_center.x) + absi(player_cell.y - room_center.y)
        if dist <= REVEAL_RADIUS:
            _reveal_room(room)
        elif not room.id in _silhouette_rooms:
            _show_silhouette(room)
    # Always reveal corridor tiles as player walks through them
    _reveal_tile(player_cell)

func _reveal_room(room: Dictionary) -> void:
    for x in range(room.rect.position.x, room.rect.end.x):
        for y in range(room.rect.position.y, room.rect.end.y):
            fog_layer.erase_cell(Vector2i(x, y))   # erase = reveal floor below
    _show_room_icon(room, true)

func _show_silhouette(room: Dictionary) -> void:
    # Silhouette: erase fog only at the border cells, not the interior
    # Interior fog stays; player sees room outline
    _show_room_icon(room, false)   # show "?" icon, not type icon
```

### Pattern 4: Tile-Based Player Movement

**What:** Area2D (or Node2D) player snapped to 32px grid; RayCast2D checks wall before moving.
**When to use:** All player input in dungeon.

```gdscript
# Source: kidscancode.org/godot_recipes/4.x/2d/grid_movement
const TILE_SIZE := 32

var _can_move := true  # prevents diagonal / simultaneous input

func _unhandled_input(event: InputEvent) -> void:
    if not _can_move:
        return
    var dir := Vector2i.ZERO
    if event.is_action_pressed("ui_right"): dir = Vector2i.RIGHT
    elif event.is_action_pressed("ui_left"):  dir = Vector2i.LEFT
    elif event.is_action_pressed("ui_up"):    dir = Vector2i.UP
    elif event.is_action_pressed("ui_down"):  dir = Vector2i.DOWN
    if dir != Vector2i.ZERO:
        _try_move(dir)

func _try_move(dir: Vector2i) -> void:
    ray.target_position = Vector2(dir) * TILE_SIZE
    ray.force_raycast_update()
    if not ray.is_colliding():
        position += Vector2(dir) * TILE_SIZE
        emit_signal("player_moved", floor_layer.local_to_map(global_position))
```

### Pattern 5: Room Entry Detection (Polling)

**What:** After each move, check which room_data entry covers the player's tile.
**When to use:** In DungeonScene connected to player's `player_moved` signal.

```gdscript
# Source: Derived from forum pattern: local_to_map + room_data dictionary lookup
# room_cell_to_room_id: Dictionary mapping Vector2i → room_id (built during render)

func _on_player_moved(cell: Vector2i) -> void:
    _update_fog(cell)
    var room_id: int = room_cell_map.get(cell, -1)
    if room_id == -1:
        return   # corridor or wall — no room action
    var room: Dictionary = rooms_by_id[room_id]
    if room.type != _last_room_id:
        _last_room_id = room_id
        Events.room_entered.emit(room_id, room.type)
        _handle_room_entry(room)

func _handle_room_entry(room: Dictionary) -> void:
    match room.type:
        "combat":
            if not room.cleared:
                var enemy_data: EnemyData = load("res://data/enemies/" + room.enemy_id + ".tres")
                GameState.pending_enemy = enemy_data
                GameState.transition_to(GameState.Phase.COMBAT,
                    "res://scenes/combat/combat_scene.tscn")
        "staircase":
            RunData.floor += 1
            _load_floor(RunData.floor)
        "boss":
            var enemy_data: EnemyData = load("res://data/enemies/dungeon_boss.tres")
            GameState.pending_enemy = enemy_data
            GameState.transition_to(GameState.Phase.COMBAT,
                "res://scenes/combat/combat_scene.tscn")
```

### Pattern 6: EnemyData phases Extension (Backward-Compatible)

**What:** Add `phases: Array` field to enemy_data.gd; regular enemies leave it empty.
**When to use:** Extending existing enemy_data.gd in Phase 3.

```gdscript
# scripts/resources/enemy_data.gd — additive extension
@export var phases: Array = []
# Format: [ { "cycle": [...intents], "hp_threshold": 0.5 },
#            { "cycle": [...intents], "hp_threshold": 0.0 } ]
# Empty array = regular enemy (no phase transitions)
```

### Pattern 7: Multi-Phase Boss Transition in CombatScene

**What:** After each enemy HP change, check if HP crossed a phase threshold.
**When to use:** Called from _execute_enemy_turn() and _handle_card_click() (after damage).

```gdscript
# Extension to combat_scene.gd — additive only
var _current_phase_index: int = 0
var _phase_transitioning: bool = false

func _check_phase_transition() -> void:
    if enemy_data == null or enemy_data.phases.is_empty():
        return
    if _current_phase_index >= enemy_data.phases.size() - 1:
        return   # already on final phase
    var next_phase: Dictionary = enemy_data.phases[_current_phase_index + 1]
    var threshold: float = next_phase.get("hp_threshold", 0.0)
    if float(enemy_entity.hp) / float(enemy_entity.max_hp) <= threshold:
        _current_phase_index += 1
        _enemy_intent_index = 0   # reset cycle
        _phase_transitioning = true
        # Inject telegraph intent NEXT — it fires on the immediately following ENEMY_INTENT

func _get_current_intent() -> Dictionary:
    if _phase_transitioning:
        _phase_transitioning = false
        return {"type": "telegraph", "value": 0, "message": "Rage!"}
    if enemy_data == null or enemy_data.intent_cycle.is_empty():
        return {"type": "attack", "value": 6}
    # If multi-phase, use current phase's cycle
    if not enemy_data.phases.is_empty() and _current_phase_index < enemy_data.phases.size():
        var phase_cycle: Array = enemy_data.phases[_current_phase_index].get("cycle", [])
        if not phase_cycle.is_empty():
            return phase_cycle[_enemy_intent_index % phase_cycle.size()]
    return enemy_data.intent_cycle[_enemy_intent_index % enemy_data.intent_cycle.size()]
```

### Pattern 8: New Intent Types in _execute_enemy_turn()

**What:** Additive match cases for 4 new intent types.
**When to use:** Extending the existing match block in combat_scene.gd.

```gdscript
# Additions to the match intent.get("type", "") block in _execute_enemy_turn()
"vulnerability":
    player_entity.status_effects["vulnerability"] = (
        player_entity.status_effects.get("vulnerability", 0) + intent.get("value", 0)
    )
"strength_buff":
    enemy_entity.status_effects["strength"] = (
        enemy_entity.status_effects.get("strength", 0) + intent.get("value", 0)
    )
"multi_attack":
    var hits: int = intent.get("hits", 1)
    var hit_dmg: int = intent.get("value", 0)
    for _h in hits:
        var dmg: int = CombatLogic.calculate_damage(
            hit_dmg, enemy_entity.as_dict(), player_entity.as_dict())
        player_entity.take_damage(dmg)
        _flash_damage_on_hp_bar(player_hp_bar)
"attack_and_block":
    var base_dmg: int = intent.get("value", 0)
    var shield: int = intent.get("block_value", 0)
    var final_dmg: int = CombatLogic.calculate_damage(
        base_dmg, enemy_entity.as_dict(), player_entity.as_dict())
    player_entity.take_damage(final_dmg)
    _flash_damage_on_hp_bar(player_hp_bar)
    enemy_entity.status_effects["block"] = (
        enemy_entity.status_effects.get("block", 0) + shield
    )
"telegraph":
    pass  # No damage — visual only; banner was shown in ENEMY_INTENT state
```

### Pattern 9: DungeonScene → CombatScene Data Handoff

**What:** GameState stores pending_enemy before scene change; CombatScene reads it in _ready().
**When to use:** Any room entry that triggers combat.

```gdscript
# In GameState.gd — add one field (additive)
var pending_enemy: EnemyData = null

# In DungeonScene — before transition:
GameState.pending_enemy = load("res://data/enemies/" + enemy_id + ".tres")
GameState.transition_to(GameState.Phase.COMBAT, "res://scenes/combat/combat_scene.tscn")

# In CombatScene._ready() — replace the existing null-check stub:
if enemy_data == null and GameState.pending_enemy != null:
    enemy_data = GameState.pending_enemy
    GameState.pending_enemy = null  # consume once
```

### Pattern 10: Camera2D Following Player

**What:** Camera2D as direct child of PlayerToken; limits set to map pixel bounds.
**When to use:** DungeonScene setup after dungeon is generated.

```gdscript
# Source: docs.godotengine.org/en/stable/classes/class_camera2d.html
# Camera2D is a child of the PlayerToken node — reparenting is the idiomatic Godot 4 pattern
# camera.position = Vector2.ZERO (relative to player — always centered)
camera.position_smoothing_enabled = true
camera.position_smoothing_speed = 8.0    # pixels/sec — per UI-SPEC
var map_px := MAP_SIZE * TILE_SIZE   # e.g. Vector2i(80, 60) * 32 = (2560, 1920)
camera.limit_left = 0
camera.limit_top = 0
camera.limit_right = map_px.x
camera.limit_bottom = map_px.y
```

### Anti-Patterns to Avoid

- **Using TileMap (deprecated):** Always TileMapLayer. Never the old TileMap node.
- **Per-tile modulate for fog:** Feature removed in Godot 4.5. Use a separate fog_layer TileMapLayer instead.
- **Storing EnemyData Resource in RunData/save:** Store enemy_id string only; load resource at combat start.
- **Using `await` on timers in dungeon:** Same rule as Phase 2 — use `create_timer().timeout.connect()` with `CONNECT_ONE_SHOT`.
- **Placing boss room in random position on floor 3:** Boss room must always exist on floor 3. Assign boss room type AFTER BSP generation, to the leaf furthest from the start room by path length.
- **Unseeeded RNG in BSPGenerator:** Must pass seeded RNG from RunData.dungeon_seed + RunData.floor. Never use `randf()` directly.
- **Calling `get_tree().change_scene_to_file()` directly:** Always go through `GameState.transition_to()`.

---

## Don't Hand-Roll

| Problem | Don't Build | Use Instead | Why |
|---------|-------------|-------------|-----|
| Dungeon connectivity | Custom flood-fill post-processing | BSP tree structure | BSP guarantees connectivity by design — every sibling pair is corridor-connected `[CITED: slashskill.com BSP tutorial]` |
| Smooth camera | Manual lerp in _process | Camera2D.position_smoothing_enabled | Built-in; fewer moving parts; integrates with camera limits `[VERIFIED: docs.godotengine.org]` |
| Wall collision in dungeon | Physics collision shapes per room | RayCast2D + TileMapLayer collision layer | TileMapLayer can have collision shapes per atlas tile; RayCast2D checks before moving — no physics body needed for player |
| Multi-source random | Multiple `randf()` calls | Single seeded RandomNumberGenerator | CLAUDE.md anti-pattern: unseeded RNG in Godot uses global state — not reproducible |
| Boss phase detection | Scene reload or new enemy | phases array + phase_index in CombatScene | Additive data-driven approach; CombatScene already owns all FSM state |

**Key insight:** BSP connectivity is not probabilistic — it is a structural guarantee from the algorithm. Unlike random room scatter, BSP trees cannot produce isolated rooms if corridors connect every sibling pair at every tree level.

---

## Common Pitfalls

### Pitfall 1: TileSet Source ID Not Found at Runtime

**What goes wrong:** `set_cell()` silently does nothing if the source_id doesn't exist in the TileSet, or if atlas_coords points to an empty slot.
**Why it happens:** The TileSet resource must have at least one AtlasTextureSource registered with tiles at the specified atlas coordinates before `set_cell()` is called.
**How to avoid:** Create the TileSet with programmer-art tiles (two solid-color tiles: wall + floor) in the editor before Phase 3 execution begins. Reference source_id 0 and atlas coords Vector2i(0,0)/Vector2i(1,0) explicitly. Add a GUT test that verifies set_cell + get_cell_atlas_coords round-trips.
**Warning signs:** Dungeon renders as empty (no tiles visible), no Godot error printed.

### Pitfall 2: Fog Layer Collision Interfering with Player

**What goes wrong:** If fog_layer has collision shapes inherited from the TileSet, fog tiles will block the player's movement or RayCast2D.
**Why it happens:** TileMapLayer inherits the TileSet's collision configuration for all tiles.
**How to avoid:** The fog_layer TileMapLayer must use a TileSet with NO collision shapes on the fog tile. Use a separate TileSet for fog, or disable `collision_enabled` on the fog_layer node specifically. The floor_layer's wall tiles carry all collision shapes.
**Warning signs:** Player cannot move at all in unexplored areas.

### Pitfall 3: Room Entry Fires Every Frame While Standing

**What goes wrong:** `Events.room_entered` fires continuously while the player stands in a room, triggering repeated combat scene loads.
**Why it happens:** Polling `local_to_map(position)` in `_process` re-evaluates every frame.
**How to avoid:** Track `_last_entered_room_id: int = -1`. Only emit `room_entered` when `room_id != _last_entered_room_id`. Reset `_last_entered_room_id` when player leaves a room tile (enters a corridor).
**Warning signs:** CombatScene loads immediately on return from combat (re-enters same room).

### Pitfall 4: Multi-Phase Boss Fires Telegraph Twice

**What goes wrong:** `_check_phase_transition()` is called in both `_execute_enemy_turn()` (after damage) and after card effects — can trigger twice for the same threshold crossing.
**Why it happens:** HP threshold check is re-evaluated without tracking whether a transition is already pending.
**How to avoid:** Use a `_phase_transitioning: bool` flag set to `true` on transition detection. Subsequent calls to `_check_phase_transition()` skip if `_phase_transitioning` is already `true`. Clear the flag only when the telegraph intent is consumed in `_get_current_intent()`.
**Warning signs:** Boss emits two "Rage!" banners back to back.

### Pitfall 5: Floor-Specific Seed Not Advancing

**What goes wrong:** Floors 1, 2, 3 all generate identical dungeons.
**Why it happens:** `rng.seed = RunData.dungeon_seed` without adding `RunData.floor`.
**How to avoid:** `rng.seed = RunData.dungeon_seed + RunData.floor`. This produces unique but reproducible layouts per (run_seed, floor_number) pair.
**Warning signs:** All three floors are visually identical.

### Pitfall 6: BSP Produces Fewer Than Minimum Rooms

**What goes wrong:** Generator returns 12 rooms when 15–20 are expected.
**Why it happens:** If MIN_PARTITION_SIZE is set too high, many splits produce leaves too small for a room (< 4×4 + 2×padding). The 75%/100% probability of room placement can compound this.
**How to avoid:** With a 60×60 map and split_depth=4 (16 leaf nodes), use MIN_PARTITION_SIZE=8 and MIN_ROOM_SIZE=4. Room count will be 14–16 leaves with rooms. Tune with GUT test: assert room count >= 15 across 100 seeds.
**Warning signs:** Some floors feel empty; boss room placement has no suitable candidates.

### Pitfall 7: pending_enemy Not Consumed on Combat Return

**What goes wrong:** When returning from combat, DungeonScene triggers combat again because `GameState.pending_enemy` is still set.
**Why it happens:** `pending_enemy` is set in DungeonScene and read in CombatScene — but if CombatScene fails to nil it out, it persists.
**How to avoid:** CombatScene clears `GameState.pending_enemy = null` immediately in `_ready()` after reading it. DungeonScene only sets `pending_enemy` inside `_handle_room_entry()`, not on scene resume.
**Warning signs:** Combat starts instantly on returning to dungeon.

---

## Code Examples

### BSPGenerator.generate() Full Skeleton

```gdscript
# Source: slashskill.com BSP tutorial + project adaptation for seeded RNG and room metadata
# scripts/dungeon/bsp_generator.gd

class_name BSPGenerator
extends RefCounted

const MIN_PARTITION_SIZE := 8
const MIN_ROOM_SIZE := 4
const ROOM_PADDING := 2
const SPLIT_DEPTH := 4

class Branch:
    var position: Vector2i
    var size: Vector2i
    var left: Branch
    var right: Branch
    var room: Rect2i
    var room_id: int = -1

    func _init(pos: Vector2i, sz: Vector2i) -> void:
        position = pos; size = sz

    func is_leaf() -> bool:
        return left == null and right == null

    func get_center() -> Vector2i:
        if room != Rect2i():
            return room.position + room.size / 2
        return position + size / 2

    func get_leaves() -> Array:
        if is_leaf(): return [self]
        var out := []
        if left:  out.append_array(left.get_leaves())
        if right: out.append_array(right.get_leaves())
        return out

var rng: RandomNumberGenerator

func generate(seed_value: int, map_size: Vector2i) -> Dictionary:
    rng = RandomNumberGenerator.new()
    rng.seed = seed_value

    var root := Branch.new(Vector2i.ZERO, map_size)
    _split_branch(root, SPLIT_DEPTH)
    _generate_rooms(root)

    var floor_tiles: Array[Vector2i] = []
    var corridor_tiles: Array[Vector2i] = []
    var rooms: Array = []    # Array of Dictionaries

    _collect_rooms(root, rooms, floor_tiles)
    _connect_rooms(root, corridor_tiles)

    return {
        "rooms": rooms,
        "floor_tiles": floor_tiles,
        "corridor_tiles": corridor_tiles,
        "map_size": map_size
    }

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

func _generate_rooms(branch: Branch) -> void:
    var _room_id_counter := 0
    for leaf in branch.get_leaves():
        var max_w := leaf.size.x - ROOM_PADDING * 2
        var max_h := leaf.size.y - ROOM_PADDING * 2
        if max_w < MIN_ROOM_SIZE or max_h < MIN_ROOM_SIZE:
            continue
        var w := rng.randi_range(MIN_ROOM_SIZE, max_w)
        var h := rng.randi_range(MIN_ROOM_SIZE, max_h)
        var x := leaf.position.x + rng.randi_range(ROOM_PADDING, maxi(ROOM_PADDING, leaf.size.x - w - ROOM_PADDING))
        var y := leaf.position.y + rng.randi_range(ROOM_PADDING, maxi(ROOM_PADDING, leaf.size.y - h - ROOM_PADDING))
        leaf.room = Rect2i(x, y, w, h)
        leaf.room_id = _room_id_counter
        _room_id_counter += 1

func _carve_corridor(from: Vector2i, to: Vector2i, out: Array) -> void:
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
    if branch.left and branch.right:
        _carve_corridor(branch.left.get_center(), branch.right.get_center(), corridors)
```

### Enemy Archetype Examples

```gdscript
# data/enemies/orc_warrior.tres — Archetype: Aggressor
# enemy_name = "Orc Warrior"
# max_hp = 45
# intent_cycle = [
#   {"type": "attack", "value": 10},
#   {"type": "multi_attack", "hits": 2, "value": 5},
#   {"type": "attack", "value": 10}
# ]
# phases = []

# data/enemies/shield_guard.tres — Archetype: Defender
# enemy_name = "Shield Guard"
# max_hp = 55
# intent_cycle = [
#   {"type": "block", "value": 10},
#   {"type": "attack_and_block", "value": 6, "block_value": 6},
#   {"type": "block", "value": 10}
# ]
# phases = []

# data/enemies/dungeon_boss.tres — 2-Phase Boss
# enemy_name = "Dungeon Overlord"
# max_hp = 120
# intent_cycle = []  # unused; phases array drives the boss
# phases = [
#   { "cycle": [{"type":"attack","value":12}, {"type":"strength_buff","value":3},
#               {"type":"attack","value":12}],
#     "hp_threshold": 0.5 },
#   { "cycle": [{"type":"multi_attack","hits":3,"value":8}, {"type":"attack_and_block","value":10,"block_value":8},
#               {"type":"multi_attack","hits":3,"value":8}],
#     "hp_threshold": 0.0 }
# ]
```

---

## State of the Art

| Old Approach | Current Approach | When Changed | Impact |
|--------------|------------------|--------------|--------|
| TileMap with layers | Separate TileMapLayer nodes per visual layer | Godot 4.3 | TileMap deprecated; TileMapLayer has separate z-index and can be toggled independently |
| tile_set_modulate() for per-tile color | Separate overlay TileMapLayer (erase to reveal) | Godot 4.5 | `tile_set_modulate()` removed; two-node approach is now the standard fog-of-war pattern |
| randf() global unseeded | RandomNumberGenerator with explicit .seed | All Godot 4 | CLAUDE.md constraint; `Array.shuffle()` also uses global RNG — must use Fisher-Yates with seeded rng |

**Deprecated/outdated:**
- `TileMap` node: deprecated in Godot 4.3, use `TileMapLayer`.
- `tile_set_modulate()`: removed in Godot 4.5. Do not rely on per-tile color manipulation.

---

## Assumptions Log

| # | Claim | Section | Risk if Wrong |
|---|-------|---------|---------------|
| A1 | GameState.pending_enemy field does not already exist in Phase 2 output | Patterns §9 | Field already exists → no change needed; field absent → must be added in Wave 0 |
| A2 | The existing test_tileset.tres (empty) will be replaced/extended with programmer-art tiles in Phase 3 | Standard Stack | If TileSet already has specific source IDs, atlas coord constants in BSP renderer must match |
| A3 | CombatScene currently restarts itself after combat ends (reload_current_scene) | Combat integration | If GameState.transition_to(DUNGEON) is used instead, the DungeonScene reload pattern changes |
| A4 | `multi_attack` intent format uses `{"type": "multi_attack", "hits": N, "value": dmg_per_hit}` | Pattern §8 | If "value" is interpreted as total damage, the multiply logic in _execute_enemy_turn changes |

---

## Open Questions

1. **Does combat_scene.gd return to DungeonScene or reload itself?**
   - What we know: Phase 2 `_on_restart_timer_timeout()` calls `get_tree().reload_current_scene()` — which reloads CombatScene, not DungeonScene.
   - What's unclear: Phase 3 must return to DungeonScene after combat, not reload combat. The reload behavior needs to change to `GameState.transition_to(Phase.DUNGEON, dungeon_path)`.
   - Recommendation: Wave 0 or Plan 1 modifies `_on_restart_timer_timeout()` in combat_scene.gd to transition back to DungeonScene on victory, and to a death screen (or DungeonScene for now) on defeat.

2. **RayCast2D vs. Coordinate-based wall check for player movement**
   - What we know: kidscancode recipe uses RayCast2D + Area2D player. This requires collision shapes on wall tiles in the TileSet.
   - What's unclear: Whether the existing test_tileset.tres will have collision shapes on wall tiles.
   - Recommendation: Define wall tile collision shape in TileSet during dungeon tileset setup (Wave 0 / Plan 1). RayCast2D approach is simpler and more explicit than physics-only collision.

3. **Room-cell-to-room-id lookup structure**
   - What we know: After BSP generation, `room_cell_map: Dictionary` maps Vector2i → room_id. Built during `_render_dungeon()`.
   - What's unclear: Memory cost for a 60×60 map is 3600 potential entries; Dictionary overhead is acceptable.
   - Recommendation: Build `room_cell_map` during render by iterating each room's Rect2i. This is a one-time cost.

---

## Environment Availability

| Dependency | Required By | Available | Version | Fallback |
|------------|------------|-----------|---------|----------|
| Godot engine | All phase work | ✓ | 4.6.2 stable | — |
| GUT addon | Unit testing | ✓ | v9.x (Phase 1 installed) | — |
| TileMapLayer | Dungeon rendering | ✓ | Built-in Godot 4.3+ | — |
| Existing TileSet | Dungeon tiles | Partial | test_tileset.tres exists but is empty | Must populate with wall/floor tiles in Wave 0 |
| Camera2D | Player follow | ✓ | Built-in | — |
| RayCast2D | Wall detection | ✓ | Built-in | — |

**Missing dependencies with no fallback:** None — all engine features are available in Godot 4.6.2.

**Missing dependencies with fallback:**
- `test_tileset.tres` is empty — needs at least wall and floor tiles added before set_cell() will produce visible output. This is a Wave 0 task.

---

## Validation Architecture

### Test Framework

| Property | Value |
|----------|-------|
| Framework | GUT v9.x (Godot 4) |
| Config file | `.gutconfig` — `dirs: ["res://test/unit/"]` |
| Quick run command | `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://test/unit/ -gprefix=test_ -gexit` |
| Full suite command | `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://test/unit/ -gprefix=test_ -gexit` |

### Phase Requirements → Test Map

| Req ID | Behavior | Test Type | Automated Command | File Exists? |
|--------|----------|-----------|-------------------|-------------|
| DUNG-01 | BSPGenerator produces connected rooms, none smaller than 4x4 | unit | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_bsp_generator.gd -gexit` | ❌ Wave 0 |
| DUNG-01 | No isolated rooms (all rooms reachable via corridors) | unit | same | ❌ Wave 0 |
| DUNG-02 | Different seeds per floor produce different layouts | unit | same | ❌ Wave 0 |
| COMB-08 | 5+ EnemyData .tres files load without error | unit | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_enemy_data_phases.gd -gexit` | ❌ Wave 0 |
| COMB-09 | EnemyData phases field: backward-compatible (empty = regular enemy) | unit | same | ❌ Wave 0 |
| COMB-09 | Phase transition fires once at threshold; telegraph intent injected | unit | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_combat_new_intents.gd -gexit` | ❌ Wave 0 |
| COMB-08 | New intent types (vulnerability, strength_buff, multi_attack, attack_and_block) apply correctly | unit | same | ❌ Wave 0 |
| DUNG-03/04 | Fog reveal logic (not UI) — cells within REVEAL_RADIUS erase from fog layer | unit | `godot --headless -s addons/gut/gut_cmdln.gd -gtest=res://test/unit/test_bsp_generator.gd -gexit` | ❌ Wave 0 |
| DUNG-06 | Player tile movement (movement blocked by walls) | manual | Player enters dungeon scene, verifies WASD moves one tile, walls block | manual only |
| UI-03 | Camera follows player, floor indicator updates | manual | Visual inspection in running game | manual only |

### Sampling Rate

- **Per task commit:** `godot --headless -s addons/gut/gut_cmdln.gd -gdir=res://test/unit/ -gprefix=test_ -gexit`
- **Per wave merge:** Full suite (same command)
- **Phase gate:** Full suite green before `/gsd-verify-work`

### Wave 0 Gaps

- [ ] `test/unit/test_bsp_generator.gd` — covers DUNG-01, DUNG-02 (connectivity, min room size, seed determinism, room count range)
- [ ] `test/unit/test_enemy_data_phases.gd` — covers COMB-08 (5 enemy files load), COMB-09 (phases field backward compat)
- [ ] `test/unit/test_combat_new_intents.gd` — covers COMB-08 (4 new intent types), COMB-09 (phase transition logic)
- [ ] Populate `data/tilesets/dungeon_tileset.tres` — wall + floor tiles (programmer art) — required before any set_cell() test works

---

## Security Domain

> security_enforcement not explicitly set in config.json — treating as enabled.

### Applicable ASVS Categories

| ASVS Category | Applies | Standard Control |
|---------------|---------|-----------------|
| V2 Authentication | no | not applicable — offline single-player game |
| V3 Session Management | no | not applicable |
| V4 Access Control | no | not applicable |
| V5 Input Validation | yes (limited) | Enemy intent Dictionary access uses `.get(key, default)` — already applied in Phase 2 |
| V6 Cryptography | no | not applicable |

### Known Threat Patterns for Godot 4 GDScript

| Pattern | STRIDE | Standard Mitigation |
|---------|--------|---------------------|
| Malformed EnemyData .tres (missing intent fields) | Tampering | `.get(key, fallback)` on all Dictionary access; existing pattern from Phase 2 |
| Invalid dungeon seed (0 or negative) | Tampering | `rng.seed = max(1, dungeon_seed + floor)` — never pass 0 to RNG |
| Freed node signal fire (timer after scene change) | Denial of service | `if not is_instance_valid(self): return` guard — Phase 2 pattern, carry forward |
| Room entry infinite loop (re-enter same room) | Denial of service | `_last_entered_room_id` deduplication — Pitfall 3 mitigation |

---

## Project Constraints (from CLAUDE.md)

| Directive | Applies To | Status |
|-----------|------------|--------|
| GDScript only — no C# | All new files | Must comply |
| TileMapLayer — never TileMap | Dungeon rendering | Must comply |
| Resource for data, Scene for view | EnemyData (.tres), DungeonScene (.tscn) | Must comply |
| Three (six) autoloads only — no logic in autoloads | GameState.pending_enemy is data, not logic | Compliant |
| Do Not Over-Engineer Enemy AI — no behavior tree | Enemy intent = Array in .tres, choose via index | Compliant |
| Do Not Use Godot's Built-In Random Without Seeding | BSPGenerator uses seeded RNG | Must comply |
| Do Not Use await on Long-Lived Signals in Freed Nodes | DungeonScene timers use create_timer().connect() | Must comply |
| Scope v1: 1 class, 20–30 cards, 3 floors | Phase 3 adds 5+ enemy types; no new classes | Compliant |

---

## Sources

### Primary (HIGH confidence)
- [Godot docs — TileMapLayer class reference](https://docs.godotengine.org/en/stable/classes/class_tilemaplayer.html) — set_cell(), get_used_cells(), coordinate conversion API
- [Godot docs — Camera2D class reference](https://docs.godotengine.org/en/stable/classes/class_camera2d.html) — position_smoothing, limits API
- [slashskill.com — BSP dungeon generation in Godot 4](https://www.slashskill.com/procedural-dungeon-generation-in-godot-4-bsp-trees-rooms-and-corridors/) — Full GDScript algorithm, TileMapLayer rendering
- Existing codebase: `scripts/autoloads/Events.gd`, `scripts/autoloads/GameState.gd`, `scripts/autoloads/RunData.gd`, `scenes/combat/combat_scene.gd`, `scripts/combat_logic.gd`, `scripts/resources/enemy_data.gd` — verified Phase 2 outputs

### Secondary (MEDIUM confidence)
- [kidscancode.org — Grid-based movement in Godot 4](https://kidscancode.org/godot_recipes/4.x/2d/grid_movement/index.html) — Area2D + RayCast2D tile movement pattern
- [Godot Forum — Fog of war on top-down tile movement](https://forum.godotengine.org/t/2d-fog-of-war-on-a-top-down-tile-movement/44447) — two-layer fog approach, erase_cell() pattern
- [Godot Forum — Detecting tiles from TileMapLayer](https://forum.godotengine.org/t/detecting-characterbody2d-entering-specific-tiles-in-a-tilemap/87779) — local_to_map() + get_cell_tile_data() room detection pattern
- [GitHub — godot-proposals #6947](https://github.com/godotengine/godot-proposals/issues/6947) — per-tile modulate removed; confirms two-node fog approach

### Tertiary (LOW confidence)
- [abitawake.com — BSP tree dungeon generation](https://abitawake.com/news/articles/procedural-generation-with-godot-create-dungeons-using-a-bsp-tree) — supplementary pattern reference; lacks seeded RNG

---

## Metadata

**Confidence breakdown:**
- BSP algorithm: HIGH — verified against official slashskill tutorial with full code; algorithm is structural (connectivity guaranteed)
- TileMapLayer API: HIGH — verified against official Godot 4 docs; set_cell() signature confirmed
- Fog of war (two-node): HIGH — proposal #6947 confirms per-tile modulate removal; two-node is the current standard
- Tile-based movement: HIGH — kidscancode recipe is authoritative; RayCast2D pattern is well-established
- Camera2D following: HIGH — reparenting pattern verified in official docs
- Multi-phase boss: HIGH — extends existing Phase 2 FSM pattern; no new architectural concepts
- New intent types: HIGH — additive match cases; extend existing combat_logic.gd pattern
- Room detection (polling): MEDIUM — local_to_map() pattern verified; specific polling interval not benchmarked
- Enemy archetype values (HP, damage): ASSUMED — balance values in .tres files are planner's discretion

**Research date:** 2026-05-18
**Valid until:** 2026-06-18 (stable Godot 4 APIs; BSP algorithm is timeless)
