extends Node
class_name FightManager

signal state_changed(player_state, turtle_state)
signal player_action_window_open(actions: Dictionary)
signal turtle_action_decided(action: String)
signal round_resolved(summary: Dictionary)
signal fight_finished(result: String)

const ACTION_ATTACK := "attack"
const ACTION_GUARD := "guard"
const ACTION_HEAL := "heal"

@export var min_damage: int = 10
@export var max_damage: int = 20
@export var heal_amount: int = 10

var player_state = null
var turtle_state = null

var _fight_over := false
var _fight_result := "victory"
var _player_actions: Dictionary = {}
var _round_counter: int = 0

var _rng := RandomNumberGenerator.new()

func setup(player, turtle, min_damage_value: int, max_damage_value: int, heal_amount_value: int) -> void:
    player_state = player
    turtle_state = turtle
    min_damage = min_damage_value
    max_damage = max_damage_value
    heal_amount = heal_amount_value
    _fight_over = false
    _fight_result = "victory"
    _player_actions.clear()
    _round_counter = 0
    _rng.randomize()
    emit_signal("state_changed", player_state, turtle_state)

func begin_player_turn() -> Dictionary:
    if _fight_over:
        return {}
    _round_counter += 1
    if player_state:
        player_state.begin_turn()
    var actions: Dictionary = _compose_player_action_options()
    _player_actions = actions
    emit_signal("state_changed", player_state, turtle_state)
    emit_signal("player_action_window_open", actions)
    return actions

func is_player_action_available(action: String) -> bool:
    return _player_actions.get(action, false)

func process_player_action(action: String) -> Dictionary:
    if _fight_over:
        return {}
    if not is_player_action_available(action):
        return {}
    _player_actions.clear()
    if not player_state or not turtle_state:
        return {}
    player_state.last_action = action
    turtle_state.begin_turn()
    var turtle_action: String = _choose_turtle_action(action)
    turtle_state.last_action = turtle_action
    emit_signal("turtle_action_decided", turtle_action)
    var summary: Dictionary = _resolve_round(action, turtle_action)
    emit_signal("round_resolved", summary)
    emit_signal("state_changed", player_state, turtle_state)
    if _fight_over:
        emit_signal("fight_finished", _fight_result)
    return summary

func is_fight_over() -> bool:
    return _fight_over

func get_fight_result() -> String:
    return _fight_result

func _compose_player_action_options() -> Dictionary:
    if not player_state:
        return {}
    return {
        ACTION_ATTACK: true,
        ACTION_GUARD: player_state.can_guard(),
        ACTION_HEAL: player_state.hp < player_state.max_hp,
    }

func _choose_turtle_action(player_action: String) -> String:
    if not turtle_state:
        return ACTION_ATTACK
    var options: Dictionary = {
        ACTION_ATTACK: true,
        ACTION_GUARD: turtle_state.can_guard(),
        ACTION_HEAL: turtle_state.hp < turtle_state.max_hp,
    }
    if options.get(ACTION_HEAL, false) and turtle_state.hp <= 40:
        return ACTION_HEAL
    if options.get(ACTION_GUARD, false) and (player_action == ACTION_GUARD or turtle_state.hp <= 60):
        return ACTION_GUARD
    if options.get(ACTION_ATTACK, false):
        if options.get(ACTION_HEAL, false) and turtle_state.hp <= 70 and _rng.randf() < 0.2:
            return ACTION_HEAL
        return ACTION_ATTACK
    var fallback: Array[String] = []
    for action in options.keys():
        if options[action]:
            fallback.append(action)
    if fallback.is_empty():
        return ACTION_ATTACK
    return fallback[_rng.randi_range(0, fallback.size() - 1)]

func _resolve_round(player_action: String, turtle_action: String) -> Dictionary:
    var summary: Dictionary = {
        "player_action": player_action,
        "turtle_action": turtle_action,
        "player_damage": 0,
        "turtle_damage": 0,
        "player_heal": 0,
        "turtle_heal": 0,
        "player_blocked": false,
        "turtle_blocked": false,
        "round": _round_counter,
    }
    var player_damage_out: int = 0
    var turtle_damage_out: int = 0
    if player_action == ACTION_HEAL:
        summary["player_heal"] = player_state.heal(heal_amount)
    if turtle_action == ACTION_HEAL:
        summary["turtle_heal"] = turtle_state.heal(heal_amount)
    if player_action == ACTION_GUARD:
        player_state.trigger_guard_cooldown()
    if turtle_action == ACTION_GUARD:
        turtle_state.trigger_guard_cooldown()
    if player_action == ACTION_ATTACK:
        player_damage_out = _rng.randi_range(min_damage, max_damage)
    if turtle_action == ACTION_ATTACK:
        turtle_damage_out = _rng.randi_range(min_damage, max_damage)
    if turtle_action == ACTION_GUARD and player_damage_out > 0:
        summary["turtle_blocked"] = true
        player_damage_out = 0
    if player_action == ACTION_GUARD and turtle_damage_out > 0:
        summary["player_blocked"] = true
        turtle_damage_out = 0
    if player_damage_out > 0:
        summary["turtle_damage"] = turtle_state.apply_damage(player_damage_out)
    if turtle_damage_out > 0:
        summary["player_damage"] = player_state.apply_damage(turtle_damage_out)
    _evaluate_fight_state()
    return summary

func _evaluate_fight_state() -> void:
    if not player_state or not turtle_state:
        return
    if player_state.hp <= 0 and turtle_state.hp <= 0:
        _fight_over = true
        _fight_result = "defeat"
        return
    if player_state.hp <= 0:
        _fight_over = true
        _fight_result = "defeat"
        return
    if turtle_state.hp <= 0:
        _fight_over = true
        _fight_result = "victory"
