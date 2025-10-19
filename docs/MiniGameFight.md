Update my existing 2D Godot 4.x game with a new "Fight" minigame scene.

Requirements:

1. **Integration**

   - From the free world scene, when the player (octopus) collides with a Turtle NPC:
     - Switch into the Fight scene.
   - When the fight ends (either player or turtle HP ≤ 0):
     - Return to the free world scene.
     - Remove the defeated turtle if the player won.
     - If the player lost, respawn them at the starting position.

2. **Fight Scene**

   - Minimal 1v1 turn-based duel: Player (circle) vs Turtle (square).
   - Both start with 100 HP.
   - Actions:
     - Attack → deals random 10–20 damage.
     - Guard → nullifies all incoming damage, cooldown = 2 turns.
     - Heal → restore 10 HP, max 100.
   - Resolution rules:
     - Attack vs Attack → both take damage.
     - Guard vs Attack → guard nullifies attack.
     - Guard vs Guard → nothing happens.
     - Heal always applies (unless already at max).
   - Turn order: Player acts first (choose via UI or keys), then Turtle acts randomly.

3. **UI**

   - Minimal Diablo-style:
     - Bottom bar with 3 small clickable icons (Attack, Guard, Heal).
     - Hotkeys (1/2/3) also trigger actions.
     - Show Player HP and Turtle HP as simple text or bars.
     - Grey out the Guard button during cooldown.

4. **Code structure**
   - `FightScene.tscn` → fight layout, icons, HP labels.
   - `FightManager.gd` → handles turn order, cooldowns, applying rules.
   - `PlayerCombat.gd` and `TurtleCombat.gd` → store HP, cooldowns, actions.
   - Transition logic back to free world scene after fight resolves.

Keep the code simple, well-commented, and easy to extend.
