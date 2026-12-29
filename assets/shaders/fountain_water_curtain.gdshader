shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

// Quantized HD-2D Pixel-Art Vertical Scrolling Water Curtain & Arcing Jets (gl_compatibility safe)
// UV.y = 0 at top spout/lip, UV.y = 1 at bottom splash impact.

uniform float scroll_speed : hint_range(0.5, 4.0) = 1.55;
uniform vec2 pixel_dims = vec2(20.0, 28.0);

float hash21(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

void fragment() {
	// Discrete vertical scrolling pixel coordinates (Nearest quantized look, zero blur!)
	float scroll_px = floor(TIME * scroll_speed * pixel_dims.y);
	vec2 cell = vec2(floor(UV.x * pixel_dims.x), floor(UV.y * pixel_dims.y) - scroll_px);

	// Column-coherent vertical water streaks + traveling foam droplets
	float col_seed = hash21(vec2(cell.x, 3.0));
	float streak_wave = hash21(vec2(cell.x, floor(cell.y * 0.35)));
	float droplet_spark = hash21(cell);

	float top_lip = step(UV.y, 0.12) * step(0.30, streak_wave);
	float bot_splash = step(0.86, UV.y) * step(0.38, hash21(vec2(cell.x, floor(TIME * 8.0) + cell.y)));

	// Edge taper along horizontal ribbon edges so individual curtains look sculpted
	float edge_x = abs(UV.x - 0.5) * 2.0;
	float body_mask = step(edge_x, 0.90 - 0.20 * step(0.60, hash21(vec2(cell.x, cell.y * 0.5))));

	float val = 0.24 + streak_wave * 0.46 + top_lip * 0.26 + bot_splash * 0.28 + step(0.82, droplet_spark) * 0.30;
	val *= (0.78 + 0.28 * col_seed);

	// Strictly quantized 4-tone nocturnal water palette
	vec3 col_dark = vec3(0.11, 0.27, 0.48);
	vec3 col_mid  = vec3(0.24, 0.52, 0.76);
	vec3 col_foam = vec3(0.52, 0.78, 0.94);
	vec3 col_hi   = vec3(0.80, 0.94, 1.00);

	vec3 col = col_dark;
	float alpha = 0.0;
	if (body_mask > 0.5) {
		if (val > 0.88) {
			col = col_hi;
			alpha = 0.92;
		} else if (val > 0.64) {
			col = col_foam;
			alpha = 0.78;
		} else if (val > 0.40) {
			col = col_mid;
			alpha = 0.56;
		} else if (val > 0.26) {
			col = col_dark;
			alpha = 0.34;
		}
	}

	if (alpha < 0.05) {
		discard;
	}
	ALBEDO = col;
	ALPHA = alpha;
}
