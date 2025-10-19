extends RefCounted
class_name TurtleCombat

const DEFAULT_MAX_HP := 100
const GUARD_COOLDOWN_TURNS := 2

var max_hp: int = DEFAULT_MAX_HP
var hp: int = DEFAULT_MAX_HP
var guard_cooldown: int = 0
var last_action: StringName = &""

func reset(new_max_hp: int = DEFAULT_MAX_HP) -> void:
    max_hp = max(1, new_max_hp)
    hp = max_hp
    guard_cooldown = 0
    last_action = &""

func begin_turn() -> void:
    if guard_cooldown > 0:
        guard_cooldown -= 1

func can_guard() -> bool:
    return guard_cooldown <= 0

func apply_damage(amount: int) -> int:
    var damage: int = max(0, amount)
    var applied: int = min(damage, hp)
    hp = max(0, hp - applied)
    return applied

func heal(amount: int) -> int:
    var healing: int = max(0, amount)
    var new_hp: int = min(max_hp, hp + healing)
    var applied: int = new_hp - hp
    hp = new_hp
    return applied

func trigger_guard_cooldown() -> void:
    guard_cooldown = GUARD_COOLDOWN_TURNS
