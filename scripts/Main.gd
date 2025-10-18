extends Node2D

const GRID_SIZE := Vector2i(64, 64)
const CELL_SIZE := 64
const MIN_TREES := 80
const MIN_ROCKS := 18

const PlayerScene := preload("res://scenes/Player.tscn")
const TreeScene := preload("res://scenes/Tree.tscn")
const TreeScript := preload("res://scripts/Tree.gd")
const RockScene := preload("res://scenes/Rock.tscn")
const TurtleScene := preload("res://scenes/Turtle.tscn")

const DEBUG_SYMBOL_EMPTY := "."
const DEBUG_SYMBOL_PLAYER := "P"
const DEBUG_SYMBOL_TREE := "T"
const DEBUG_SYMBOL_ROCK := "R"
const TURTLE_OFFSET := Vector2i(1, -1)

@onready var world_root: Node2D = get_node("World")
@onready var grass_shader = get_node("World/GrassShader")
@onready var fog: ColorRect = get_node("Fog")
@onready var grid_overlay: Node2D = get_node("World/GridOverlay")
@onready var reset_button: Button = get_node("UI/Root/ResetButton")

var occupancy: Dictionary = {}
var player_instance: Player
var player_cell := Vector2i.ZERO
var rng := RandomNumberGenerator.new()
var turtle_instance: TurtleCompanion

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
    if fog:
        fog.z_index = 100
        fog.z_as_relative = false
    if grid_overlay:
        grid_overlay.z_index = -10
        grid_overlay.z_as_relative = false
    print("Main ready: generating initial world")
    _generate_world()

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
    if turtle_instance:
        turtle_instance.queue_free()
        turtle_instance = null
    _clear_world()
    occupancy.clear()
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
    turtle_instance = TurtleScene.instantiate() as TurtleCompanion
    world_root.add_child(turtle_instance)
    _place_turtle(player_cell, true)
    _populate_obstacles(TreeScene, MIN_TREES)
    _populate_obstacles(RockScene, MIN_ROCKS)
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

func _populate_obstacles(packed_scene: PackedScene, count: int) -> void:
    for i in range(count):
        var instance: Node2D = packed_scene.instantiate()
        var cell := _random_empty_cell()
        world_root.add_child(instance)
        occupancy[cell] = instance
        if instance.has_method("set_grid_position"):
            instance.call("set_grid_position", cell, CELL_SIZE)
        print("Placed obstacle at:", cell, "from scene:", packed_scene.resource_path)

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
    _place_turtle(player_cell)

func _attempt_step(direction: Vector2i) -> void:
    if direction == Vector2i.ZERO:
        return
    var target := player_cell + direction
    if not _in_bounds(target):
        return
    if occupancy.has(target):
        return
    _move_player_to(target, Player.TRAVEL_STEP)

func _attempt_jump(direction: Vector2i) -> void:
    if direction == Vector2i.ZERO:
        return
    var hurdle := player_cell + direction
    if not _in_bounds(hurdle):
        return
    if not occupancy.has(hurdle):
        _attempt_step(direction)
        return
    var obstacle: Node = occupancy[hurdle]
    if obstacle.get_script() == TreeScript:
        return
    if obstacle is Rock:
        var landing := hurdle + direction
        if not _in_bounds(landing):
            return
        if occupancy.has(landing):
            return
        _move_player_to(landing, Player.TRAVEL_JUMP)

func _on_player_request_move(direction: Vector2i, wants_jump: bool) -> void:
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
        _:
            return DEBUG_SYMBOL_EMPTY

func _debug_dump_world(tag: String, include_full_grid: bool = false) -> void:
    print("=== DEBUG SNAPSHOT:", tag, "===")
    print("Player cell:", player_cell)
    print("Occupancy entries:", occupancy.size())
    var tree_total := 0
    var rock_total := 0
    for entry in occupancy.values():
        if entry == player_instance:
            continue
        if entry.get_script() == TreeScript:
            tree_total += 1
        elif entry is Rock:
            rock_total += 1
    print("Tree obstacles:", tree_total, "Rock obstacles:", rock_total)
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
        print("Full grid (. empty, P player, T tree, R rock)")
        for y in range(GRID_SIZE.y):
            var row := ""
            for x in range(GRID_SIZE.x):
                row += _cell_symbol(Vector2i(x, y))
            print(row)

func _process(_delta: float) -> void:
    if not fog or fog.material == null or player_instance == null:
        return
    if fog.material is ShaderMaterial:
        var shader_material := fog.material as ShaderMaterial
        var canvas_xform: Transform2D = fog.get_global_transform_with_canvas()
        var screen_position: Vector2 = canvas_xform.affine_inverse() * player_instance.global_position
        shader_material.set_shader_parameter("player_pos", screen_position)

func _place_turtle(player_cell_position: Vector2i, instant: bool = false) -> void:
    if not turtle_instance:
        return
    var target_cell := player_cell_position + TURTLE_OFFSET
    target_cell.x = clamp(target_cell.x, 0, GRID_SIZE.x - 1)
    target_cell.y = clamp(target_cell.y, 0, GRID_SIZE.y - 1)
    turtle_instance.set_grid_position(target_cell, CELL_SIZE, instant)



