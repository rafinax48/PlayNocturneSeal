shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;

// Tahap 17B-Portal: Crisp 64x64 Pixel-Art Ground Arcane Rune Circle (distinct from vertical vortex!)

uniform vec3 rune_dim    : source_color = vec3(0.42, 0.22, 0.76);
uniform vec3 rune_bright : source_color = vec3(0.76, 0.60, 0.96);
uniform vec3 rune_silver : source_color = vec3(0.92, 0.90, 0.98);
uniform float time_scale : hint_range(0.1, 3.0) = 1.0;

void fragment() {
	// Crisp 64x64 pixel grid
	vec2 q = (floor(UV * 64.0) + 0.5) / 64.0;
	vec2 c = q - vec2(0.5);
	float r = length(c);
	if (r > 0.49) {
		discard;
	}
	float ang = atan(c.y, c.x);
	float t = TIME * time_scale;
	float pulse = 0.84 + 0.16 * sin(t * 2.4);

	// 1. Outer double border ring (r ~ 0.45 and 0.37) + 16 rotating pixel glyph ticks between them
	float ring_out_a = step(abs(r - 0.455), 0.014);
	float ring_out_b = step(abs(r - 0.365), 0.012);
	float glyph_band = step(0.382, r) * step(r, 0.440);
	float glyph_seg = fract((ang + t * 0.28) / 6.2831853 * 16.0);
	float glyph_pat = step(0.24, glyph_seg) * step(glyph_seg, 0.76);
	float glyph_bar = step(0.405, r) * step(r, 0.422) * step(0.15, glyph_seg) * step(glyph_seg, 0.85);
	float outer_glyphs = glyph_band * max(glyph_pat * step(0.42, fract(glyph_seg * 3.0)), glyph_bar);

	// 2. Counter-rotating inner octagonal arcane seal (r ~ 0.26)
	float a_in = ang - t * 0.42;
	float oct_ang = mod(a_in, 0.785398) - 0.392699;
	float oct_r = r * cos(oct_ang);
	float oct_line = step(abs(oct_r - 0.255), 0.013);
	// 8 radial moon-seal spokes linking inner ring to octagon corners
	float spoke_ang = abs(mod(a_in + 0.392699, 0.785398) - 0.392699);
	float spokes = step(spoke_ang, 0.045) * step(0.14, r) * step(r, 0.36);

	// 3. Inner crescent/moon core ring (r ~ 0.13)
	float ring_core = step(abs(r - 0.135), 0.014);
	float inner_mist = smoothstep(0.36, 0.05, r) * 0.26;

	float mask = max(max(ring_out_a, ring_out_b), max(outer_glyphs, max(oct_line, max(spokes * 0.8, ring_core))));
	float alpha = clamp(mask * 0.88 + inner_mist, 0.0, 0.94) * pulse;
	if (alpha < 0.06) {
		discard;
	}

	vec3 col = rune_dim;
	if (ring_out_a > 0.5 || ring_core > 0.5) {
		col = rune_silver;
	} else if (outer_glyphs > 0.5 || oct_line > 0.5) {
		col = rune_bright;
	}

	ALBEDO = col * (0.95 + 0.15 * pulse);
	ALPHA = alpha;
}
