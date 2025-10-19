extends CanvasLayer
class_name DuelController

signal duel_finished(result: String)

@export var walk_duration: float = 0.8
@export var min_damage: int = 5
@export var max_damage: int = 15
@export var player_max_hp: int = 100
@export var turtle_max_hp: int = 100
@export var pause_between_attacks: float = 0.7

@onready var root: Control = $Root
@onready var arena: Control = $Root/Arena
@onready var octopus_display = $Root/Arena/OctopusDisplay
@onready var turtle_display = $Root/Arena/TurtleDisplay
@onready var octopus_health = $Root/Arena/OctopusHealthBar
@onready var turtle_health = $Root/Arena/TurtleHealthBar
@onready var info_label: Label = $Root/Arena/InfoLabel
@onready var result_label: Label = $Root/Arena/ResultLabel

var rng := RandomNumberGenerator.new()
var player_hp: int
var turtle_hp: int
var octopus_target_pos := Vector2.ZERO
var turtle_target_pos := Vector2.ZERO
var octopus_health_target_pos := Vector2.ZERO
var turtle_health_target_pos := Vector2.ZERO
var combat_result := "victory"

func start_duel() -> String:
	player_hp = player_max_hp
	turtle_hp = turtle_max_hp
	octopus_health.set_max_value(player_max_hp)
	octopus_health.set_value(player_hp)
	turtle_health.set_max_value(turtle_max_hp)
	turtle_health.set_value(turtle_hp)
	info_label.text = "The duel begins..."
	result_label.visible = false
	rng.randomize()
	await get_tree().process_frame
	_position_elements()
	await _play_walk_in()
	await _run_combat()
	result_label.visible = true
	result_label.text = "Victory!" if combat_result == "victory" else "Defeat..."
	await get_tree().create_timer(1.5).timeout
	duel_finished.emit(combat_result)
	return combat_result

func _position_elements() -> void:
	var arena_size := arena.size
	if arena_size == Vector2.ZERO:
		arena_size = get_viewport().get_visible_rect().size
	var ground_y := arena_size.y * 0.65
	var octopus_size: Vector2 = octopus_display.shape_size
	var turtle_size: Vector2 = turtle_display.shape_size
	octopus_target_pos = Vector2(arena_size.x * 0.2 - octopus_size.x * 0.5, ground_y - octopus_size.y)
	turtle_target_pos = Vector2(arena_size.x * 0.8 - turtle_size.x * 0.5, ground_y - turtle_size.y)
	var octopus_start_pos := octopus_target_pos + Vector2(-arena_size.x * 0.4, 0.0)
	var turtle_start_pos := turtle_target_pos + Vector2(arena_size.x * 0.4, 0.0)
	octopus_display.position = octopus_start_pos
	turtle_display.position = turtle_start_pos
	octopus_health.size = octopus_health.custom_minimum_size
	turtle_health.size = turtle_health.custom_minimum_size
	octopus_health_target_pos = octopus_target_pos + Vector2((octopus_size.x - octopus_health.size.x) * 0.5, -48.0)
	turtle_health_target_pos = turtle_target_pos + Vector2((turtle_size.x - turtle_health.size.x) * 0.5, -48.0)
	octopus_health.position = octopus_start_pos + Vector2((octopus_size.x - octopus_health.size.x) * 0.5, -48.0)
	turtle_health.position = turtle_start_pos + Vector2((turtle_size.x - turtle_health.size.x) * 0.5, -48.0)

func _play_walk_in() -> void:
	info_label.text = "Combatants take their positions..."
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(octopus_display, "position", octopus_target_pos, walk_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(turtle_display, "position", turtle_target_pos, walk_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(octopus_health, "position", octopus_health_target_pos, walk_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(turtle_health, "position", turtle_health_target_pos, walk_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await tween.finished
	info_label.text = "Octopus strikes first!"

func _run_combat() -> void:
	var attacker := "player"
	while player_hp > 0 and turtle_hp > 0:
		await _perform_attack(attacker)
		if player_hp <= 0 or turtle_hp <= 0:
			break
		attacker = "turtle" if attacker == "player" else "player"
	combat_result = "victory" if player_hp > 0 else "defeat"

func _perform_attack(attacker: String) -> void:
	var damage := rng.randi_range(min_damage, max_damage)
	var shake_dir := Vector2(12, 0) if attacker == "player" else Vector2(-12, 0)
	if attacker == "player":
		turtle_hp = max(0, turtle_hp - damage)
		info_label.text = "Octopus hits for %d!" % damage
		turtle_health.set_value(turtle_hp)
		await _shake_character(turtle_display, shake_dir)
	else:
		player_hp = max(0, player_hp - damage)
		info_label.text = "Turtle counters for %d!" % damage
		octopus_health.set_value(player_hp)
		await _shake_character(octopus_display, shake_dir)
	await get_tree().create_timer(pause_between_attacks).timeout

func _shake_character(node: Control, offset: Vector2) -> void:
	var tween := create_tween()
	tween.tween_property(node, "position", node.position + offset, 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "position", node.position, 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await tween.finished
