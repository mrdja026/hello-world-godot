shader_type canvas_item;
render_mode blend_mix, unshaded;

uniform sampler2D height_map : filter_linear;
uniform vec2 height_map_size = vec2(512.0, 512.0);
uniform vec2 world_size = vec2(4096.0, 4096.0);
uniform vec2 grid_size = vec2(64.0, 64.0);
uniform float max_blade_length = 32.0;
uniform vec3 base_color : source_color = vec3(0.12, 0.4, 0.18);
uniform vec3 tip_color : source_color = vec3(0.35, 0.75, 0.35);
uniform float wind_speed = 1.2;
uniform vec2 wind_direction = vec2(0.6, 0.2);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

vec2 wind_offset(vec2 cell_id, float along_blade, float time) {
	float phase = time * wind_speed + cell_id.x * 0.73 + cell_id.y * 0.21 + along_blade * 3.7;
	float sway = sin(phase) * 0.18 + sin(phase * 0.57) * 0.07;
	return normalize(vec2(wind_direction.x, wind_direction.y + 0.001)) * sway * (1.0 - along_blade);
}

void fragment() {
	vec2 uv = UV;
	vec2 scaled_uv = uv * grid_size;
	vec2 cell_id = floor(scaled_uv);
	vec2 local = fract(scaled_uv);
	local.y = 1.0 - local.y;

	float height_factor = texture(height_map, uv).r;
	float blade_top = clamp(height_factor, 0.0, 1.0);

	float along = local.y;
	vec2 offset = wind_offset(cell_id, along, TIME);
	float lateral = abs(local.x - 0.5 - offset.x);
	float width = 0.22 + hash(cell_id) * 0.08;
	float mask = smoothstep(width, width - 0.1, lateral);
	float height_mask = smoothstep(0.0, blade_top, along);
	float alpha = mask * (1.0 - height_mask);

	if (alpha <= 0.001) {
		discard;
	}

	vec3 color = mix(base_color, tip_color, along);
	COLOR = vec4(color, alpha);
}
