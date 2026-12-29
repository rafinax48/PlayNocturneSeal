shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;

// Tahap 17B-Portal: Single-Draw-Call Vertex-Shader Arcane Rune Sparks & Brazier Embers (28 instances)
// INSTANCE_CUSTOM: x = phase [0..1], y = angle [0..TAU], z = kind (0=portal spiral mote, 0.5=left brazier, 1.0=right brazier), w = speed

varying float v_kind;
varying float v_life;

void vertex() {
	float phase = INSTANCE_CUSTOM.x;
	float ang   = INSTANCE_CUSTOM.y;
	float kind  = INSTANCE_CUSTOM.z;
	float spd   = max(0.22, INSTANCE_CUSTOM.w);

	float t = fract(TIME * spd + phase);
	v_kind = kind;
	v_life = t;

	vec3 offset = vec3(0.0);
	float sz = 0.075;

	if (kind < 0.25) {
		// Rising arcane rune sparks spiraling from ground rune circle up into the gothic arch
		float a = ang + t * 2.2;
		float rad = mix(1.45, 0.55, t) + sin(t * 6.28318 + ang) * 0.16;
		float y = 0.32 + t * 3.15;
		offset = vec3(cos(a) * rad, y, sin(a) * rad * 0.35 + 0.12);
		sz = 0.085 * sin(t * 3.14159);
	} else {
		// Rising warm-violet embers above the 2 flanking braziers at (+-2.15, 0.98, 0.48)
		float side = (kind < 0.75) ? -1.0 : 1.0;
		float swirl_x = cos(ang + t * 4.0) * (0.10 + 0.12 * t);
		float swirl_z = sin(ang + t * 4.0) * (0.10 + 0.12 * t);
		offset = vec3(side * 2.15 + swirl_x, 0.98 + t * 1.15, 0.48 + swirl_z);
		sz = 0.072 * (1.0 - 0.55 * t);
	}

	vec3 cam_right = vec3(INV_VIEW_MATRIX[0].x, INV_VIEW_MATRIX[0].y, INV_VIEW_MATRIX[0].z);
	vec3 cam_up    = vec3(INV_VIEW_MATRIX[1].x, INV_VIEW_MATRIX[1].y, INV_VIEW_MATRIX[1].z);

	vec3 world_pos = (MODEL_MATRIX * vec4(offset, 1.0)).xyz
		+ cam_right * (VERTEX.x * sz)
		+ cam_up * (VERTEX.y * sz);

	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world_pos, 1.0);
}

void fragment() {
	// Crisp 4x4 pixel diamond spark
	vec2 p = abs((floor(UV * 4.0) + 0.5) / 4.0 - vec2(0.5));
	float d = p.x + p.y;
	if (d > 0.48) {
		discard;
	}
	float env = sin(v_life * 3.14159);
	if (v_kind < 0.25) {
		ALBEDO = (d < 0.22) ? vec3(0.94, 0.92, 1.0) : vec3(0.66, 0.40, 0.98);
	} else {
		ALBEDO = (d < 0.22) ? vec3(1.0, 0.88, 0.62) : vec3(0.86, 0.42, 0.82);
	}
	ALPHA = clamp(env * 1.15, 0.0, 0.95);
}
