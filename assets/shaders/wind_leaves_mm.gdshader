shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;

// Tahap 17D-2: Pixel-Art Nocturnal Teal & Muted-Gold Falling/Drifting Leaves (1 MultiMeshInstance3D, 0 lights, shadow OFF)
// Consistent West->East wind drift + sinusoidal flutter orbit + gentle looping descent + tumbling spin in vertex shader!

uniform vec3 bounds_min = vec3(-26.8, -1.1, -19.0);
uniform vec3 bounds_max = vec3(26.8, 5.2, 17.5);
uniform float wind_speed_x = 1.95;
uniform float fall_speed_y = 0.58;
uniform vec3 leaf_teal_dark  : source_color = vec3(0.14, 0.34, 0.36);
uniform vec3 leaf_teal_light : source_color = vec3(0.24, 0.48, 0.48);
uniform vec3 leaf_gold_muted : source_color = vec3(0.76, 0.58, 0.28);

varying float v_color_id;
varying float v_alpha;

void vertex() {
	float phase = INSTANCE_CUSTOM.r * 6.2831853;
	float spd   = mix(0.75, 1.30, INSTANCE_CUSTOM.g);
	float col_t = INSTANCE_CUSTOM.b;
	float sz    = mix(0.095, 0.145, INSTANCE_CUSTOM.a);

	vec3 base_pos = MODEL_MATRIX[3].xyz;
	float span_x = bounds_max.x - bounds_min.x;
	float span_y = bounds_max.y - bounds_min.y;

	// West -> East (+X) drift + sinusoidal lateral flutter + gentle downward loop
	float wx = mod((base_pos.x - bounds_min.x) + TIME * wind_speed_x * spd, span_x) + bounds_min.x;
	float wy = mod((base_pos.y - bounds_min.y) - TIME * fall_speed_y * spd, span_y) + bounds_min.y;
	float flutter_x = sin(TIME * (2.6 * spd) + phase) * 0.28;
	float flutter_z = cos(TIME * (2.1 * spd) + phase * 1.31) * 0.34;
	float flutter_y = sin(TIME * (3.4 * spd) + phase * 0.8) * 0.10;

	vec3 world_center = vec3(wx + flutter_x, wy + flutter_y, base_pos.z + flutter_z);

	// Smooth fade near top spawn, bottom ground landing, and West/East walls
	float fade_x = smoothstep(0.0, 2.2, min(wx - bounds_min.x, bounds_max.x - wx));
	float fade_y = smoothstep(0.0, 0.55, wy - bounds_min.y) * smoothstep(0.0, 0.65, bounds_max.y - wy);
	v_alpha = 0.88 * fade_x * fade_y;
	v_color_id = col_t;

	// Tumbling leaf rotation in view-plane + slight foreshortening tilt
	float spin = TIME * (2.8 * spd) + phase;
	float tilt = 0.45 + 0.55 * abs(cos(TIME * (3.6 * spd) + phase * 1.7));
	float cs = cos(spin);
	float sn = sin(spin);
	vec2 vxy = vec2(VERTEX.x * sz, VERTEX.y * sz * tilt);
	vec2 rxy = vec2(vxy.x * cs - vxy.y * sn, vxy.x * sn + vxy.y * cs);

	vec4 view_center = VIEW_MATRIX * vec4(world_center, 1.0);
	view_center.xy += rxy;
	POSITION = PROJECTION_MATRIX * view_center;
}

void fragment() {
	// Crisp 6x6 pixel-quantized leaf silhouette (tapered pointed oval + center midrib!)
	vec2 q = (floor(UV * 6.0) + 0.5) / 6.0;
	vec2 p = (q - vec2(0.5)) * 2.0;
	float leaf_shape = abs(p.x) * 0.88 + abs(p.y) * 1.18;
	if (leaf_shape > 0.96) {
		discard;
	}
	vec3 base_c = (v_color_id > 0.72) ? leaf_gold_muted : mix(leaf_teal_dark, leaf_teal_light, step(0.40, v_color_id));
	// Crisp 1-pixel lighter midrib accent
	float rib = step(abs(p.y), 0.18) * step(abs(p.x), 0.65);
	ALBEDO = mix(base_c, base_c * 1.24, rib);
	ALPHA = v_alpha;
}
