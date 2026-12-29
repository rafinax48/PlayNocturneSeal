shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;

// Tahap 17B-Portal: Crisp 16-bit HD-2D Pixel-Art Quantized Gothic Arch Vortex
// Quantized 56x68 pixel grid + 5-step nocturnal violet-to-moon-silver palette (NO smooth airbrush pinwheel!)

uniform vec3 col_abyss   : source_color = vec3(0.08, 0.04, 0.16);
uniform vec3 col_plum    : source_color = vec3(0.28, 0.12, 0.48);
uniform vec3 col_violet  : source_color = vec3(0.52, 0.28, 0.84);
uniform vec3 col_lilac   : source_color = vec3(0.72, 0.56, 0.94);
uniform vec3 col_silver  : source_color = vec3(0.84, 0.78, 0.96);
uniform float time_scale : hint_range(0.1, 3.0) = 1.0;

void fragment() {
	// Quantize UV to crisp 56x68 pixel grid (32 px/m matched to 3D arch opening!)
	vec2 q = (floor(UV * vec2(56.0, 68.0)) + 0.5) / vec2(56.0, 68.0);
	float t = TIME * time_scale;

	// Gothic pointed-arch mask: straight sides below y=0.44, pointed ogee/gothic arch above
	float x = (q.x - 0.5) * 2.0; // -1..1
	float y = 1.0 - q.y;         // 0=bottom, 1=top
	float arch_half_w = 0.88;
	if (y > 0.44) {
		float ay = (y - 0.44) / 0.54; // 0..1 to apex
		arch_half_w = 0.88 * sqrt(max(0.0, 1.0 - ay * ay * 1.04));
		// Slight gothic point pinch near top
		arch_half_w *= (1.0 - 0.18 * ay * ay);
	}
	float dist_edge = arch_half_w - abs(x);
	if (dist_edge < 0.0 || y < 0.03 || y > 0.97) {
		discard;
	}

	// Polar coordinates around arch heart (0.5, 0.48)
	vec2 c = vec2(q.x - 0.5, (q.y - 0.52) * 1.18);
	float r = length(c);
	float ang = atan(c.y, c.x);

	// Dual counter-swirling quantized arcane vortex + subtle radial ripples
	float swirl1 = sin(ang * 5.0 - r * 20.0 + t * 2.3) * 0.5 + 0.5;
	float swirl2 = sin(ang * 3.0 + r * 14.0 - t * 1.5) * 0.5 + 0.5;
	float ripple = sin(r * 28.0 - t * 3.2) * 0.5 + 0.5;
	float pulse = 0.90 + 0.10 * sin(t * 2.4);

	float core = clamp(1.0 - r * 2.15, 0.0, 1.0);
	float rim_spark = smoothstep(0.10, 0.0, dist_edge) * (0.55 + 0.45 * sin(y * 24.0 - t * 3.8));

	float energy = (swirl1 * 0.44 + swirl2 * 0.28 + ripple * 0.16) * (0.55 + 0.65 * core) + core * 0.52 + rim_spark * 0.42;
	energy *= pulse;

	// Discrete 5-step pixel-art palette quantization
	vec3 col;
	if (energy < 0.28) {
		col = col_abyss;
	} else if (energy < 0.48) {
		col = col_plum;
	} else if (energy < 0.68) {
		col = col_violet;
	} else if (energy < 0.86) {
		col = col_lilac;
	} else {
		col = col_silver;
	}

	float alpha = (dist_edge < 0.05) ? 0.72 : 0.92;
	if (y < 0.09) {
		alpha *= smoothstep(0.03, 0.09, y);
	}

	ALBEDO = col;
	ALPHA = alpha;
}
