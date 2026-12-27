shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear;

uniform float focus_center : hint_range(0.25, 0.75) = 0.52;
uniform float focus_band : hint_range(0.08, 0.40) = 0.22;
uniform float top_blur_strength : hint_range(0.0, 14.0) = 2.6;
uniform float bottom_blur_strength : hint_range(0.0, 16.0) = 3.6;
uniform float bloom_threshold : hint_range(0.4, 1.0) = 0.92;
uniform float bloom_intensity : hint_range(0.0, 1.0) = 0.10;
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.34;

void fragment() {
	vec2 uv = SCREEN_UV;
	float dist = uv.y - focus_center;

	float top_blur = smoothstep(focus_band, focus_band + 0.26, max(0.0, -dist)) * top_blur_strength;
	float bottom_blur = smoothstep(focus_band * 0.80, focus_band + 0.22, max(0.0, dist)) * bottom_blur_strength;
	float blur_px = max(top_blur, bottom_blur);

	// Dual-ring 20-tap Poisson disc bokeh offsets (inner 10 + outer 10)
	const vec2 POISSON_INNER[10] = vec2[10](
		vec2(-0.326, -0.406), vec2(-0.840, -0.074), vec2(-0.696,  0.457),
		vec2(-0.203,  0.621), vec2( 0.962, -0.195), vec2( 0.473, -0.480),
		vec2( 0.519,  0.767), vec2( 0.185, -0.893), vec2( 0.507,  0.064),
		vec2(-0.792, -0.598)
	);
	const vec2 POISSON_OUTER[10] = vec2[10](
		vec2( 0.896,  0.412), vec2(-0.322, -0.933), vec2(-0.118,  0.945),
		vec2( 0.742, -0.668), vec2(-0.924,  0.285), vec2( 0.284,  0.920),
		vec2(-0.562, -0.812), vec2( 0.965, -0.025), vec2(-0.640,  0.725),
		vec2( 0.045, -0.985)
	);

	const vec2 BLOOM_RING[6] = vec2[6](
		vec2( 1.000,  0.000), vec2( 0.500,  0.866), vec2(-0.500,  0.866),
		vec2(-1.000,  0.000), vec2(-0.500, -0.866), vec2( 0.500, -0.866)
	);

	vec3 sharp_col = texture(screen_tex, uv).rgb;
	vec3 dof_col = sharp_col;
	vec3 bloom_accum = vec3(0.0);
	float bloom_radius = 6.5 + blur_px * 0.5;

	if (blur_px > 0.05) {
		vec3 accum = sharp_col;
		for (int i = 0; i < 10; i++) {
			vec2 inner_uv = clamp(uv + POISSON_INNER[i] * SCREEN_PIXEL_SIZE * (blur_px * 0.52), vec2(0.002), vec2(0.998));
			accum += texture(screen_tex, inner_uv).rgb;

			vec2 outer_uv = clamp(uv + POISSON_OUTER[i] * SCREEN_PIXEL_SIZE * blur_px, vec2(0.002), vec2(0.998));
			accum += texture(screen_tex, outer_uv).rgb;
		}
		dof_col = accum / 21.0;
	}

	for (int j = 0; j < 6; j++) {
		vec2 bl_uv = clamp(uv + BLOOM_RING[j] * SCREEN_PIXEL_SIZE * bloom_radius, vec2(0.002), vec2(0.998));
		vec3 s_col = texture(screen_tex, bl_uv).rgb;
		float luma = dot(s_col, vec3(0.299, 0.587, 0.114));
		float bright = max(0.0, luma - bloom_threshold) / max(0.001, 1.0 - bloom_threshold);
		bloom_accum += s_col * bright;
	}

	vec3 warm_bloom = (bloom_accum / 6.0) * vec3(1.10, 0.94, 0.72) * bloom_intensity;

	// Warm-filmic HD-2D curve and subtle neutral twilight edge vignette
	vec3 col = dof_col + warm_bloom;
	col = col * vec3(1.03, 1.01, 0.97);
	col = clamp((col - 0.5) * 1.05 + 0.5, vec3(0.0), vec3(1.0));

	vec2 v_delta = (UV - vec2(0.5)) * vec2(1.16, 1.00);
	float vig = smoothstep(0.42, 0.90, length(v_delta));
	vec3 edge_tint = vec3(0.025, 0.020, 0.038);
	col = mix(col, edge_tint, vig * vignette_strength);

	COLOR = vec4(col, 1.0);
}
