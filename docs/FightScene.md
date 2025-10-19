Context

- I already have a working Godot 4.x fight minigame: turn-based (Attack 10–20 dmg, Guard nullifies w/ 2-turn cooldown, Heal +10), minimal bottom UI (1/2/3), HP bars above each character, player left turn first, turtle (NPC) random, auto-exit back to free world on win/lose.
- I also have a free-world scene with 64x64 grid tiles + trees + rocks + octopus/turtle sprites, all drawn in top-down (90°) projection.

Goal

- Reuse the current fight logic and UI as-is.
- Change only the _presentation_ to a “fake side-view” that visually matches the free-world environment by skewing/tilting the existing top-down sprites (no new art).
- The fight should _look_ like it happens “in the same forest” (trees/rocks/tiles behind the fighters), while the fighters face each other left/right.

Deliverables (add/modify files)

1. scenes/FightScene.tscn

   - Nodes:
     FightScene (Node2D)
     ├─ Background (Node2D) # holds the fake side-view world
     │ ├─ Ground (TileMap) # uses the same TileSet as free world
     │ ├─ Props (Node2D) # random trees/rocks
     ├─ Fighters (Node2D)
     │ ├─ PlayerSprite (Sprite2D) # circle or octopus
     │ └─ TurtleSprite (Sprite2D) # square or turtle
     ├─ UI (Control)
     ├─ HpBars (HBoxContainer) # two HP bars/labels (player left, turtle right)
     └─ ActionBar (HBoxContainer) # clickable icons/buttons: Attack(1) Guard(2) Heal(3)
   - Keep existing UI wiring and FightManager hookups. Only reposition visuals to side-view.

2. shaders/skew_tilt_2d.shader

   - A small canvas_item shader that fakes perspective by skewing X with Y and compressing Y slightly.
   - ## Example shader (use these uniforms):

     shader_type canvas_item;

     // Negative = skew left with depth; tune for taste.
     uniform float skew_factor = -0.35;
     // 0..0.5 small vertical compression to imply “depth”.
     uniform float vertical_tilt = 0.15;
     // Raise ground baseline if needed (push up/down).
     uniform float ground_offset = 0.0;

     void vertex() {
     // Shift “ground” up/down a bit (optional).
     VERTEX.y += ground_offset;

     // Fake perspective: skew X based on Y depth.
     VERTEX.x += VERTEX.y \* skew_factor;

     // Slight vertical squash to read as tilted plane.
     VERTEX.y \*= (1.0 - vertical_tilt);
     }

     ***

3. scripts/FightBackground.gd (attach to Background)

   - Responsibilities:

     - Build a small patch of Ground (TileMap) behind fighters using the **same TileSet** as the free world.
     - Instantiate a few tree/rock sprites under Props at random positions.
     - Apply a ShaderMaterial using shaders/skew_tilt_2d.shader to **Ground** and to each **Prop** Sprite2D (material_override).
     - Accept an optional “environment sample” (array of tiles/props around the collision location) passed in via a Dictionary so background can resemble the actual area. If not provided, just randomize N trees/rocks (e.g., 6–10 trees, 2–5 rocks).
     - Expose tweakable exported variables for feel:
       - `tiles_wide: int = 16`, `tiles_high: int = 10` (background patch size)
       - `prop_tree_count_range := Vector2i(6, 10)`
       - `prop_rock_count_range := Vector2i(2, 5)`
       - `skew_factor := -0.35`, `vertical_tilt := 0.15`, `ground_offset := 0.0`
     - Ensure background never overlaps UI. Keep fighters in front (higher z_index).

   - ## Pseudocode outline:

     @tool
     extends Node2D
     @export var tiles_wide := 16
     @export var tiles_high := 10
     @export var skew_factor := -0.35
     @export var vertical_tilt := 0.15
     @export var ground_offset := 0.0
     @export var prop_tree_count_range := Vector2i(6, 10)
     @export var prop_rock_count_range := Vector2i(2, 5)
     @export var tree_scene: PackedScene
     @export var rock_scene: PackedScene
     @export var tile_set: TileSet

     var env_sample: Dictionary = {} # optional: { tiles: [...], props: [...] }

     func \_ready():
     \_setup_materials()
     \_build_ground()
     \_scatter_props()

     func set_environment_sample(sample: Dictionary) -> void:
     env_sample = sample

     func \_setup_materials():
     var shader := load("res://shaders/skew_tilt_2d.shader")
     var mat := ShaderMaterial.new()
     mat.shader = shader
     mat.set_shader_parameter("skew_factor", skew_factor)
     mat.set_shader_parameter("vertical_tilt", vertical_tilt)
     mat.set_shader_parameter("ground_offset", ground_offset)

     $"Ground".tile_set = tile_set
     $"Ground".material = mat

     # Store for props too.

     self.set_meta("skew_mat", mat)

     func \_build_ground():
     var ground: TileMap = $"Ground"
     ground.clear()

     # Center the patch; y=0 is “ground line”. Fighters sit around y≈0..+a bit.

     for y in range(tiles_high):
     for x in range(tiles_wide): # Pick a grass tile from the TileSet; fall back to source_id=0,tile_id=0
     ground.set_cell(0, Vector2i(x - tiles_wide/2, y), 0, Vector2i(0,0))

     func \_scatter_props():
     var mat: ShaderMaterial = self.get_meta("skew_mat")
     var props := $"Props"
     props.free_children()

     var tree_count = randi_range(prop_tree_count_range.x, prop_tree_count_range.y)
     var rock_count = randi_range(prop_rock_count_range.x, prop_rock_count_range.y)

     for i in tree_count:
     var t = tree_scene.instantiate()
     t.position = \_rand_prop_pos()
     t.material_override = mat
     props.add_child(t)

     for i in rock_count:
     var r = rock_scene.instantiate()
     r.position = \_rand_prop_pos()
     r.material_override = mat
     props.add_child(r)

     func \_rand_prop_pos() -> Vector2:

     # Scatter behind fighters; keep within ground width and a mild depth range.

     var x = randf_range(-tiles_wide _ 32.0, tiles_wide _ 32.0)
     var y = randf_range(32.0, tiles_high \* 48.0) # deeper => more skewed
     return Vector2(x, y)

     ***

4. scripts/FightSceneSetup.gd (attach to FightScene root)

   - Responsibilities:
     - Reposition fighters for side-view:
       - PlayerSprite at left (e.g., (-320, 0))
       - TurtleSprite at right (e.g., (+320, 0))
       - Slight vertical offset so feet are near the same “ground line”.
     - Ensure the bottom UI spans width; HP bars above fighters.
     - Keep existing signal wiring to FightManager or duplicate it if needed.
     - Provide a method `configure_environment(sample: Dictionary)` that forwards to `Background.set_environment_sample(sample)` before ready.

5. Keep the fight logic & UI intact

   - DO NOT change damage/guard/heal/cooldowns/AI/exit rules.
   - Only reposition nodes and add the fake-perspective background.

6. Integration points

   - Free world → fight:

     - When player collides with a turtle, pass an optional `environment_sample` (nearby tiles/props) to FightScene:
       Example (pseudocode in free world):
       ***
       var sample := {
       "tiles": /_ serialize a small area around collision _/,
       "props": /_ trees/rocks near that area _/
       }
       var fight = load("res://scenes/FightScene.tscn").instantiate()
       fight.call("configure_environment", sample)
       get_tree().change_scene_to_packed(fight.packed_scene) # or scene-stack pattern
       ***
     - If serialization is too much, skip it; FightBackground will randomize props.

   - Depth & draw order:
     - Set Background.z_index = 0, Fighters.z_index = 1, UI on a CanvasLayer or higher z so it’s always on top.
     - Ensure shaders apply only to Background/Props/Ground, not UI or Fighters.

7. Visual tuning

   - Provide a small helper in the Inspector to tweak:
     - skew_factor (-0.5..0.0), vertical_tilt (0.0..0.3), ground_offset (-32..+32)
   - Let me quickly adjust values at runtime (tool script ok).

8. Performance & polish
   - Keep the background patch modest (e.g., 16x10 tiles).
   - Reuse my existing Tree and Rock scenes/sprites from the free world.
   - Optional: Parallax2D with two layers of faint tree silhouettes using the same shader for a subtle depth feel (low alpha).

Outcome

- When the fight scene opens, it now shows my world assets “behind” the combatants in a fake side-view created by a simple skew/tilt shader.
- Fighters and UI remain exactly the same mechanically; only the presentation changes.
