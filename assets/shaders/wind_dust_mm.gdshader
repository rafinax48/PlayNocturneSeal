shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;

// Tahap 17D-1: Lightweight West->East Nocturnal Wind Dust & Pollen Motes (1 MultiMeshInstance3D, 0 lights, shadow OFF)
// Pure vertex-shader animation using INSTANCE_CUSTOM = (phase, speed, drift_amp, size_scale).
// Never uses GPUParticles3D and never touches sky shader!

uniform vec3 wind_bounds_min = vec3(-27.0, -1.2, -19.5);
uniform vec3 wind_bounds_max = vec3(27.0, 4.2, 18.0);
uniform float wind_speed_x = 1.65;
uniform vec3 dust_color_a : source_color = vec3(0.86, 0.84, 0.74);
uniform vec3 dust_color_b : source_color = vec3(0.72, 0.80, 0.90);

varying float v_alpha;
varying float v_mix;

void vertex() {
	float phase = INSTANCE_CUSTOM.r * 6.2831853;
	float spd   = mix(0.65, 1.35, INSTANCE_CUSTOM.g);
	float amp   = mix(0.18, 0.52, INSTANCE_CUSTOM.b);
	float sz    = mix(0.032, 0.062, INSTANCE_CUSTOM.a);

	// Base world spawn from instance transform origin
	vec3 base_pos = MODEL_MATRIX[3].xyz;
	float span_x = wind_bounds_max.x - wind_bounds_min.x;

	// Consistent West -> East (+X) looping drift
	float moved_x = mod((base_pos.x - wind_bounds_min.x) + TIME * wind_speed_x * spd, span_x) + wind_bounds_min.x;
	float wave_y  = sin(TIME * (1.15 * spd) + phase) * amp;
	float wave_z  = cos(TIME * (0.75 * spd) + phase * 1.37) * (amp * 0.65);

	vec3 world_center = vec3(moved_x, base_pos.y + wave_y, base_pos.z + wave_z);

	// Soft edge fade near West/East walls so particles never pop abruptly
	float edge_x = min(moved_x - wind_bounds_min.x, wind_bounds_max.x - moved_x);
	float edge_fade = smoothstep(0.0, 2.5, edge_x);
	float shimmer = 0.62 + 0.38 * sin(TIME * (1.8 * spd) + phase * 2.1);
	v_alpha = 0.34 * edge_fade * shimmer;
	v_mix = INSTANCE_CUSTOM.g;

	// Camera-facing billboard quad in view space (crisp, tiny, never obscures player/NPC/HUD!)
	vec4 view_center = VIEW_MATRIX * vec4(world_center, 1.0);
	view_center.xy += VERTEX.xy * sz;
	POSITION = PROJECTION_MATRIX * view_center;
}

void fragment() {
	// Soft pixel-diamond dust mote
	vec2 p = abs(UV - vec2(0.5)) * 2.0;
	if (p.x + p.y > 0.95) {
		discard;
	}
	vec3 col = mix(dust_color_a, dust_color_b, v_mix);
	ALBEDO = col;
	ALPHA = v_alpha * (1.0 - (p.x + p.y) * 0.35);
}
