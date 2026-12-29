shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, unshaded;

// Quantized HD-2D Pixel-Art Moonlit Fountain Pool Surface (gl_compatibility safe)
// Concentric animated ripple rings radiating from center stem + 8 cascade splash points.

uniform float ripple_speed : hint_range(0.5, 4.0) = 1.65;
uniform float pixel_grid : hint_range(32.0, 96.0) = 56.0;

void fragment() {
	// Snap UV to crisp pixel grid (no smooth gradients!)
	vec2 puv = (floor(UV * pixel_grid) + 0.5) / pixel_grid;
	vec2 c = puv - vec2(0.5);
	float dist = length(c) * 2.0; // 0 at center, 1 at basin rim

	// Radial ring waves from center spout
	float wave_c = sin(dist * 20.0 - TIME * ripple_speed * 3.2);

	// 8 splash impact points around r = 0.62 in normalized basin space
	float splash_ring = 0.0;
	for (int i = 0; i < 8; i++) {
		float ang = float(i) * 0.78539816; // TAU / 8
		vec2 sp = vec2(cos(ang), sin(ang)) * 0.62;
		float d_sp = length(c * 2.0 - sp);
		float phase = fract(TIME * 0.95 + float(i) * 0.17);
		float ring_r = phase * 0.34;
		float band = 1.0 - smoothstep(0.025, 0.065, abs(d_sp - ring_r));
		float fade = (1.0 - phase);
		splash_ring = max(splash_ring, band * fade);
		// Bright frothy impact dot right where curtain hits water
		if (d_sp < 0.085) {
			splash_ring = max(splash_ring, 0.85);
		}
	}

	// Subtle pixel water-shimmer noise
	float px_hash = fract(sin(dot(floor(UV * pixel_grid), vec2(12.9898, 78.233)) + floor(TIME * 4.0) * 0.37) * 43758.5453);
	float rim_foam = step(0.87, dist) * step(0.45, px_hash);

	float intensity = clamp(0.22 + wave_c * 0.16 + splash_ring * 0.75 + rim_foam * 0.35 + (px_hash - 0.5) * 0.10, 0.0, 1.0);

	// Strictly quantized 4-tone nocturnal blue-white pixel palette
	vec3 col_deep = vec3(0.06, 0.14, 0.27);
	vec3 col_mid  = vec3(0.11, 0.28, 0.49);
	vec3 col_foam = vec3(0.30, 0.62, 0.84);
	vec3 col_peak = vec3(0.72, 0.90, 0.99);

	vec3 col = col_deep;
	if (intensity > 0.76) {
		col = col_peak;
	} else if (intensity > 0.52) {
		col = col_foam;
	} else if (intensity > 0.28) {
		col = col_mid;
	}

	ALBEDO = col;
	ALPHA = 0.92;
}
