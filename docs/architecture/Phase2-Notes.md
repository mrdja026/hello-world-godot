## Phase 2 Integration Notes

### Event Bus Wiring
- Added `WorldEvents` as an autoload singleton (`project.godot`) with a typed signal set for spawns, removals, movement completion, blocks, and encounters.
- Introduced `WorldEventAdapter` helper nodes so gameplay scripts can publish safely without repeating `get_node("/root/WorldEvents")` lookup logic.

### Current Emitters
- `Player.gd` publishes `movement_completed` after each tween finishes (or immediately for teleports), carrying `from_cell`, `to_cell`, and the travel mode (`step`, `jump`, `teleport`).
- `Main.gd` now emits:
  * `agent_spawned` for player, trees, rocks, turtles.
  * `agent_removed` when turtles are freed for duels or reset.
  * `spawn_attempted` on every turtle spawn roll (including failures/boosted attempts).
  * `movement_blocked` for both player and turtle block cases.
  * `movement_completed` for turtle relocations (step/jump) so downstream systems can react even before turtle tweens finish.
  * `encounter_requested` and `encounter_resolved` for duel lifecycle tracking.

### Debug Validation
- In debug builds `Main.gd` enables `WorldEvents` logging (`enable_debug_logging()`), so running the game prints each published event to the console for verification.
- Logging can be disabled manually via the singleton (`WorldEvents.disable_debug_logging()`), ensuring developers can toggle verbosity without code edits.

### Next Steps
- Phase 3 will pivot spawn/duel logic into dedicated managers that subscribe to these signals, letting us delete the old imperative loops once parity is confirmed.
- Occupancy will gradually migrate into a service listening for `agent_spawned`/`agent_removed`/`movement_completed` so it becomes a consumer instead of a direct dependency.
