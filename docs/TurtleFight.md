# Turtle Fight Overview

The project now implements the full “turtle duel” loop described in the original brief.
This page documents how the exploration map, encounter trigger, and showdown flow are wired
inside the Godot 4 project.

---

## Exploration World

- **Grid**: `scripts/Main.gd` builds a 64×64 grid (`GRID_SIZE`) with 64 px tiles (`CELL_SIZE`).
- **Tiles**:
  - Trees (`Tree.tscn`) block movement.
  - Hills (`Rock.tscn`) can be jumped over; they are treated as “hills” in the docs/UI.
  - Empty tiles are walkable.
- **Player**: `Player.tscn` keeps the animated octopus artwork. Movement and jump logic live in `scripts/Player.gd`.
- **Spawning**:
  - `MIN_TREES`, `MIN_ROCKS`, and `MIN_TURTLES` control forest density. Defaults are 320 trees, 90 hills, 12 turtles.
  - Turtles are instantiated at runtime via `_spawn_turtles()` on empty cells.

---

## Turtle Detection and Trigger

- Every time the player moves (`_move_player_to()`), `_check_for_duel()` scans the active turtle list.
- Distance is calculated in grid space. If the Euclidean distance to any turtle ≤ 2, `_start_duel()` kicks off the showdown.
- During the duel:
  - Player input and the reset button are disabled.
  - The turtle node is removed from the grid (and respawned in place only if the player loses).

---

## Transition & Fade

- `TransitionOverlay` (a full-screen `ColorRect` under `UI/Root`) handles fade-in/out.
- `_fade_overlay(alpha, duration)` tweens its alpha. The sequence is:
  1. Fade to black.
  2. Hide the exploration world.
  3. Spawn the duel overlay.
  4. Fade back to transparent so the duel is visible.
  5. Reverse the process once the duel emits a result.

---

## Duel Scene (`scenes/Duel.tscn`)

- Root `CanvasLayer` controlled by `scripts/DuelController.gd`.
- Components:
  - `DuelCharacterDisplay` (circle for octopus, square for turtle) implements the placeholder visuals.
  - `HealthBar` controls draw background/fill rectangles scaled to HP.
  - `InfoLabel` displays attack narration; `ResultLabel` shows “Victory!” or “Defeat…”.
- Flow handled in `DuelController`:
  1. Characters spawn off-screen and walk to their marks (`_play_walk_in()`).
  2. Turn-based combat runs until one HP hits zero (`_run_combat()`).
  3. Random damage per hit (5–15). Octopus always takes the first turn.
  4. Result text is displayed, followed by a short pause before signalling completion.

---

## Returning to the Map

- `_on_duel_finished(result)` in `Main.gd`:
  - Fades to black, removes the duel overlay, and reveals the world again.
  - If the player lost, `_respawn_turtle_at()` re-adds a turtle on the original tile.
  - Re-enables input and clears duel state flags.

---

## Useful Entry Points

- `scripts/Main.gd` — world generation, movement, encounter triggering, and transition management.
- `scripts/DuelController.gd` — showdown orchestration (walk-in + combat).
- `scripts/Turtle.gd` — minimalist grid-aligned turtle placeholder.
- `scripts/HealthBar.gd` and `scripts/DuelCharacterDisplay.gd` — reusable helpers for the duel UI.

---

Any future tweaks (additional abilities, new enemy types, alternative win/lose behaviour) should hook into the same duel signal/transition path to keep the player experience consistent. Let the main scene handle fades, and keep the duel self-contained inside `DuelController`.
