extends Node
class_name WorldEvents

signal agent_spawned(agent, cell: Vector2i, kind: String)
signal agent_removed(agent, cell: Vector2i)
signal movement_completed(agent, from_cell: Vector2i, to_cell: Vector2i, travel_mode: String)
signal movement_blocked(agent, at_cell: Vector2i, attempted_dir: Vector2i, reason: String)
signal encounter_requested(player, turtle, distance: float)
signal encounter_resolved(result: String, turtle_cell: Vector2i)
signal spawn_attempted(kind: String, origin: String, success: bool, cell: Vector2i)

## Phase 2+ will connect Player/Turtle/Main to these hooks.
var debug_logging_enabled := false

func enable_debug_logging() -> void:
	debug_logging_enabled = true

func disable_debug_logging() -> void:
	debug_logging_enabled = false

func _debug_log(message: String) -> void:
	if debug_logging_enabled:
		print("[WorldEvents] ", message)

func publish_agent_spawned(agent: Node, cell: Vector2i, kind: String) -> void:
	agent_spawned.emit(agent, cell, kind)
	_debug_log("agent_spawned kind=%s cell=%s agent=%s" % [kind, cell, agent.get_path()])

func publish_agent_removed(agent: Node, cell: Vector2i) -> void:
	agent_removed.emit(agent, cell)
	_debug_log("agent_removed cell=%s agent=%s" % [cell, agent])

func publish_movement_completed(agent: Node, from_cell: Vector2i, to_cell: Vector2i, travel_mode: String) -> void:
	movement_completed.emit(agent, from_cell, to_cell, travel_mode)
	_debug_log("movement_completed agent=%s from=%s to=%s mode=%s" % [agent, from_cell, to_cell, travel_mode])

func publish_movement_blocked(agent: Node, at_cell: Vector2i, attempted_dir: Vector2i, reason: String) -> void:
	movement_blocked.emit(agent, at_cell, attempted_dir, reason)
	_debug_log("movement_blocked agent=%s cell=%s dir=%s reason=%s" % [agent, at_cell, attempted_dir, reason])

func publish_encounter_requested(player: Node, turtle: Node, distance: float) -> void:
	encounter_requested.emit(player, turtle, distance)
	_debug_log("encounter_requested turtle=%s distance=%.2f" % [turtle, distance])

func publish_encounter_resolved(result: String, turtle_cell: Vector2i) -> void:
	encounter_resolved.emit(result, turtle_cell)
	_debug_log("encounter_resolved result=%s cell=%s" % [result, turtle_cell])

func publish_spawn_attempted(kind: String, origin: String, success: bool, cell: Vector2i) -> void:
	spawn_attempted.emit(kind, origin, success, cell)
	_debug_log("spawn_attempted kind=%s origin=%s success=%s cell=%s" % [kind, origin, success, cell])
