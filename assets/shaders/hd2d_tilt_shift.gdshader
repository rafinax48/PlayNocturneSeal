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

	// Lightweight 8-tap dual-ring diagonal kernel (down from 27 taps -> ~3x fewer screen_tex reads).
	// Reuses sampled taps for warm bloom so no separate 6-tap bloom loop runs on sharp pixels.
	const vec2 INNER_RING[4] = vec2[4](
		vec2(-0.707, -0.707), vec2( 0.707, -0.707),
		vec2(-0.707,  0.707), vec2( 0.707,  0.707)
	);
	const vec2 OUTER_RING[4] = vec2[4](
		vec2( 1.000,  0.000), vec2(-1.000,  0.000),
		vec2( 0.000,  1.000), vec2( 0.000, -1.000)
	);

	vec3 sharp_col = texture(screen_tex, uv).rgb;
	vec3 dof_col = sharp_col;
	float inv_thresh = 1.0 / max(0.001, 1.0 - bloom_threshold);
	vec3 bloom_accum = vec3(0.0);

	if (blur_px > 0.08) {
		vec3 accum = sharp_col * 1.5;
		vec2 step_in = SCREEN_PIXEL_SIZE * (blur_px * 0.55);
		vec2 step_out = SCREEN_PIXEL_SIZE * (blur_px * 1.05);
		for (int i = 0; i < 4; i++) {
			vec3 s_in = texture(screen_tex, clamp(uv + INNER_RING[i] * step_in, vec2(0.002), vec2(0.998))).rgb;
			vec3 s_out = texture(screen_tex, clamp(uv + OUTER_RING[i] * step_out, vec2(0.002), vec2(0.998))).rgb;
			accum += s_in + s_out;
			float luma_out = dot(s_out, vec3(0.299, 0.587, 0.114));
			bloom_accum += s_out * (max(0.0, luma_out - bloom_threshold) * inv_thresh);
		}
		dof_col = accum / 9.5;
		bloom_accum *= 0.25;
	} else {
		// Cheap center-band bloom using just 4 diagonal taps
		vec2 b_step = SCREEN_PIXEL_SIZE * 6.0;
		for (int j = 0; j < 4; j++) {
			vec3 s_b = texture(screen_tex, clamp(uv + INNER_RING[j] * b_step, vec2(0.002), vec2(0.998))).rgb;
			float luma_b = dot(s_b, vec3(0.299, 0.587, 0.114));
			bloom_accum += s_b * (max(0.0, luma_b - bloom_threshold) * inv_thresh);
		}
		bloom_accum *= 0.25;
	}

	vec3 warm_bloom = bloom_accum * vec3(1.10, 0.94, 0.72) * bloom_intensity;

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
