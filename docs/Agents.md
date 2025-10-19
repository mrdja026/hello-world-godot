# Agents.md

## Scope
- 2D grid-based exploration in a forest with turtles (duel triggers), jumpable hills, and solid trees.
- Core systems already in place: `Main.gd` world generator with occupancy map, tweened player moves (`Player.gd`), grass shader controller, duel UI, and debug snapshot tools.
- This guide curates practices for maintaining and extending agents, shaders, and sprite workflows for the project.

## Scene & Node Architecture
- Keep scene branches purposeful: high-level controller (`Main`), world container (`World`), and UI nodes grouped as siblings to simplify swapping world content while keeping UI persistent.citeturn2search0
- Prefer self-contained PackedScenes for interactable agents (player, turtle, obstacles). Inject references via exports or setters instead of hard-coded `get_node()` paths to stay flexible during procedural placement.
- Reserve autoloads for systems that must exist once (e.g., event bus for global notifications). Otherwise, keep logic in scene-local scripts for easier testing.citeturn2search0

## GDScript Patterns
- Follow the official GDScript style guide for ordering declarations (signals → enums → constants → exports → variables) and naming (`snake_case` for functions/vars, `PascalCase` for classes).citeturn5search2
- Use typed signals and exported properties (`@export var turtle_color: Color`) to make tuning quicker for designers and keep autocompletion accurate.
- Avoid long `_process()` logic blocks; gate continuous processing with `set_process(false)` when agents are idle to reduce per-frame overhead.

## Signals & Messaging
- Favor signals to communicate upward (e.g., `Player.request_move`, `Turtle` interactions) and let parent controllers respond; direct method calls are fine for child components that are tightly coupled (e.g., Player sprite).citeturn11search8
- Document signal intent in the script docstring and keep payloads narrow (direction vector, duel result) to reduce coupling.
- When multiple systems must react (UI, analytics), consider an autoloaded signal bus resource so emitters stay unaware of listeners.citeturn11search3

## Grid Movement & Interactions
- Continue using a dedicated occupancy dictionary to arbitrate moves instead of relying on physics overlap; it keeps hill jumping and tree blocking deterministic.citeturn8view0
- Normalize movement decisions to grid space first (cell coordinates) before animating world positions. This simplifies turtle proximity checks and avoids floating-point drift.citeturn8view0
- Keep hill jump logic declarative: determine the landing cell’s contents via occupancy, then choose travel mode (`TRAVEL_JUMP`, `TRAVEL_STEP`, or block move).

## Input & Player Controls
- Register custom gameplay actions (`move_up`, `jump`) in the Input Map instead of relying on `ui_*` defaults so UI navigation stays unaffected.citeturn9search2
- Use `Input.get_vector()` for analog support and fall back to the last facing direction to interpret jump inputs, as seen in `Player.gd`.
- Surface a single `request_move(direction, jump)` signal per tick to keep movement authority centralized in `Main.gd`.

## Shaders & Materials
- Centralize grass sway responsiveness in `GrassShaderController` and pass runtime data through shader parameters instead of editing shader code. Use global shader uniforms for shared wind parameters (e.g., player proximity ripple) to avoid per-instance churn.citeturn3search0
- When unique material tweaks are required per agent (e.g., turtle palette swaps, duel highlights), ensure the material resource has **Local to Scene** enabled or duplicate it so per-instance parameters don’t bleed across instances.citeturn12search11
- Prefer per-instance shader uniforms for light-weight offsets (e.g., hue shifts per turtle) instead of duplicating entire shader materials.citeturn3search0

## Sprites & Art Pipeline
- Set the project-wide texture filter to `Nearest` (Rendering → Textures → Default Texture Filter) and override per-node only when smooth scaling is intentional.citeturn4search0
- Keep imported sprite sheets on Lossless compression for crisp pixels; adjust only when targeting VRAM-constrained platforms.citeturn4search3
- Align viewport size and stretch mode to integer scaling (e.g., 640×360 base, CanvasItems mode, integer scaling) to prevent shimmering during camera pans.citeturn4search6
- Store raw art in `assets/` with exported textures alongside their consuming scenes to match the existing layout and ease instancing.

## Debugging & Tooling
- Retain `_debug_dump_world()` for deterministic snapshots; consider toggling it via an `InputMap` action (already reserved as `debug_dump`) to avoid editor console spam in release builds.
- Use Godot’s built-in visibility debugging (`visible_collision_shapes`) when validating hills and trees, but rely on the occupancy printout to confirm logic matches visuals.

## Extension Checklist
- New agent types should expose: exported config resource, grid-aware `set_grid_position`, and signals for notable state changes (e.g., `interaction_started`).
- Before committing shader changes, verify parameters are surfaced in the inspector and documented in this file to guide designers.
- Update this guide whenever you introduce new art pipelines (e.g., sprite batching, normal maps) or global systems (e.g., fog of war) to keep onboarding fast.

