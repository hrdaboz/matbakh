shader_type canvas_item;
// Pixel-accurate interior Rice & Water fill shader for Sahfah soaking bowl ("صحفة النقع").
// Locked mathematically behind the painted front brass rim via sahfah_cavity_mask.png.

uniform sampler2D mask_tex : filter_linear;
uniform sampler2D rice_tex : filter_linear;

uniform float rice_fill : hint_range(0.0, 1.0) = 0.0;
uniform float water_fill : hint_range(0.0, 1.0) = 0.0;
uniform float soak_prog : hint_range(0.0, 1.0) = 0.0;
uniform float ripple_strength : hint_range(0.0, 1.5) = 0.0;
uniform float ripple_phase : hint_range(0.0, 1.0) = 0.0;
uniform float swirl_strength : hint_range(0.0, 1.0) = 0.0;
uniform float swirl_angle = 0.0;

void fragment() {
	vec4 m = texture(mask_tex, UV);
	float cavity = m.a;
	if (cavity < 0.01) {
		COLOR = vec4(0.0);
	} else {
		float bowl_h = m.r;    // 0.0 at bottom floor -> 1.0 at full inner brass rim
		float wall_d = m.g;    // 0.0 near ceramic wall -> 1.0 center

		// 1. Hand-painted Basmati rice mound smoothly rising/filling from bottom center
		float r_vis = clamp(rice_fill, 0.0, 1.0);
		vec4 rice_col = vec4(0.0);
		if (r_vis > 0.01) {
			float sink_y = (1.0 - r_vis) * 0.14;
			vec2 r_uv = (UV - vec2(0.5, 0.45 + sink_y)) / mix(0.52, 1.0, r_vis) + vec2(0.5, 0.45);
			// Gentle underwater liquid refraction shimmer when submerged
			float wave_r = sin(UV.y * 55.0 + TIME * 4.2) * 0.0025 * water_fill;
			rice_col = texture(rice_tex, clamp(r_uv + vec2(wave_r, 0.0), vec2(0.0), vec2(1.0)));
			rice_col.a *= cavity * smoothstep(0.01, 0.12, r_vis);
			// Natural radial darkening near bowl ceramic walls
			rice_col.rgb *= mix(0.84, 1.0, wall_d);
		}

		// 2. Physically grounded rising water volume & translucent meniscus
		vec4 out_col = rice_col;
		if (water_fill > 0.005) {
			vec2 c_uv = (UV - vec2(0.5, 0.46)) * vec2(1.0, 2.05);
			float r_center = length(c_uv);

			// Animated impact ripple & pouring wobble along liquid level
			float ripple_osc = sin(r_center * 30.0 - ripple_phase * 6.28318 * 2.0) * 0.016 * ripple_strength;
			float swirl_osc = sin(atan(c_uv.y, c_uv.x) * 3.0 + swirl_angle) * 0.014 * swirl_strength;
			float level_eff = water_fill + ripple_osc + swirl_osc;

			float wet = smoothstep(bowl_h - 0.022, bowl_h + 0.010, level_eff) * cavity;

			if (wet > 0.005) {
				// True water optical blend: keeps painted bowl floor & submerged grains visibly readable!
				vec3 clear_aqua = vec3(0.55, 0.84, 0.94);
				vec3 milky_starch = vec3(0.90, 0.92, 0.91);
				float milk_amt = soak_prog * smoothstep(0.0, 0.25, r_vis);
				vec3 water_tint = mix(clear_aqua, milky_starch, milk_amt * 0.65);

				// Crisp subtle meniscus line where water surface meets the curved bowl wall
				float edge_band = smoothstep(level_eff - 0.025, level_eff - 0.005, bowl_h)
					* (1.0 - smoothstep(level_eff - 0.002, level_eff + 0.014, bowl_h));

				// Concentric splash ripple highlights
				float ring_wave = sin(r_center * 38.0 - ripple_phase * 6.28318 * 3.0) * 0.5 + 0.5;
				float rip_glint = pow(ring_wave, 4.0) * ripple_strength * 0.30 * (1.0 - smoothstep(0.15, 0.45, r_center));

				// Swirling spoon caustic sheen
				float sp_arm = sin(atan(c_uv.y, c_uv.x) * 3.0 + r_center * 14.0 - swirl_angle);
				float swirl_glint = smoothstep(0.55, 0.98, sp_arm) * swirl_strength * 0.26;

				// Soft window sunlight glint on wet surface
				float glint = smoothstep(0.58, 0.95, sin((UV.x - 0.35) * 8.0 + (UV.y - 0.3) * 5.0 + TIME * 1.1)) * 0.14;

				float water_alpha = wet * mix(0.24, 0.42, milk_amt) + (1.0 - wall_d) * wet * 0.10;
				water_alpha = clamp(water_alpha + edge_band * 0.32 + rip_glint + swirl_glint, 0.0, 0.65);

				vec3 surf_rgb = water_tint + vec3(0.24, 0.28, 0.30) * (edge_band * 0.85 + glint + rip_glint * 1.3 + swirl_glint);

				if (out_col.a > 0.01) {
					// Keep individual submerged rice grains crisp and legible through translucent water
					vec3 wet_rice = out_col.rgb * mix(vec3(0.90, 0.94, 0.96), water_tint, 0.22 + milk_amt * 0.22);
					out_col.rgb = mix(out_col.rgb, mix(wet_rice, surf_rgb, 0.30 + milk_amt * 0.18), wet);
					out_col.a = max(out_col.a, water_alpha);
				} else {
					out_col = vec4(surf_rgb, water_alpha);
				}
			}
		}

		COLOR = out_col;
	}
}
