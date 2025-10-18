### Prompt (Revised)

We replaced the original shader-based overlay with Godot’s lighting pipeline:

> Explain how to replicate a **2D fog-of-war** in Godot 4 using `CanvasModulate` plus one or more `Light2D` nodes.  
> Cover:
> - Scene hierarchy changes (`CanvasModulate` under the main scene, light on the player).  
> - How the light’s texture/scale controls visible radius.  
> - Tips for adding extra lights (companions, torches) or multi-layer fog.  
> - When you might still prefer a custom shader (e.g. for persistent exploration masks).  
>
> Output: concise setup instructions and code snippets that create or configure the `Light2D` texture and keep it synced with cell size.

---
