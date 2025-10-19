Update my existing 2D Godot 4.x game with a new "Fight" minigame scene.

## Implementation Plan (2025-10-19)
- Clone the existing duel scene into `FightScene.tscn`, keep the walk-in animation block, and layer in the new action bar UI while continuing to reuse the current health bar widgets.
- Replace `DuelController.gd` with a slimmer scene controller that still orchestrates the walk-in/positioning but delegates turn resolution to a new `FightManager.gd`, plus add `PlayerCombat.gd` and `TurtleCombat.gd` scripts to encapsulate HP, guard cooldowns, and allowed actions.
- Build the fight loop so the player selects Attack/Guard/Heal (buttons or keys 1-3), the turtle responds with heuristics (guard when hurt, heal when low, otherwise attack), and resolve outcomes per design while exposing state changes through signals for UI updates.
- Update the world integration so `Main.gd` spawns `FightScene.tscn` in `_run_duel_sequence()` without touching transition fades or event bus publishing, and ensure turtle removal/respawn logic still responds to the duel result.
- Refresh this doc (and `docs/TurtleFight.md` if needed) after implementation with final behaviour notes, then run the fight entry manually to verify transitions, cooldown visuals, and encounter publishing still operate as before.

## Implementation Notes (2025-10-19)
- `FightScene.tscn` keeps the legacy walk-in animation but now anchors an `ActionBar` with buttons and hotkeys (1/2/3) plus a guard cooldown label that greys out the guard button while cooling down.
- `FightSceneController.gd` (new) drives positioning, UI wiring, and fight pacing while delegating rules to `FightManager.gd`; it exposes `start_duel()` so `Main.gd` can keep its existing transition sequence.
- `FightManager.gd` owns turn order, random 10–20 damage rolls, 10 HP heals, two-turn guard cooldowns, and the turtle AI heuristics (heal ≤ 40 HP, guard when safe/low, otherwise attack with a 20% heal variance at ≤ 70 HP).
- `PlayerCombat.gd` and `TurtleCombat.gd` store max HP, current HP, guard cooldown, and last action states so the manager can stay stateless between fights.
- `Main.gd` now instantiates `FightScene.tscn` but otherwise leaves the fade/respawn pipeline untouched, so defeated turtles are removed when the player wins and respawned on defeat.

## Requirements

1. **Integration**

   - From the free world scene, when the player (octopus) collides with a turtle NPC, switch into the fight scene.
   - When the fight ends (either combatant HP ≤ 0):
     - Return to the free world scene.
     - Remove the defeated turtle if the player won.
     - If the player lost, respawn them at the starting position.

2. **Fight Scene**

   - Minimal 1v1 turn-based duel: player (circle) vs turtle (square).
   - Both start with 100 HP.
   - Actions:
     - Attack – deals random 10–20 damage.
     - Guard – nullifies incoming damage, cooldown = 2 turns.
     - Heal – restores 10 HP, capped at 100.
   - Resolution rules:
     - Attack vs Attack – both take damage.
     - Guard vs Attack – guard nullifies the attack.
     - Guard vs Guard – nothing happens.
     - Heal always applies unless already at max HP.
   - Turn order: player acts first (via UI or keys), then turtle acts.

3. **UI**

   - Bottom bar with three clickable icons (Attack, Guard, Heal).
   - Hotkeys (1/2/3) mirror the buttons.
   - Show player HP and turtle HP via labels or bars.
   - Grey out the guard button during cooldown.

4. **Code Structure**
   - `FightScene.tscn` – fight layout, icons, HP labels.
   - `FightManager.gd` – handles turn order, cooldowns, applying rules.
   - `PlayerCombat.gd` and `TurtleCombat.gd` – store HP, cooldowns, actions.
   - Transition logic back to the free world scene after the fight resolves.

Keep the code simple, well-commented, and easy to extend.
