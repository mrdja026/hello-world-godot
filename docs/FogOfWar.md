---

## 1. Scene Setup

Create a new scene `Main.tscn`:

```
Main (Node2D)
 ├── Player (Sprite2D)  <-- a placeholder sprite (circle, square, etc.)
 └── Fog   (ColorRect)  <-- covers the screen, shader applied
```

- Set **Fog → ColorRect → Layout → Full Rect** so it covers the viewport.
- Attach the shader (below) to the Fog.
- Attach the `Player.gd` script to the Player.
- Attach the `Main.gd` script to the root to update the shader.

---

## 2. Player Movement Script (`Player.gd`)

```gdscript
extends Sprite2D

@export var speed: float = 200.0

func _process(delta: float) -> void:
    var dir = Vector2.ZERO
    if Input.is_action_pressed("ui_right"):
        dir.x += 1
    if Input.is_action_pressed("ui_left"):
        dir.x -= 1
    if Input.is_action_pressed("ui_down"):
        dir.y += 1
    if Input.is_action_pressed("ui_up"):
        dir.y -= 1

    if dir != Vector2.ZERO:
        dir = dir.normalized()
    position += dir * speed * delta
```

👉 Make sure you have `ui_up`, `ui_down`, `ui_left`, `ui_right` set up in **Project Settings → Input Map**.

---

## 3. Shader for Fog (`fog_shader.shader`)

```glsl
shader_type canvas_item;

uniform vec2 player_pos;
uniform float radius : hint_range(50.0, 500.0) = 200.0;
uniform float softness : hint_range(0.1, 1.0) = 0.5;

void fragment() {
    // Convert to screen position
    vec2 screen_uv = FRAGCOORD.xy;
    float dist = distance(screen_uv, player_pos);

    // Smooth falloff
    float factor = smoothstep(radius, radius * (1.0 + softness), dist);

    // Fog color (black with alpha fade)
    COLOR = vec4(0.0, 0.0, 0.0, factor);
}
```

- `radius` = how far the player can see (bright circle).
- `softness` = how soft the transition is (bigger → smoother edge).

---

## 4. Main Script (`Main.gd`)

```gdscript
extends Node2D

@onready var player = $Player
@onready var fog = $Fog

func _process(delta: float) -> void:
    var mat = fog.material
    if mat and mat is ShaderMaterial:
        var shader = mat as ShaderMaterial
        shader.set_shader_parameter("player_pos", player.global_position)
```

---

✅ When you run the scene:

- The player moves around with arrow keys.
- A bright circle follows them.
- Darkness increases smoothly with distance (Euclidean falloff).
- You can tweak `radius` and `softness` in the inspector.

---
