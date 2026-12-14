shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

uniform vec4 base_color : source_color = vec4(0.18, 0.58, 1.0, 0.85);
uniform vec4 tip_color : source_color = vec4(1.0, 0.65, 0.20, 0.55);
uniform float speed = 7.5;
uniform float phase_offset = 0.0;

void vertex() {
	float h = clamp(1.0 - UV.y, 0.0, 1.0);
	float sway_x = sin(TIME * speed + phase_offset + VERTEX.y * 42.0) * 0.0035 * h;
	float sway_z = cos(TIME * (speed * 1.17) + phase_offset) * 0.003 * h;
	VERTEX.x += sway_x;
	VERTEX.z += sway_z;
}

void fragment() {
	float h = clamp(1.0 - UV.y, 0.0, 1.0);
	float flicker = 0.85 + 0.15 * sin(TIME * 22.0 + phase_offset + UV.y * 8.0);
	vec4 col = mix(base_color, tip_color, pow(h, 1.6));
	float alpha = col.a * (1.0 - pow(h, 2.2)) * flicker;
	ALBEDO = col.rgb * 1.35;
	ALPHA = clamp(alpha, 0.0, 1.0);
}
