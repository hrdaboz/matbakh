shader_type spatial;
render_mode cull_back, blend_mix, depth_draw_opaque;

uniform vec4 liquid_color : source_color = vec4(0.45, 0.78, 0.90, 0.80);
uniform float boil_intensity : hint_range(0.0, 1.0) = 0.0;
uniform float pour_agitation : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	float r = length(VERTEX.xz);
	float calm = sin(VERTEX.x * 36.0 + TIME * 2.2) * cos(VERTEX.z * 36.0 - TIME * 1.9) * 0.0005;
	float boil_wave = sin(r * 62.0 - TIME * (4.5 + boil_intensity * 9.5)) * (boil_intensity * 0.0028);
	float pour_wave = sin(r * 85.0 - TIME * 16.0) * exp(-r * 8.0) * pour_agitation * 0.0042;
	VERTEX.y += calm + boil_wave + pour_wave;
}

void fragment() {
	vec2 p = UV - vec2(0.5);
	float r = length(p) * 2.0;

	// Cellular boil foam & specular surface normal perturbation
	float n1 = sin(UV.x * 28.0 + TIME * 3.8) * cos(UV.y * 28.0 - TIME * 3.2);
	float n2 = sin((UV.x - UV.y) * 42.0 + TIME * 5.4);
	float foam_cells = smoothstep(0.45, 0.92, sin(r * 22.0 - TIME * 4.2) * 0.5 + 0.5) * smoothstep(0.35, 1.0, r);
	float boil_foam = foam_cells * boil_intensity * 0.45 + pour_agitation * smoothstep(0.4, 0.0, r) * 0.35;

	vec3 pert = normalize(vec3((n1 + n2) * (0.04 + boil_intensity * 0.10 + pour_agitation * 0.14), 1.0, (n1 - n2) * (0.04 + boil_intensity * 0.10)));
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(pert, 0.0)).xyz, 0.42));

	float fresnel = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.2);
	vec3 col = mix(liquid_color.rgb, vec3(0.98, 0.97, 0.94), clamp(boil_foam + fresnel * 0.35, 0.0, 0.88));

	ALBEDO = col;
	ROUGHNESS = mix(0.06, 0.24, boil_intensity * 0.45);
	SPECULAR = 0.90;
	ALPHA = clamp(liquid_color.a + fresnel * 0.14 + boil_foam * 0.18, 0.62, 0.96);
}
