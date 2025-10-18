---

## CanvasModulate + Light2D Fog-of-War (Godot 4)

This project now uses Godot’s built-in lighting stack instead of a custom shader overlay. The idea is simple:

1. **Darken the entire world** with a `CanvasModulate`.
2. **Add a `Light2D` on the player** with a radial gradient texture so they “reveal” the area they stand in.

This avoids manual uniform updates, plays nicely with cameras, and scales if you add more light sources (companions, torches, etc.).

---

### 1. Scene Layout (`Main.tscn`)

```
Main (Node2D)
 ├── World (Node2D)
 │    ├── GrassShader (ColorRect)   <-- wind shader for grass
 │    └── GridOverlay (Node2D)      <-- debug grid
 ├── CanvasModulate (CanvasModulate) <-- NEW: darkens the whole viewport
 └── UI (CanvasLayer)
      └── Root (Control)
           └── ResetButton (Button)
```

- `CanvasModulate.color` is set to `Color(0.02, 0.02, 0.02, 1)`. Raise the values if you want less contrast outside the vision radius.
- Keep UI nodes under `UI/Root`; they receive the modulation too, so raise the light’s radius if the button feels too dim.

---

### 2. Player Scene (`Player.tscn`)

```
Player (Node2D)
 ├── AnimatedSprite2D
 ├── Camera2D
 └── VisionLight (Light2D) <-- NEW
```

- `VisionLight.texture` is a radial `GradientTexture2D` (white center fading to transparent).
- `VisionLight.texture_scale` determines how far the player sees. The script keeps it in sync with the grid cell size (64 px → ~2.5 cells radius).
- `Light2D.blend_mode` is set to `ADD` so it lifts the darkness applied by `CanvasModulate`.

---

### 3. Player Script Snippets (`Player.gd`)

Key additions:

```gdscript
@onready var vision_light: Light2D = $VisionLight

func _ready() -> void:
    …
    _ensure_vision_light()

func set_grid_position(cell: Vector2i, new_cell_size: int, travel_type: String = TRAVEL_STEP) -> void:
    …
    _update_light_radius()

func _ensure_vision_light() -> void:
    # Builds a radial gradient texture if none is assigned.
    …

func _update_light_radius() -> void:
    var light_scale := max(float(cell_size) / 64.0 * 2.5, 0.5)
    vision_light.texture_scale = light_scale
```

You can tweak `vision_light.energy` and the multiplier in `_update_light_radius()` to control brightness and radius. If you add companions or torches, give them their own `Light2D` nodes and the CanvasModulate will honor them automatically.

---

### 4. Tips & Extensions

- **Fog layers**: For multi-level brightness (e.g. 3×3 fully visible, 5×5 partially visible), add a second `Light2D` with a larger, dimmer gradient.
- **Static discoveries**: Combine this dynamic light with a `TileMap` mask if you want cells to stay revealed once visited.
- **Performance**: CanvasModulate + Light2D are cheap, handle camera transforms, and require no per-frame uniform updates.

---
