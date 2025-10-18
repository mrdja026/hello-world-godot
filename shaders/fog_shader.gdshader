shader_type canvas_item;
render_mode blend_mix, unshaded;

// Player screen position supplied by Main.gd each frame
uniform vec2 player_pos = vec2(0.0, 0.0);
// Radius of clear vision in pixels
uniform float radius : hint_range(50.0, 800.0) = 280.0;
// Softness controls how gradually fog darkens past the radius
uniform float softness : hint_range(0.05, 1.5) = 0.6;

void fragment() {
	// FRAGCOORD.xy gives the current pixel in screen space
	float dist = distance(FRAGCOORD.xy, player_pos);

	// smoothstep creates a soft transition between visible and dark areas
	float factor = smoothstep(radius, radius * (1.0 + softness), dist);

	// Black fog with alpha based on distance factor
	COLOR = vec4(0.0, 0.0, 0.0, factor);
}
