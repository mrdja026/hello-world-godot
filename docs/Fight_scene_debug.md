You are a Godot 4.x debugging assistant.  
We recently replaced the procedural fight backdrop with a static, prebuilt scene.  
Inspect the following files for issues that would prevent the fight scene from rendering correctly:

- scenes/FightScene.tscn
- scripts/Main.gd
- scripts/fight/FightSceneController.gd
- scripts/fight/FightBackground.gd
- scripts/fight/FightAvatarSprite.gd
- scripts/fight/FightSceneSetup.gd
- shaders/skew_tilt_2d.gdshader

Checklist (static background version):

1. Parse/compile errors  
   - Ensure every script avoids typed `const preload(...)` patterns that Godot 4 rejects.  
   - Confirm indentation (no stray tabs).  
   - Verify each `class_name` matches how it’s referenced elsewhere.

2. Scene tree consistency (`scenes/FightScene.tscn`)  
   - The background should contain:
     - `Background/Sky` (Node2D) → child `Polygon2D` for the gradient sky.  
     - `Background/FarHills` (Node2D) → child `Polygon2D` for distant hills.  
     - `Background/Ground` (Node2D) → child `Polygon2D` for horizon ground plane.  
     - `Background/MidForest` (Node2D) → children representing tree silhouettes (Polygon2D or instanced sprites).  
     - `Background/ForegroundGrass` (Node2D) → child `Polygon2D` covering ~half the fighters.  
   - Fighters:
     - `Fighters/PlayerSprite` and `Fighters/TurtleSprite` (AnimatedSprite2D) using the `FightAvatarSprite` script.  
   - UI branch (CanvasLayer) with health bars, buttons, labels, matching controller paths.

3. Background script (`scripts/fight/FightBackground.gd`)  
   - Should not rely on procedural random scatter; instead, confirm it loads the static nodes and positions them.  
   - Check any exported references point to existing nodes (e.g., `$Sky`).  
   - Ensure it doesn’t call now-removed functions like `_populate_mid_forest()` if the nodes are prebuilt.

4. Preload paths  
   - Confirm `Main.gd` preloads `scenes/FightScene.tscn`.  
   - Ensure any sprite/shader preloads in avatar/background scripts still point to valid files.  
   - Verify shader resource (`skew_tilt_2d.gdshader`) is actually used where expected; if no longer needed, mark that.

5. Avatar sprites (`FightAvatarSprite.gd`)  
   - AnimatedSprite2D nodes must have valid sprite frame directories and at least one frame.  
   - Check exported `frames_dir` points to existing assets and animations use `"idle"` (or adjust).

6. Controller/setup integration  
   - `FightSceneController.gd` should resolve all `$...` paths present in `FightScene.tscn`.  
   - `FightSceneSetup.gd` must reference the correct child nodes (`controller_path`, `background_path`).  
   - `Main.gd::_run_duel_sequence()` should instantiate the fight scene, call `start_duel()`, and clean up afterward.

7. Shader  
   - If `skew_tilt_2d.gdshader` is still applied (e.g., to grass), confirm it’s appropriate and doesn’t affect UI.  
   - Otherwise, remove or disable unused shader references.

Deliverable  
- List each concrete problem: describe the issue, give the exact location (file + line), and the fix.  
- End with either “✅ Safe to run” or “⚠️ Still broken” depending on whether the scene should now load cleanly.
