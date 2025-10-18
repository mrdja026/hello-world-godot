### Prompt

> Generate a Godot 4 project in GDScript that implements a **2D fog-of-war effect** where the brightest part is centered on the moving player, and brightness decreases smoothly with Euclidean distance.
>
> Requirements:
>
> - The scene has a root `Node2D`, a `Player` node (sprite or circle) that moves on a 2D plane with WASD/arrow keys, and a `Fog` node (`ColorRect`) that covers the whole screen.
> - The `Fog` uses a **shader** to calculate per-pixel brightness:
>
>   - At the player’s position, fog is fully transparent (bright).
>   - The further away from the player, the darker it gets, based on Euclidean distance.
>   - Use `smoothstep` for falloff.
>
> - The `Main.gd` script updates the shader uniform `player_pos` with the player’s global position each frame.
> - Include comments in the code.
> - Allow tweaking of `radius` (visibility distance) and `softness` (falloff smoothness) in the inspector.
>
> Output: Full scene setup, player movement script, fog shader code, and main script that ties it together.

---
