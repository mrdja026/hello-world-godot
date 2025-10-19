# Phase 1 Audit – Current State

## Global State & Ownership
- `scripts/Main.gd` owns the grid `occupancy` dictionary, the `turtle_instances` array, duel flags, spawn counters, and connects most signals.
- Agents (`Player.gd`, `Turtle.gd`, `Rock.gd`, `Tree.gd`) maintain only local data (grid position, timers) and call back into Main to update shared state.
- No dedicated autoloads exist; singletons are not used for gameplay state.

## Occupancy Usage Highlights
- Setup/reset: `Main._generate_world()` clears occupancy, repopulates with player, trees, rocks, turtles (lines ~86-120).
- Movement: `_move_player_to()` rewrites entries for player cells; `_attempt_step/_attempt_jump` consult occupancy for block/jump rules (lines ~142-195).
- Debug: `_debug_dump_world()` iterates `occupancy.values()` for counts and prints (lines ~233-267).
- Spawning: `_spawn_turtles()`, `_spawn_turtle_at()`, `_respawn_turtle_at()` reserve empty cells and register turtles, appending to `turtle_instances` (lines ~297-320, 401-468).
- Wandering: `_on_turtle_wander_requested()` caches turtle’s start cell in occupancy if missing, randomizes directions, `_attempt_move_turtle()` checks obstacles/hills, `_relocate_turtle()` updates occupancy and triggers movement (lines ~340-395).

## Turtle Instance Flow
- `turtle_instances` cleared on world regen, appended via `_register_turtle()` at spawn, pruned during duels and when objects queue_free.
- Wandering events and duel scans iterate this array; new architecture needs to ensure array stays authoritative or replace it with event-driven registry.

## Player Movement & Events
- `Player.gd` emits `request_move` every frame when input changes, and this is consumed exclusively by `Main._on_player_request_move()`.
- Jump logic requests the main controller to attempt a jump; Player itself only handles tweening.
- No explicit “movement completed” event exists; Main infers completion after calling `set_grid_position`.

## Turtle Movement & Events
- `Turtle.gd` now emits `wander_requested` via internal timer every 3 seconds, connected in Main.
- No signal is emitted after a turtle finishes moving; Main handles occupancy and does not notify listeners elsewhere.

## Spawn & Duel Checks
- Spawn cadence: `_handle_post_move_spawn()` is called by `_move_player_to()`, uses counters and random rolls, then calls `_find_valid_turtle_spawn_cell()`.
- Duel checks: `_check_for_duel()` loops all turtles after each player move and after turtle relocation to detect proximity.

## Key Takeaways for Phase 2
- Most grid logic still lives in Main; agents do not publish movement-complete events.
- Spawning, duels, and occupancy updates are tied to direct method calls; nothing else can subscribe to those changes yet.
- Introducing an event bus will require signals for: agent spawned/despawned, movement completed (with from/to cells), duel requested/resolved.

## Proposed Event Vocabulary
- `agent_spawned(agent: Node, cell: Vector2i, kind: String)` – emitted when any gameplay entity claims a grid cell. `kind` distinguishes player, turtle, tree, rock, etc.
- `agent_removed(agent: Node, cell: Vector2i)` – emitted before removing from occupancy so listeners can update registries.
- `movement_completed(agent: Node, from_cell: Vector2i, to_cell: Vector2i, travel_mode: String)` – covers both player steps/jumps and turtle moves. Travel mode maps to `Player.TRAVEL_*` or turtle jump flag.
- `movement_blocked(agent: Node, at_cell: Vector2i, attempted_dir: Vector2i, reason: String)` – optional but useful for UI feedback or analytics (trees, out-of-bounds, other agents).
- `encounter_requested(player: Player, turtle: Turtle, distance: float)` – replaces the explicit `_check_for_duel()` sweep; duel manager can consume it.
- `encounter_resolved(result: String, turtle_cell: Vector2i)` – emitted after duel completes to allow respawn manager to listen.
- `spawn_attempted(kind: String, origin: String, success: bool, cell: Vector2i)` – helps the SpawnDirector track boosts, cooldowns, and debugging.
