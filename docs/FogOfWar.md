The project no longer uses a fog-of-war overlay.  
We originally prototyped a shader-driven fog, but that system was
removed in favour of the turtle duel experience.  

If you need to reintroduce the fog effect later, the archived shader pipeline
can be found in Git history (look for `fog_shader.gdshader` and the accompanying
ColorRect overlay in `Main.tscn`). For now, all gameplay takes place in a fully
visible grid with encounter-based transitions.
