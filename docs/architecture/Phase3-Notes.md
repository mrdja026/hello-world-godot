## Phase 3 - Managers Online

### SpawnDirector
- Lives under `scripts/directors/SpawnDirector.gd` and is instanced by `Main.gd`.
- Subscribes to `WorldEvents.movement_completed` and tracks player move cadence, odds, and debug boosts.
- Uses Main's public helpers (`random_empty_cell`, `spawn_turtle_at`, `get_player_cell`, `get_turtle_instances`) to keep spawning logic centralized but decoupled from input handling.
- Emits `spawn_attempted` on the global bus so diagnostics and future dashboards can react without diving into spawn internals.

### DuelManager
- `scripts/directors/DuelManager.gd` listens to the same `movement_completed` stream.
- Evaluates player/turtle proximity using the occupancy-aware helpers exposed by Main.
- Calls `WorldEvents.publish_encounter_requested` before handing control back to `Main.request_duel_with_turtle`, which still runs the fade/tween sequence and publishes `encounter_resolved`.

### Main Controller Changes
- Spawn counters and debug boost state moved out of `Main.gd`; new public methods (`get_player_instance`, `get_player_cell`, `get_turtle_instances`, `random_empty_cell`, `is_duel_active`, `request_debug_boost`) expose just enough data for directors.
- `_spawn_turtle_at` became `spawn_turtle_at` so external callers can reuse the existing placement logic.
- Player/turtle movement no longer invokes `_check_for_duel` or direct spawn logic; all events flow through the directors, but legacy behavior stays intact thanks to the shared helpers.

### Event Pipeline
- `Player` and turtle movements publish `movement_completed` via `WorldEventAdapter`.
- SpawnDirector consumes player movement events for new turtle odds.
- DuelManager consumes player/turtle movements to request duels.
- `WorldEvents` debug logging now surfaces the full chain: movement + spawn attempt + agent_spawned, making parity checks straightforward.

### WorldEventAdapter
- `scripts/util/WorldEventAdapter.gd` centralizes all publish_* calls so gameplay scripts stay decoupled from the autoloaded `WorldEvents` singleton.
- `Main._ready` instantiates the adapter and adds it as a child, keeping the bus reachable even during scene resets.
- Every publish method guards against a missing bus, which keeps test harnesses and editor previews from crashing when the autoload is absent.
- New actors should prefer injecting the adapter rather than hard-coding `/root/WorldEvents`, trimming tight coupling before Phase 4's service split.

### Debug + Diagnostics
- `Main._ready` enables `WorldEvents.enable_debug_logging()` in debug builds, making the movement -> spawn -> duel chain visible in the editor console by default.
- SpawnDirector tracks when a debug boost influences odds and forwards that context in `spawn_attempted`, which we can surface later for live balancing.
- DuelManager emits encounter distance floats, giving us empirical data once we start tightening `encounter_distance` around the new turtle abilities.
- All movement blockers now publish their reason strings, so a future HUD or log panel can classify failures (out_of_bounds, tree_block, landing_blocked, etc.) without scraping Main.

### Next Steps
- Phase 4 will shift occupancy ownership into an event-driven service so directors and agents can consume grid state without reaching back into `Main.gd`.
- Once occupancy is externalized, the directors can move to autoloaded singletons or scene-level controllers to simplify scene composition.
- Add lightweight smoke tests around SpawnDirector and DuelManager using a mocked adapter to lock down the publish contract before expanding the bus.
- Decide whether debug boosts live in a cheat console or HUD toggle; right now they are code-only and hard to discover outside developer builds.
