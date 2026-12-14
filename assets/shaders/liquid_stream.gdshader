shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never;

uniform vec4 stream_color : source_color = vec4(0.58, 0.87, 0.97, 0.64);
uniform vec4 highlight_color : source_color = vec4(0.95, 0.99, 1.0, 0.90);
uniform float flow_speed = 6.2;

void vertex() {
	float t = clamp(UV.y, 0.0, 1.0);
	float flutter = sin(TIME * 24.0 + t * 14.0) * 0.0018 * t;
	float pinch = 1.0 - 0.18 * sin(t * 10.0 - TIME * 12.0) * t;
	VERTEX.x = VERTEX.x * pinch + flutter;
	VERTEX.z *= pinch;
}

void fragment() {
	float flow_a = fract(UV.y * 4.5 - TIME * flow_speed);
	float flow_b = fract(UV.y * 7.0 - TIME * (flow_speed * 1.35) + UV.x * 2.0);
	float streak = smoothstep(0.0, 0.25, flow_a) * (1.0 - smoothstep(0.45, 0.95, flow_a));
	float micro_bub = smoothstep(0.70, 0.95, sin(flow_b * 6.2831));
	float fresnel = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.8);

	vec3 col = mix(stream_color.rgb, highlight_color.rgb, clamp(streak * 0.45 + micro_bub * 0.35 + fresnel * 0.55, 0.0, 1.0));
	ALBEDO = col;
	ROUGHNESS = 0.04;
	SPECULAR = 0.95;
	ALPHA = clamp(stream_color.a * (0.62 + streak * 0.32 + fresnel * 0.28), 0.32, 0.88);
}
