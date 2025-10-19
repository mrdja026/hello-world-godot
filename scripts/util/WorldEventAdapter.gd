extends Node
class_name WorldEventAdapter

const WorldEventsClass = preload("res://scripts/events/WorldEvents.gd")

@export var event_bus_path: NodePath = ^"/root/WorldEvents"
var event_bus
var _retry_scheduled := false

func _ready() -> void:
	_resolve_event_bus()

func _resolve_event_bus() -> void:
	if event_bus:
		return
	var target := get_node_or_null(event_bus_path)
	if target and target is WorldEventsClass:
		event_bus = target
	else:
		if not _retry_scheduled:
			_retry_scheduled = true
			call_deferred("_retry_resolve_event_bus")

func _retry_resolve_event_bus() -> void:
	_retry_scheduled = false
	_resolve_event_bus()

func publish_movement_completed(agent: Node, from_cell: Vector2i, to_cell: Vector2i, travel_mode: String) -> void:
	if event_bus:
		event_bus.publish_movement_completed(agent, from_cell, to_cell, travel_mode)

func publish_agent_spawned(agent: Node, cell: Vector2i, kind: String) -> void:
	if event_bus:
		event_bus.publish_agent_spawned(agent, cell, kind)

func publish_agent_removed(agent: Node, cell: Vector2i) -> void:
	if event_bus:
		event_bus.publish_agent_removed(agent, cell)

func publish_encounter_requested(player: Node, turtle: Node, distance: float) -> void:
	if event_bus:
		event_bus.publish_encounter_requested(player, turtle, distance)

func publish_encounter_resolved(result: String, turtle_cell: Vector2i) -> void:
	if event_bus:
		event_bus.publish_encounter_resolved(result, turtle_cell)

func publish_spawn_attempted(kind: String, origin: String, success: bool, cell: Vector2i) -> void:
	if event_bus:
		event_bus.publish_spawn_attempted(kind, origin, success, cell)

func publish_movement_blocked(agent: Node, at_cell: Vector2i, attempted_dir: Vector2i, reason: String) -> void:
	if event_bus:
		event_bus.publish_movement_blocked(agent, at_cell, attempted_dir, reason)
