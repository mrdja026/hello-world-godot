extends CanvasLayer
class_name FightSceneController

signal duel_finished(result: String)

const FightManagerScript := preload("res://scripts/fight/FightManager.gd")
const PlayerCombatScript := preload("res://scripts/fight/PlayerCombat.gd")
const TurtleCombatScript := preload("res://scripts/fight/TurtleCombat.gd")

const ACTION_ATTACK := FightManagerScript.ACTION_ATTACK
const ACTION_GUARD := FightManagerScript.ACTION_GUARD
const ACTION_HEAL := FightManagerScript.ACTION_HEAL

@export var walk_duration: float = 0.8
@export var pause_between_messages: float = 0.6
@export var result_display_delay: float = 1.5
@export var fight_manager_path: NodePath
@export var player_sprite_path: NodePath
@export var turtle_sprite_path: NodePath

@onready var root: Control = $Root
@onready var arena: Control = $Root/Arena
@onready var octopus_health: HealthBar = $Root/Arena/OctopusHealthBar
@onready var turtle_health: HealthBar = $Root/Arena/TurtleHealthBar
@onready var octopus_hp_label: Label = $Root/Arena/OctopusHpLabel
@onready var turtle_hp_label: Label = $Root/Arena/TurtleHpLabel
@onready var info_label: Label = $Root/Arena/InfoLabel
@onready var result_label: Label = $Root/Arena/ResultLabel
@onready var action_bar: Panel = $ActionBar
@onready var attack_button: Button = $ActionBar/Margin/HBox/AttackButton
@onready var guard_button: Button = $ActionBar/Margin/HBox/GuardButton
@onready var guard_status_label: Label = $ActionBar/Margin/HBox/GuardStatusLabel
@onready var heal_button: Button = $ActionBar/Margin/HBox/HealButton
@onready var player_sprite: AnimatedSprite2D = _resolve_sprite(player_sprite_path)
@onready var turtle_sprite: AnimatedSprite2D = _resolve_sprite(turtle_sprite_path)
var fight_manager: Object = null

var player_state: Object = null
var turtle_state: Object = null

@export var player_max_hp: int = 100
@export var turtle_max_hp: int = 100
@export var min_damage: int = 10
@export var max_damage: int = 20
@export var heal_amount: int = 10

var _player_input_enabled: bool = false
var _pending_actions: Dictionary = {}
var _positioned: bool = false
var _walk_target_player: Vector2 = Vector2.ZERO
var _walk_target_turtle: Vector2 = Vector2.ZERO
var _walk_target_player_health: Vector2 = Vector2.ZERO
var _walk_target_turtle_health: Vector2 = Vector2.ZERO
var _walk_target_player_hp_label: Vector2 = Vector2.ZERO
var _walk_target_turtle_hp_label: Vector2 = Vector2.ZERO

func _ready() -> void:
    attack_button.pressed.connect(func() -> void:
        _handle_player_action(ACTION_ATTACK)
    )
    guard_button.pressed.connect(func() -> void:
        _handle_player_action(ACTION_GUARD)
    )
    heal_button.pressed.connect(func() -> void:
        _handle_player_action(ACTION_HEAL)
    )
    var manager_node := get_node_or_null(fight_manager_path) if not fight_manager_path.is_empty() else null
    if manager_node and manager_node.get_script() == FightManagerScript:
        fight_manager = manager_node
        fight_manager.state_changed.connect(_on_state_changed)
        fight_manager.player_action_window_open.connect(_on_action_window_open)
        fight_manager.round_resolved.connect(_on_round_resolved)
        fight_manager.fight_finished.connect(_on_fight_finished)
    else:
        push_error("FightSceneController: FightManager node missing or has incorrect script.")
        fight_manager = null
    _set_button_states(false)
    action_bar.visible = false
    result_label.visible = false

func configure_stats(player_hp: int, turtle_hp: int, min_dmg: int, max_dmg: int, heal_amt: int) -> void:
    player_max_hp = player_hp
    turtle_max_hp = turtle_hp
    min_damage = min_dmg
    max_damage = max_dmg
    heal_amount = heal_amt

func start_duel() -> String:
    if fight_manager == null:
        push_error("FightSceneController: FightManager is not available.")
        return "victory"
    player_state = PlayerCombatScript.new()
    turtle_state = TurtleCombatScript.new()
    player_state.reset(player_max_hp)
    turtle_state.reset(turtle_max_hp)
    fight_manager.setup(player_state, turtle_state, min_damage, max_damage, heal_amount)
    octopus_health.set_max_value(player_max_hp)
    turtle_health.set_max_value(turtle_max_hp)
    _update_health_ui()
    info_label.text = "The duel begins..."
    result_label.visible = false
    action_bar.visible = false
    await get_tree().process_frame
    _position_elements()
    await _play_walk_in()
    action_bar.visible = true
    fight_manager.begin_player_turn()
    var result: String = await fight_manager.fight_finished
    result_label.visible = true
    result_label.text = "Victory!" if result == "victory" else "Defeat..."
    info_label.text = ""
    await get_tree().create_timer(result_display_delay).timeout
    duel_finished.emit(result)
    return result

func _unhandled_input(event: InputEvent) -> void:
    if not _player_input_enabled:
        return
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            Key.KEY_1, Key.KEY_KP_1:
                _handle_player_action(ACTION_ATTACK)
                event.accept()
            Key.KEY_2, Key.KEY_KP_2:
                _handle_player_action(ACTION_GUARD)
                event.accept()
            Key.KEY_3, Key.KEY_KP_3:
                _handle_player_action(ACTION_HEAL)
                event.accept()

func _handle_player_action(action: String) -> void:
    if not _player_input_enabled:
        return
    if fight_manager == null:
        push_error("FightSceneController: FightManager is not available.")
        return
    if not fight_manager.is_player_action_available(action):
        if action == ACTION_GUARD:
            info_label.text = "Guard is recharging!"
        elif action == ACTION_HEAL:
            info_label.text = "Already at full health."
        return
    _player_input_enabled = false
    _set_button_states(false)
    var summary: Dictionary = fight_manager.process_player_action(action)
    if summary.is_empty():
        return
    await _play_round(summary)
    if not fight_manager.is_fight_over():
        await get_tree().create_timer(pause_between_messages).timeout
        fight_manager.begin_player_turn()

func _on_state_changed(_player, _turtle) -> void:
    _update_health_ui()
    _update_guard_status()

func _on_action_window_open(actions: Dictionary) -> void:
    var actions_copy: Dictionary = actions.duplicate()
    _pending_actions = actions_copy
    _player_input_enabled = true
    _set_button_states(true)
    info_label.text = "Choose your next move."

func _on_round_resolved(_summary: Dictionary) -> void:
    pass

func _on_fight_finished(_result: String) -> void:
    _player_input_enabled = false
    _set_button_states(false)

func _set_button_states(enable_player_input: bool) -> void:
    var can_attack: bool = bool(_pending_actions.get(ACTION_ATTACK, true))
    var can_guard: bool = bool(_pending_actions.get(ACTION_GUARD, false))
    var can_heal: bool = bool(_pending_actions.get(ACTION_HEAL, false))
    attack_button.disabled = not (enable_player_input and can_attack)
    guard_button.disabled = not (enable_player_input and can_guard)
    heal_button.disabled = not (enable_player_input and can_heal)

func _update_health_ui() -> void:
    if player_state:
        octopus_health.set_value(player_state.hp)
        octopus_hp_label.text = "%d / %d" % [player_state.hp, player_state.max_hp]
    if turtle_state:
        turtle_health.set_value(turtle_state.hp)
        turtle_hp_label.text = "%d / %d" % [turtle_state.hp, turtle_state.max_hp]

func _update_guard_status() -> void:
    if not player_state:
        guard_status_label.text = "Guard Ready"
        return
    if player_state.guard_cooldown > 0:
        guard_status_label.text = "Guard CD: %d" % player_state.guard_cooldown
    else:
        guard_status_label.text = "Guard Ready"

func _get_sprite_visual_size(sprite: AnimatedSprite2D) -> Vector2:
    if sprite and sprite.sprite_frames and sprite.sprite_frames.get_frame_count(sprite.animation) > 0:
        var texture: Texture2D = sprite.sprite_frames.get_frame_texture(sprite.animation, 0)
        if texture:
            return texture.get_size() * sprite.scale.abs()
    return Vector2(160, 160)

func _resolve_sprite(path: NodePath) -> AnimatedSprite2D:
    if path.is_empty():
        return null
    var node := get_node_or_null(path)
    return node as AnimatedSprite2D

func _position_elements() -> void:
    if _positioned:
        return
    var arena_size: Vector2 = arena.size
    if arena_size == Vector2.ZERO:
        arena_size = get_viewport().get_visible_rect().size
    var ground_y: float = arena_size.y * 0.65
    var player_size: Vector2 = _get_sprite_visual_size(player_sprite)
    var turtle_size: Vector2 = _get_sprite_visual_size(turtle_sprite)
    _walk_target_player = Vector2(arena_size.x * 0.2 - player_size.x * 0.5, ground_y - player_size.y)
    _walk_target_turtle = Vector2(arena_size.x * 0.8 - turtle_size.x * 0.5, ground_y - turtle_size.y)
    var player_start_pos: Vector2 = _walk_target_player + Vector2(-arena_size.x * 0.4, 0.0)
    var turtle_start_pos: Vector2 = _walk_target_turtle + Vector2(arena_size.x * 0.4, 0.0)
    if player_sprite:
        player_sprite.position = player_start_pos
    if turtle_sprite:
        turtle_sprite.position = turtle_start_pos
    octopus_health.size = octopus_health.custom_minimum_size
    turtle_health.size = turtle_health.custom_minimum_size
    _walk_target_player_health = _walk_target_player + Vector2((player_size.x - octopus_health.size.x) * 0.5, -48.0)
    _walk_target_turtle_health = _walk_target_turtle + Vector2((turtle_size.x - turtle_health.size.x) * 0.5, -48.0)
    octopus_health.position = player_start_pos + Vector2((player_size.x - octopus_health.size.x) * 0.5, -48.0)
    turtle_health.position = turtle_start_pos + Vector2((turtle_size.x - turtle_health.size.x) * 0.5, -48.0)
    _walk_target_player_hp_label = _walk_target_player_health + Vector2(0.0, -24.0)
    _walk_target_turtle_hp_label = _walk_target_turtle_health + Vector2(0.0, -24.0)
    octopus_hp_label.position = octopus_health.position + Vector2(0.0, -24.0)
    turtle_hp_label.position = turtle_health.position + Vector2(0.0, -24.0)
    _positioned = true

func _play_walk_in() -> void:
    info_label.text = "Combatants take their positions..."
    var tween: Tween = create_tween()
    tween.set_parallel(true)
    if player_sprite:
        tween.tween_property(player_sprite, "position", _walk_target_player, walk_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    if turtle_sprite:
        tween.tween_property(turtle_sprite, "position", _walk_target_turtle, walk_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    tween.tween_property(octopus_health, "position", _walk_target_player_health, walk_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    tween.tween_property(turtle_health, "position", _walk_target_turtle_health, walk_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    tween.tween_property(octopus_hp_label, "position", _walk_target_player_hp_label, walk_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    tween.tween_property(turtle_hp_label, "position", _walk_target_turtle_hp_label, walk_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    await tween.finished
    info_label.text = "Octopus moves first."

func _play_round(summary: Dictionary) -> void:
    await _play_player_phase(summary)
    await get_tree().create_timer(pause_between_messages).timeout
    await _play_turtle_phase(summary)
    await get_tree().create_timer(pause_between_messages).timeout

func _play_player_phase(summary: Dictionary) -> void:
    var player_action: String = String(summary.get("player_action", ACTION_ATTACK))
    match player_action:
        ACTION_ATTACK:
            if summary.get("turtle_blocked", false):
                info_label.text = "Turtle blocks the strike!"
            else:
                var damage: int = int(summary.get("turtle_damage", 0))
                info_label.text = "Octopus hits for %d!" % damage
                if damage > 0 and turtle_sprite:
                    await _shake_character(turtle_sprite, Vector2(-12, 0))
        ACTION_GUARD:
            info_label.text = "Octopus braces for impact."
        ACTION_HEAL:
            var heal: int = int(summary.get("player_heal", 0))
            if heal > 0:
                info_label.text = "Octopus heals for %d." % heal
            else:
                info_label.text = "Octopus is already at full health."
    _update_health_ui()

func _play_turtle_phase(summary: Dictionary) -> void:
    var turtle_action: String = String(summary.get("turtle_action", ACTION_ATTACK))
    match turtle_action:
        ACTION_ATTACK:
            if summary.get("player_blocked", false):
                info_label.text = "Octopus blocks the blow!"
            else:
                var damage: int = int(summary.get("player_damage", 0))
                info_label.text = "Turtle hits for %d!" % damage
                if damage > 0 and player_sprite:
                    await _shake_character(player_sprite, Vector2(12, 0))
        ACTION_GUARD:
            info_label.text = "Turtle braces for impact."
        ACTION_HEAL:
            var heal: int = int(summary.get("turtle_heal", 0))
            if heal > 0:
                info_label.text = "Turtle heals for %d." % heal
            else:
                info_label.text = "Turtle is already at full health."
    _update_health_ui()

func _shake_character(node: Node2D, offset: Vector2) -> void:
    var tween: Tween = create_tween()
    var origin: Vector2 = node.position
    tween.tween_property(node, "position", origin + offset, 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    tween.tween_property(node, "position", origin, 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
    await tween.finished
