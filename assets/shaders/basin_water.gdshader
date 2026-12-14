shader_type spatial;
render_mode cull_back, blend_mix, depth_draw_opaque;

uniform vec4 shallow_color : source_color = vec4(0.76, 0.91, 0.96, 0.34);
uniform vec4 deep_color : source_color = vec4(0.16, 0.44, 0.56, 0.56);
uniform float ripple_age = 10.0;
uniform float ripple_strength = 0.0;
uniform float faucet_flow = 0.0;

void vertex() {
	float r = length(VERTEX.xz);
	float ambient = sin(VERTEX.x * 34.0 + TIME * 2.4) * cos(VERTEX.z * 30.0 - TIME * 2.0) * 0.0005;
	float impact = 0.0;
	if (ripple_age < 2.2 && ripple_strength > 0.001) {
		float wave_front = ripple_age * 0.24;
		float dist = abs(r - wave_front);
		float env = exp(-dist * 24.0) * exp(-ripple_age * 1.6);
		impact = sin((r - wave_front) * 60.0) * 0.0048 * ripple_strength * env;
	}
	if (faucet_flow > 0.01) {
		float r_tap = length(VERTEX.xz - vec2(0.0, -0.08));
		impact += sin(r_tap * 80.0 - TIME * 15.0) * exp(-r_tap * 12.0) * 0.0028 * faucet_flow;
	}
	VERTEX.y += ambient + impact;
}

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float dist = length(centered) * 2.0;

	float w1 = sin(UV.x * 26.0 + TIME * 2.8) * cos(UV.y * 24.0 - TIME * 2.1);
	float w2 = sin((UV.x + UV.y) * 32.0 - TIME * 3.4);
	float ring_wave = 0.0;
	if (ripple_age < 2.2 && ripple_strength > 0.001) {
		float wf = ripple_age * 1.4;
		ring_wave = sin((dist - wf) * 24.0) * exp(-abs(dist - wf) * 5.0) * exp(-ripple_age * 1.6) * ripple_strength;
	}
	if (faucet_flow > 0.01) {
		float d_tap = length(UV - vec2(0.5, 0.30));
		ring_wave += sin(d_tap * 42.0 - TIME * 12.0) * exp(-d_tap * 7.5) * 0.65 * faucet_flow;
	}

	vec3 n_pert = normalize(vec3((w1 + w2) * 0.05 + ring_wave * 0.25, 1.0, (w1 - w2) * 0.05 + ring_wave * 0.25));
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(n_pert, 0.0)).xyz, 0.42));

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	vec3 base = mix(shallow_color.rgb, deep_color.rgb, clamp(0.65 - dist * 0.35, 0.0, 1.0));
	vec3 col = mix(base, vec3(0.95, 0.99, 1.0), fresnel * 0.58 + max(0.0, ring_wave) * 0.26);

	ALBEDO = col;
	ROUGHNESS = 0.03;
	METALLIC = 0.04;
	SPECULAR = 0.95;
	ALPHA = clamp(mix(shallow_color.a, deep_color.a, 0.45 + fresnel * 0.55), 0.28, 0.78);
}
