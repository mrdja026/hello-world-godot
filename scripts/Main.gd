extends Node2D

const GRID_SIZE := Vector2i(64, 64)
const CELL_SIZE := 64
const MIN_TREES := 320
const MIN_ROCKS := 90
const MIN_TURTLES := 12
const TURTLE_SPAWN_STEP_INTERVAL := 3
const TURTLE_SPAWN_CHANCE := 0.4
const TURTLE_SPAWN_MIN_DISTANCE := 5.0
const TURTLE_SPAWN_MAX_ATTEMPTS := 200
const TURTLE_DEBUG_BOOST_STEPS := 5
const TURTLE_DEBUG_BOOST_CHANCE := 1.0

const PlayerScene := preload("res://scenes/Player.tscn")
const TreeScene := preload("res://scenes/Tree.tscn")
const TreeScript := preload("res://scripts/Tree.gd")
const RockScene := preload("res://scenes/Rock.tscn")
const TurtleScene := preload("res://scenes/Turtle.tscn")
const DuelScene := preload("res://scenes/Duel.tscn")
const TurtleScript := preload("res://scripts/Turtle.gd")
const WorldEventAdapterClass := preload("res://scripts/util/WorldEventAdapter.gd")
const WorldEventsClass := preload("res://scripts/events/WorldEvents.gd")

const DEBUG_SYMBOL_EMPTY := "."
const DEBUG_SYMBOL_PLAYER := "P"
const DEBUG_SYMBOL_TREE := "T"
const DEBUG_SYMBOL_ROCK := "H"
const DEBUG_SYMBOL_TURTLE := "U"

@onready var world_root: Node2D = get_node("World")
@onready var grass_shader = get_node("World/GrassShader")
@onready var grid_overlay: Node2D = get_node("World/GridOverlay")
@onready var reset_button: Button = get_node("UI/Root/ResetButton")
@onready var transition_overlay: ColorRect = get_node("UI/Root/TransitionOverlay")

var occupancy: Dictionary = {}
var player_instance: Player
var player_cell := Vector2i.ZERO
var rng := RandomNumberGenerator.new()
var turtle_instances: Array = []
var is_in_duel := false
var current_duel: Node = null
var pending_duel_cell: Vector2i = Vector2i.ZERO
var successful_move_count := 0
var debug_spawn_boost_attempts := 0
var event_adapter

func _ready() -> void:
    rng.randomize()
    _ensure_input_actions()
    reset_button.pressed.connect(_on_reset_pressed)
    reset_button.focus_mode = Control.FOCUS_NONE
    reset_button.focus_entered.connect(func() -> void:
        reset_button.release_focus()
    )
    if grass_shader:
        grass_shader.z_index = -20
        grass_shader.z_as_relative = false
    if grid_overlay:
        grid_overlay.z_index = -10
        grid_overlay.z_as_relative = false
    if transition_overlay:
        transition_overlay.visible = false
        transition_overlay.modulate = Color(1, 1, 1, 0)
    event_adapter = WorldEventAdapterClass.new()
    add_child(event_adapter)
    if OS.is_debug_build():
        var bus := get_node_or_null(^"/root/WorldEvents")
        if bus and bus is WorldEventsClass:
            bus.enable_debug_logging()
    print("Main ready: generating initial world")
    _generate_world()

func _publish_agent_spawned(agent: Node, cell: Vector2i, kind: String) -> void:
    if event_adapter:
        event_adapter.publish_agent_spawned(agent, cell, kind)

func _publish_agent_removed(agent: Node, cell: Vector2i) -> void:
    if event_adapter:
        event_adapter.publish_agent_removed(agent, cell)

func _publish_movement_completed(agent: Node, from_cell: Vector2i, to_cell: Vector2i, travel_mode: String) -> void:
    if event_adapter:
        event_adapter.publish_movement_completed(agent, from_cell, to_cell, travel_mode)

func _publish_spawn_attempt(kind: String, origin: String, success: bool, cell: Vector2i) -> void:
    if event_adapter:
        event_adapter.publish_spawn_attempted(kind, origin, success, cell)

func _publish_encounter_requested(player: Node, turtle: Node, distance: float) -> void:
    if event_adapter:
        event_adapter.publish_encounter_requested(player, turtle, distance)

func _publish_encounter_resolved(result: String, turtle_cell: Vector2i) -> void:
    if event_adapter:
        event_adapter.publish_encounter_resolved(result, turtle_cell)

func _publish_movement_blocked(agent: Node, at_cell: Vector2i, attempted_dir: Vector2i, reason: String) -> void:
    if event_adapter:
        event_adapter.publish_movement_blocked(agent, at_cell, attempted_dir, reason)

func _ensure_input_actions() -> void:
    _ensure_action_key("move_up", Key.KEY_W)
    _ensure_action_key("move_up", Key.KEY_UP)
    _ensure_action_key("move_down", Key.KEY_S)
    _ensure_action_key("move_down", Key.KEY_DOWN)
    _ensure_action_key("move_left", Key.KEY_A)
    _ensure_action_key("move_left", Key.KEY_LEFT)
    _ensure_action_key("move_right", Key.KEY_D)
    _ensure_action_key("move_right", Key.KEY_RIGHT)
    _ensure_action_key("jump", Key.KEY_SPACE)
    _ensure_action_key("debug_dump", Key.KEY_F3)
    _ensure_action_key("debug_spawn_boost", Key.KEY_F4)

func _ensure_action_key(action_name: StringName, keycode: Key) -> void:
    if not InputMap.has_action(action_name):
        InputMap.add_action(action_name)
    for event in InputMap.action_get_events(action_name):
        if event is InputEventKey and event.keycode == keycode:
            return
    var event := InputEventKey.new()
    event.keycode = keycode
    event.physical_keycode = keycode
    InputMap.action_add_event(action_name, event)

func _generate_world() -> void:
    for turtle in turtle_instances:
        if is_instance_valid(turtle):
            if turtle.has_method("get_grid_position"):
                var cell: Vector2i = turtle.call("get_grid_position")
                _publish_agent_removed(turtle, cell)
            turtle.queue_free()
    turtle_instances.clear()
    _clear_world()
    occupancy.clear()
    successful_move_count = 0
    debug_spawn_boost_attempts = 0
    print("World cleared")
    if grass_shader and grass_shader.has_method("configure"):
        grass_shader.call("configure", GRID_SIZE, CELL_SIZE)
    if grid_overlay:
        grid_overlay.call("configure", GRID_SIZE, CELL_SIZE)
    var start_cell := Vector2i(GRID_SIZE.x / 2, GRID_SIZE.y / 2)
    var instance := PlayerScene.instantiate()
    if instance is Player:
        player_instance = instance
    else:
        push_error("PlayerScene did not instantiate a Player: %s" % [instance])
        player_instance = null
    if player_instance:
        world_root.add_child(player_instance)
        _place_player(start_cell)
        print("Player placed at:", start_cell)
        player_instance.request_move.connect(_on_player_request_move)
    _populate_obstacles(TreeScene, MIN_TREES)
    _populate_obstacles(RockScene, MIN_ROCKS)
    _spawn_turtles(MIN_TURTLES)
    print("World populated: occupancy entries =", occupancy.size())
    _debug_dump_world("after_generate")

func _clear_world() -> void:
    for child in world_root.get_children():
        if (grass_shader and child == grass_shader) or (grid_overlay and child == grid_overlay):
            continue
        child.queue_free()

func _place_player(cell: Vector2i) -> void:
    player_cell = cell
    occupancy[cell] = player_instance
    player_instance.set_grid_position(cell, CELL_SIZE, Player.TRAVEL_TELEPORT)
    _publish_agent_spawned(player_instance, cell, "player")

func _populate_obstacles(packed_scene: PackedScene, count: int) -> void:
    for i in range(count):
        var instance: Node2D = packed_scene.instantiate()
        var cell := _random_empty_cell()
        world_root.add_child(instance)
        occupancy[cell] = instance
        if instance.has_method("set_grid_position"):
            instance.call("set_grid_position", cell, CELL_SIZE)
        print("Placed obstacle at:", cell, "from scene:", packed_scene.resource_path)
        var kind := "obstacle"
        if instance.get_script() == TreeScript:
            kind = "tree"
        elif instance is Rock:
            kind = "rock"
        _publish_agent_spawned(instance, cell, kind)

func _random_empty_cell() -> Vector2i:
    while true:
        var cell := Vector2i(rng.randi_range(0, GRID_SIZE.x - 1), rng.randi_range(0, GRID_SIZE.y - 1))
        if not occupancy.has(cell):
            return cell
    return Vector2i.ZERO

func _in_bounds(cell: Vector2i) -> bool:
    return cell.x >= 0 and cell.y >= 0 and cell.x < GRID_SIZE.x and cell.y < GRID_SIZE.y

func _move_player_to(cell: Vector2i, travel_type: String = Player.TRAVEL_STEP) -> void:
    occupancy.erase(player_cell)
    player_cell = cell
    occupancy[cell] = player_instance
    player_instance.set_grid_position(cell, CELL_SIZE, travel_type)
    _check_for_duel()
    if not is_in_duel:
        _handle_post_move_spawn(travel_type)

func _attempt_step(direction: Vector2i) -> void:
    if direction == Vector2i.ZERO:
        return
    var target := player_cell + direction
    if not _in_bounds(target):
        _publish_movement_blocked(player_instance, player_cell, direction, "out_of_bounds")
        return
    if occupancy.has(target):
        _publish_movement_blocked(player_instance, player_cell, direction, "occupied")
        return
    _move_player_to(target, Player.TRAVEL_STEP)

func _attempt_jump(direction: Vector2i) -> void:
    if direction == Vector2i.ZERO:
        return
    var hurdle := player_cell + direction
    if not _in_bounds(hurdle):
        _publish_movement_blocked(player_instance, player_cell, direction, "jump_out_of_bounds")
        return
    if not occupancy.has(hurdle):
        _attempt_step(direction)
        return
    var obstacle: Node = occupancy[hurdle]
    if obstacle.get_script() == TreeScript:
        _publish_movement_blocked(player_instance, player_cell, direction, "tree_block")
        return
    if obstacle is Rock:
        var landing := hurdle + direction
        if not _in_bounds(landing):
            _publish_movement_blocked(player_instance, player_cell, direction, "landing_out_of_bounds")
            return
        if occupancy.has(landing):
            _publish_movement_blocked(player_instance, player_cell, direction, "landing_occupied")
            return
        _move_player_to(landing, Player.TRAVEL_JUMP)

func _on_player_request_move(direction: Vector2i, wants_jump: bool) -> void:
    if is_in_duel:
        return
    if wants_jump:
        _attempt_jump(direction)
    else:
        _attempt_step(direction)

func _on_reset_pressed() -> void:
    print("Reset triggered. jump_pressed=", Input.is_action_pressed("jump"), " ui_accept_pressed=", Input.is_action_pressed("ui_accept"))
    _debug_dump_world("before_reset", true)
    _generate_world()

func _input(event: InputEvent) -> void:
    if event.is_action_pressed("debug_dump"):
        _debug_dump_world("manual_debug_hotkey", true)
    elif event.is_action_pressed("debug_spawn_boost"):
        debug_spawn_boost_attempts = TURTLE_DEBUG_BOOST_STEPS
        print("Debug turtle spawn boost activated for", debug_spawn_boost_attempts, "spawn attempts.")

func _cell_descriptor(cell: Vector2i) -> String:
    if not occupancy.has(cell):
        return "empty"
    var occupant: Node = occupancy[cell]
    if occupant == player_instance:
        return "player"
    if occupant.get_script() == TreeScript:
        return "tree"
    if occupant is Rock:
        return "rock"
    if occupant.get_script() == TurtleScript:
        return "turtle"
    return occupant.get_class()

func _cell_symbol(cell: Vector2i) -> String:
    var descriptor := _cell_descriptor(cell)
    match descriptor:
        "player":
            return DEBUG_SYMBOL_PLAYER
        "tree":
            return DEBUG_SYMBOL_TREE
        "rock":
            return DEBUG_SYMBOL_ROCK
        "turtle":
            return DEBUG_SYMBOL_TURTLE
        _:
            return DEBUG_SYMBOL_EMPTY

func _debug_dump_world(tag: String, include_full_grid: bool = false) -> void:
    print("=== DEBUG SNAPSHOT:", tag, "===")
    print("Player cell:", player_cell)
    print("Occupancy entries:", occupancy.size())
    var tree_total := 0
    var rock_total := 0
    var turtle_total := 0
    for entry in occupancy.values():
        if entry == player_instance:
            continue
        if entry.get_script() == TreeScript:
            tree_total += 1
        elif entry is Rock:
            rock_total += 1
        elif entry.get_script() == TurtleScript:
            turtle_total += 1
    print("Tree obstacles:", tree_total, "Hills:", rock_total, "Turtles:", turtle_total)
    print("Occupied cells detail:")
    var cells := occupancy.keys()
    cells.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
        if a.y == b.y:
            return a.x < b.x
        return a.y < b.y
    )
    for cell in cells:
        print("  ", cell, "->", _cell_descriptor(cell))
    if include_full_grid:
        print("Full grid (. empty, P player, T tree, H hill, U turtle)")
        for y in range(GRID_SIZE.y):
            var row := ""
            for x in range(GRID_SIZE.x):
                row += _cell_symbol(Vector2i(x, y))
            print(row)

func _handle_post_move_spawn(travel_type: String) -> void:
    if travel_type == Player.TRAVEL_TELEPORT:
        return
    successful_move_count += 1
    if successful_move_count % TURTLE_SPAWN_STEP_INTERVAL != 0:
        return
    var spawn_chance: float = TURTLE_SPAWN_CHANCE
    var using_debug_boost := false
    if debug_spawn_boost_attempts > 0:
        spawn_chance = TURTLE_DEBUG_BOOST_CHANCE
        using_debug_boost = true
    var should_spawn := rng.randf() <= spawn_chance
    var chosen_cell := Vector2i(-1, -1)
    var spawn_success := false
    if not should_spawn:
        if using_debug_boost:
            debug_spawn_boost_attempts = max(debug_spawn_boost_attempts - 1, 0)
        _publish_spawn_attempt("turtle", "player_move", false, chosen_cell)
        return
    var spawn_cell := _find_valid_turtle_spawn_cell()
    chosen_cell = spawn_cell
    if spawn_cell != Vector2i(-1, -1):
        spawn_success = _spawn_turtle_at(spawn_cell, false)
    if using_debug_boost:
        debug_spawn_boost_attempts = max(debug_spawn_boost_attempts - 1, 0)
    _publish_spawn_attempt("turtle", "player_move", spawn_success, chosen_cell)

func _find_valid_turtle_spawn_cell() -> Vector2i:
    if occupancy.size() >= GRID_SIZE.x * GRID_SIZE.y:
        return Vector2i(-1, -1)
    var attempts := 0
    while attempts < TURTLE_SPAWN_MAX_ATTEMPTS:
        attempts += 1
        var cell := _random_empty_cell()
        if _can_spawn_turtle_at(cell):
            return cell
    return Vector2i(-1, -1)

func _can_spawn_turtle_at(cell: Vector2i) -> bool:
    if player_cell.distance_to(cell) < TURTLE_SPAWN_MIN_DISTANCE:
        return false
    for turtle in turtle_instances:
        if not is_instance_valid(turtle):
            continue
        if turtle.has_method("get_grid_position"):
            var turtle_cell: Vector2i = turtle.call("get_grid_position")
            if turtle_cell.distance_to(cell) < TURTLE_SPAWN_MIN_DISTANCE:
                return false
    return true

func _spawn_turtle_at(cell: Vector2i, instant: bool) -> bool:
    if not _in_bounds(cell):
        return false
    if occupancy.has(cell):
        return false
    var turtle := TurtleScene.instantiate()
    if turtle.has_method("set_grid_position"):
        turtle.call("set_grid_position", cell, CELL_SIZE, instant)
    world_root.add_child(turtle)
    occupancy[cell] = turtle
    _register_turtle(turtle)
    _publish_agent_spawned(turtle, cell, "turtle")
    print("Spawned turtle at:", cell)
    return true

func _register_turtle(turtle: Node) -> void:
    if not (turtle is Turtle):
        return
    var turtle_agent: Turtle = turtle
    if turtle_instances.has(turtle_agent):
        return
    turtle_instances.append(turtle_agent)
    var wander_callable := Callable(self, "_on_turtle_wander_requested").bind(turtle_agent)
    turtle_agent.wander_requested.connect(wander_callable)
    turtle_agent.start_wandering()

func _on_turtle_wander_requested(turtle: Turtle) -> void:
    if not is_instance_valid(turtle):
        return
    if turtle not in turtle_instances:
        return
    if is_in_duel:
        return
    var start_cell := turtle.get_grid_position()
    if not occupancy.has(start_cell):
        occupancy[start_cell] = turtle
    var directions := [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
    for i in range(directions.size() - 1, 0, -1):
        var swap_index := rng.randi_range(0, i)
        var temp: Vector2i = directions[i]
        directions[i] = directions[swap_index]
        directions[swap_index] = temp
    for direction in directions:
        if _attempt_move_turtle(turtle, start_cell, direction):
            return

func _attempt_move_turtle(turtle: Turtle, start_cell: Vector2i, direction: Vector2i) -> bool:
    var target := start_cell + direction
    if not _in_bounds(target):
        _publish_movement_blocked(turtle, start_cell, direction, "out_of_bounds")
        return false
    if not occupancy.has(target):
        _relocate_turtle(turtle, start_cell, target, false)
        _publish_movement_completed(turtle, start_cell, target, Player.TRAVEL_STEP)
        return true
    var obstacle: Node = occupancy[target]
    if not is_instance_valid(obstacle):
        occupancy.erase(target)
        _relocate_turtle(turtle, start_cell, target, false)
        _publish_movement_completed(turtle, start_cell, target, Player.TRAVEL_STEP)
        return true
    if obstacle == turtle:
        _publish_movement_blocked(turtle, start_cell, direction, "self_collision")
        return false
    if obstacle == player_instance:
        _publish_movement_blocked(turtle, start_cell, direction, "player_block")
        return false
    if obstacle.get_script() == TreeScript:
        _publish_movement_blocked(turtle, start_cell, direction, "tree_block")
        return false
    if obstacle is Rock:
        var landing := target + direction
        if not _in_bounds(landing):
            _publish_movement_blocked(turtle, start_cell, direction, "jump_out_of_bounds")
            return false
        if occupancy.has(landing):
            _publish_movement_blocked(turtle, start_cell, direction, "landing_blocked")
            return false
        _relocate_turtle(turtle, start_cell, landing, true)
        _publish_movement_completed(turtle, start_cell, landing, Player.TRAVEL_JUMP)
        return true
    _publish_movement_blocked(turtle, start_cell, direction, "blocked")
    return false

func _relocate_turtle(turtle: Turtle, from_cell: Vector2i, to_cell: Vector2i, jumped: bool) -> void:
    occupancy.erase(from_cell)
    occupancy[to_cell] = turtle
    turtle.set_grid_position(to_cell, CELL_SIZE, false)
    _check_for_duel()

func _spawn_turtles(count: int) -> void:
    for i in range(count):
        if occupancy.size() >= GRID_SIZE.x * GRID_SIZE.y:
            return
        var cell := _random_empty_cell()
        _spawn_turtle_at(cell, true)

func _check_for_duel() -> void:
    if is_in_duel:
        return
    for turtle in turtle_instances:
        if not is_instance_valid(turtle):
            continue
        if turtle.has_method("get_grid_position"):
            var cell: Vector2i = turtle.call("get_grid_position")
            var distance := player_cell.distance_to(cell)
            if distance <= 2.0:
                _publish_encounter_requested(player_instance, turtle, distance)
                _start_duel(turtle)
                return

func _start_duel(turtle: Node) -> void:
    if is_in_duel:
        return
    is_in_duel = true
    if turtle.has_method("get_grid_position"):
        pending_duel_cell = turtle.call("get_grid_position")
    else:
        pending_duel_cell = player_cell
    occupancy.erase(pending_duel_cell)
    _publish_agent_removed(turtle, pending_duel_cell)
    turtle_instances.erase(turtle)
    if is_instance_valid(turtle):
        turtle.queue_free()
    reset_button.disabled = true
    call_deferred("_run_duel_sequence")

func _run_duel_sequence() -> void:
    await _fade_overlay(1.0, 0.6)
    world_root.visible = false
    current_duel = DuelScene.instantiate()
    add_child(current_duel)
    var duel_result := "victory"
    if current_duel and current_duel.has_method("start_duel"):
        await _fade_overlay(0.0, 0.6)
        duel_result = await current_duel.call("start_duel")
    else:
        push_error("Duel scene is missing a start_duel() method.")
        await _fade_overlay(0.0, 0.2)
    await _fade_overlay(1.0, 0.6)
    if is_instance_valid(current_duel):
        current_duel.queue_free()
    current_duel = null
    world_root.visible = true
    if duel_result == "defeat":
        _respawn_turtle_at(pending_duel_cell)
    _publish_encounter_resolved(duel_result, pending_duel_cell)
    pending_duel_cell = Vector2i.ZERO
    reset_button.disabled = false
    await _fade_overlay(0.0, 0.6)
    is_in_duel = false

func _fade_overlay(target_alpha: float, duration: float) -> void:
    if not transition_overlay:
        return
    transition_overlay.visible = true
    var tween := create_tween()
    tween.tween_property(transition_overlay, "modulate:a", target_alpha, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    await tween.finished
    if is_zero_approx(target_alpha):
        transition_overlay.visible = false

func _respawn_turtle_at(cell: Vector2i) -> void:
    if not _in_bounds(cell):
        return
    if occupancy.has(cell):
        return
    _spawn_turtle_at(cell, true)

