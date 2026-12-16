shader_type canvas_item;

uniform vec2 world_offset = vec2(0.0, 0.0);
uniform vec2 viewport_size = vec2(1280.0, 720.0);
uniform float tile_size = 96.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 world_pos = world_offset + (UV - 0.5) * viewport_size;
	vec2 cell = floor(world_pos / tile_size);
	vec2 local = fract(world_pos / tile_size);

	float tile_noise = hash21(cell);
	vec3 stone_a = vec3(0.085, 0.075, 0.135);
	vec3 stone_b = vec3(0.062, 0.055, 0.105);
	vec3 col = mix(stone_b, stone_a, tile_noise);

	// Flagstone bevel & grout seams
	float seam_x = min(local.x, 1.0 - local.x);
	float seam_y = min(local.y, 1.0 - local.y);
	float seam = smoothstep(0.0, 0.032, min(seam_x, seam_y));
	col *= mix(0.45, 1.0, seam);

	// Faint shrine seal circles on scattered large blocks
	vec2 block = floor(world_pos / (tile_size * 4.0));
	vec2 block_uv = fract(world_pos / (tile_size * 4.0)) - 0.5;
	float block_seed = hash21(block + 17.3);
	if (block_seed > 0.72) {
		float dist = length(block_uv);
		float ring_outer = smoothstep(0.012, 0.0, abs(dist - 0.34));
		float ring_inner = smoothstep(0.010, 0.0, abs(dist - 0.23));
		float cross_lines = smoothstep(0.010, 0.0, min(abs(block_uv.x), abs(block_uv.y))) * step(dist, 0.34);
		float sigil = clamp(ring_outer + ring_inner + cross_lines * 0.6, 0.0, 1.0);
		col += vec3(0.16, 0.07, 0.24) * sigil * 0.45;
	}

	COLOR = vec4(col, 1.0);
}
