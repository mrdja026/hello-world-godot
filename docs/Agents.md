# Agents.md

## Scope
- 2D grid-based exploration in a forest with turtles (duel triggers), jumpable hills, and solid trees.
- Core systems already in place: `Main.gd` world generator with occupancy map, tweened player moves (`Player.gd`), grass shader controller, duel UI, and debug snapshot tools.
- This guide curates practices for maintaining and extending agents, shaders, and sprite workflows for the project.

## Scene & Node Architecture
- Keep the top-level scene simple: high-level controller (`Main`), world container (`World`), and UI branches as siblings so we can reset the world without touching UI state.
- Ship gameplay actors (player, turtle, obstacles) as self-contained PackedScenes. Inject collaborators via exports or setter methods rather than hard-coded `get_node()` paths to stay flexible during procedural placement.
- Autoloads are reserved for systems that must exist exactly once (currently the `WorldEvents` bus). All other gameplay logic should live in scene-local scripts to keep tests lightweight.

## Directors & Event Bus
- `WorldEvents` is the shared contract for cross-system communication. Treat its signals (`agent_spawned`, `movement_completed`, `spawn_attempted`, etc.) as the external API for gameplay telemetry.
- `WorldEventAdapter` is the publishing surface; instantiate or inject it instead of reaching for `/root/WorldEvents` so tests can provide fakes.
- `SpawnDirector` and `DuelManager` subscribe to `movement_completed`, handling spawn cadence and proximity checks. Route new spawn or duel behaviors through these managers instead of scattering logic across agents.
- Future services (occupancy replacements, analytics dashboards, HUD listeners) should subscribe to the bus rather than pulling internal arrays from `Main.gd`.

## GDScript Patterns
- Follow the official GDScript style guide for declaration order (signals, enums, constants, exports, variables) and naming (`snake_case` for functions/vars, `PascalCase` for classes).
- Use typed signals and exported properties (`@export var turtle_color: Color`) to make tuning quicker and keep autocompletion accurate.
- Avoid long `_process()` blocks; gate continuous processing with `set_process(false)` when agents are idle to reduce per-frame overhead.

## Signals & Messaging
- Prefer signals to communicate upward (e.g., `Player.request_move`, turtle interactions) and let parent controllers respond; direct method calls are acceptable only for tightly coupled child components.
- Document signal intent in the script docstring and keep payloads narrow (direction vector, duel result) to reduce coupling.
- Always publish through the adapter or directors so emitters remain unaware of listeners. Do not introduce new cross-system method calls - use the bus instead.

## Grid Movement & Interactions
- Continue using the shared `occupancy` dictionary to arbitrate moves instead of physics overlap; it keeps hill jumping and tree blocking deterministic.
- Normalize movement decisions in grid space before animating world-space positions. This simplifies proximity checks and avoids floating-point drift.
- Keep hill jump logic declarative: inspect the landing cell via occupancy, choose the travel mode (`TRAVEL_JUMP`, `TRAVEL_STEP`, or block), then animate.

## Input & Player Controls
- Register gameplay actions (`move_up`, `jump`, etc.) in the Input Map instead of relying on `ui_*` defaults so UI navigation stays unaffected.
- Use `Input.get_vector()` for analog support and fall back to the last facing direction to interpret jump inputs, as seen in `Player.gd`.
- Surface a single `request_move(direction, jump)` signal per tick to keep movement authority centralized in `Main.gd`.

## Shaders & Materials
- Centralize grass sway responsiveness in `GrassShaderController` and pass runtime data through shader uniforms instead of editing shader code.
- When unique material tweaks are required per agent (palette swaps, duel highlights), ensure materials are set to **Local to Scene** or duplicated so per-instance parameters do not bleed across instances.
- Prefer per-instance shader uniforms for lightweight offsets (e.g., hue shifts per turtle) over duplicating whole shader resources.

## Sprites & Art Pipeline
- Keep the project-wide texture filter on `Nearest` and override per-node only when smooth scaling is intentional.
- Store imported sprite sheets with lossless compression for crisp pixels; adjust only when targeting VRAM-constrained platforms.
- Align viewport size and stretch mode to integer scaling (e.g., 640x360 base, CanvasItems stretch) to prevent shimmering during camera pans.
- Store raw art in `assets/` with exported textures alongside their consuming scenes to match the existing layout and ease instancing.

## Debugging & Tooling
- Retain `_debug_dump_world()` for deterministic snapshots; the `debug_dump` input action toggles it without editor-only hacks.
- Use Godot's built-in visibility debugging (`visible_collision_shapes`) when validating hills and trees, but rely on the occupancy printout to confirm logic matches visuals.

## Extension Checklist
- New agent types should expose: exported config/resource, grid-aware `set_grid_position`, and signals for notable state changes (e.g., `interaction_started`).
- We intentionally avoid pooling agents or projectiles - instantiate per spawn and free per despawn so analytics, debugging, and replay tooling see every lifecycle event.
- Before committing shader changes, verify parameters are surfaced in the inspector and documented here to guide designers.
- Update this guide whenever you introduce new art pipelines (e.g., sprite batching, normal maps) or global systems (e.g., fog of war) to keep onboarding fast.
