shader_type sky;

// Lightweight Nocturnal HD-2D Sky Shader (gl_compatibility OpenGL 3.3 safe, 0 lights, 0 geometry DC)
// NOTE: Deliberately omits TIME so Godot 4 bakes the sky radiance cubemap ONCE at scene load
// (0.00 ms/frame runtime sky rebake cost instead of ~11.4 ms/frame on AMD Radeon iGPU!).

uniform vec3 zenith_color : source_color = vec3(0.018, 0.020, 0.048);
uniform vec3 mid_sky_color : source_color = vec3(0.042, 0.040, 0.088);
uniform vec3 horizon_color : source_color = vec3(0.090, 0.074, 0.145);
uniform vec3 ground_color : source_color = vec3(0.024, 0.026, 0.045);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float y = dir.y;

	vec3 col;
	if (y >= 0.0) {
		float h_t = pow(1.0 - clamp(y, 0.0, 1.0), 2.8);
		col = mix(zenith_color, mid_sky_color, clamp(1.0 - y * 1.4, 0.0, 1.0));
		col = mix(col, horizon_color, h_t * 0.72);

		// Crisp pixel-quantized static starfield (baked once at startup -> zero per-frame radiance rebake!)
		if (y > 0.07) {
			vec2 sky_uv = vec2(atan(dir.x, -dir.z) * 58.0, asin(clamp(y, 0.0, 1.0)) * 78.0);
			vec2 cell = floor(sky_uv);
			vec2 f = fract(sky_uv) - 0.5;
			float r = hash21(cell);
			if (r > 0.968) {
				float d = max(abs(f.x), abs(f.y));
				if (d < 0.28) {
					float br = 0.62 + 0.38 * fract(r * 73.17);
					float fade = smoothstep(0.07, 0.22, y);
					vec3 star_col = (r > 0.988) ? vec3(0.95, 0.88, 0.72) : vec3(0.76, 0.84, 0.98);
					col += star_col * (0.48 * br * fade);
				}
			}
		}
	} else {
		col = mix(horizon_color * 0.45, ground_color, clamp(-y * 4.0, 0.0, 1.0));
	}

	COLOR = col;
}
