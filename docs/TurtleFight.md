# Turtle Fight Overview

The project now uses the dedicated `FightScene.tscn` to deliver the octopus-versus-turtle encounter described in the original brief. This page summarises how exploration play hands control to the minigame, how the fight resolves, and where to hook future tweaks.

---

## Exploration World

- **Grid**: `scripts/Main.gd` builds a 64×64 grid (`GRID_SIZE`) with 64 px tiles (`CELL_SIZE`).
- **Tiles**:
  - Trees (`Tree.tscn`) block movement.
  - Hills (`Rock.tscn`) can be jumped over and are treated as hills across the UI/docs.
  - Empty tiles remain walkable.
- **Player**: `Player.tscn` keeps the octopus artwork; movement/jump logic lives in `scripts/Player.gd`.
- **Spawning**:
  - `MIN_TREES`, `MIN_ROCKS`, and `MIN_TURTLES` gate forest density (defaults: 320 / 90 / 12).
  - Turtles are instantiated at runtime via `_spawn_turtles()` on empty cells.

---

## Turtle Detection and Trigger

- Each time the player moves (`_move_player_to()`), `_check_for_duel()` inspects the active turtle list.
- Distances are calculated in grid space; if any turtle is within `encounter_distance` (default `2.0`), `request_duel_with_turtle()` fires.
- During a fight:
  - Player input and the reset button are disabled.
  - The engaged turtle is removed from the occupancy map and freed (respawn only happens if the player loses).

---

## Transition & Fade

- `TransitionOverlay` (under `UI/Root`) handles fades via `_fade_overlay(alpha, duration)`.
- The battle hand-off sequence:
  1. Fade to black.
  2. Hide the exploration world.
  3. Instantiate `FightScene.tscn`.
  4. Fade back to transparent so the arena is visible.
  5. Reverse the process once the fight emits a result.

---

## Fight Scene (`scenes/FightScene.tscn`)

- Root `CanvasLayer` driven by `scripts/fight/FightSceneController.gd`.
- Child helpers:
  - `FightManager` node (`scripts/fight/FightManager.gd`) resolves turn order, cooldowns, damage rolls, and win checks.
  - `PlayerCombat.gd` and `TurtleCombat.gd` store HP, guard cooldown, and the last action for each combatant.
  - `DuelCharacterDisplay.gd` and `HealthBar.gd` are reused for placeholder visuals and HP bars.
  - Bottom `ActionBar` hosts the Attack/Guard/Heal buttons plus hotkeys (1/2/3) and guard cooldown feedback.
- Flow inside the controller:
  1. Characters spawn off-screen, then `_play_walk_in()` animates them to their marks while the action bar stays hidden.
  2. `FightManager.begin_player_turn()` opens the player's action window and exposes which moves are currently legal.
  3. `_handle_player_action()` hands the chosen move to the manager, the turtle responds with heuristics, and the controller animates the outcome (damage shakes, heal text, guard blocks).
  4. Rounds repeat until either HP hits zero, after which the result text displays before control returns to the world.

---

## Turtle AI Heuristics

- Heal for 10 HP (clamped to max) whenever HP ≤ 40 and healing is available.
- Guard whenever the cooldown is ready **and** either the player just guarded or the turtle is at ≤ 60 HP.
- Otherwise attack for 10–20 damage. If healing is available and HP ≤ 70, a 20% random roll may still choose Heal to keep the duel from feeling deterministic.
- Guard uses a two-turn cooldown; the UI greys the button while the player cooldown is active.

---

## Returning to the Map

- `_run_duel_sequence()` in `Main.gd` awaits `FightSceneController.start_duel()`.
- Once the fight emits a result:
  - Fades to black, frees the fight scene, and restores the exploration world.
  - Calls `_respawn_turtle_at()` if the player lost.
  - Re-enables input and publishes the encounter result via `WorldEventAdapter`.

---

## Useful Entry Points

- `scripts/Main.gd` – world generation, movement, encounter triggering, and transition management.
- `scripts/fight/FightSceneController.gd` – arena orchestration (walk-in, UI wiring, message flow).
- `scripts/fight/FightManager.gd` – combat resolution and heuristics.
- `scripts/fight/PlayerCombat.gd` & `scripts/fight/TurtleCombat.gd` – state holders for HP, guarding, and healing.
- `scripts/DuelCharacterDisplay.gd` & `scripts/HealthBar.gd` – shared UI helpers reused by the fight arena.

Extend future combat features by adding actions to `FightManager`, surfacing new availability flags to the controller, and updating `MiniGameFight.md` so designers stay in sync.
