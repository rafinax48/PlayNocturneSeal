shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, unshaded;

// Single-Draw-Call Vertex-Shader Animated Fountain Droplets, Splashes & Base Mist (MultiMeshInstance3D)
// INSTANCE_CUSTOM: x = phase [0..1], y = angle [0..TAU], z = kind (0=upper jet drop, 0.5=pool splash, 1.0=base mist), w = speed

varying float v_kind;
varying float v_life;

void vertex() {
	float phase = INSTANCE_CUSTOM.x;
	float ang   = INSTANCE_CUSTOM.y;
	float kind  = INSTANCE_CUSTOM.z;
	float spd   = max(0.35, INSTANCE_CUSTOM.w);

	float t = fract(TIME * spd + phase);
	v_kind = kind;
	v_life = t;

	vec3 offset = vec3(0.0);
	float sz = 0.06;

	if (kind < 0.25) {
		// Upper arcing jet droplets falling from finial (y=2.24) into wide upper catch basin (r=0.52, y=1.46)
		float r = 0.06 + t * 0.46;
		float y = 2.24 + 0.44 * t - 1.22 * t * t;
		offset = vec3(cos(ang) * r, y, sin(ang) * r);
		sz = 0.068 * (1.0 - 0.20 * t);
	} else if (kind < 0.75) {
		// Bouncing splash droplets leaping upward & outward from the 8 lower pool impact points (r=0.84, y=0.52)
		float r = 0.84 + t * 0.22;
		float y = 0.52 + 0.80 * t - 1.48 * t * t;
		offset = vec3(cos(ang) * r, max(0.49, y), sin(ang) * r);
		sz = 0.066 * (1.0 - 0.30 * smoothstep(0.65, 1.0, t));
	} else {
		// Subtle quantized mist puffs rising gently around cascade impact ring
		float r = 0.80 + sin(t * 3.14159 + ang) * 0.08;
		float y = 0.56 + t * 0.38;
		offset = vec3(cos(ang) * r, y, sin(ang) * r);
		sz = 0.24 + 0.14 * t;
	}

	// Camera-facing billboard right in vertex shader (100% gl_compatibility OpenGL 3.3 safe)
	vec3 cam_right = vec3(INV_VIEW_MATRIX[0].x, INV_VIEW_MATRIX[0].y, INV_VIEW_MATRIX[0].z);
	vec3 cam_up    = vec3(INV_VIEW_MATRIX[1].x, INV_VIEW_MATRIX[1].y, INV_VIEW_MATRIX[1].z);

	vec3 world_pos = (MODEL_MATRIX * vec4(offset, 1.0)).xyz
		+ cam_right * (VERTEX.x * sz)
		+ cam_up * (VERTEX.y * sz);

	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world_pos, 1.0);
}

void fragment() {
	// Quantize droplet/mist sprite to crisp 6x6 pixel grid
	vec2 puv = (floor(UV * 6.0) + 0.5) / 6.0 - vec2(0.5);
	float d = length(puv);

	if (v_kind >= 0.75) {
		// Soft quantized base mist puff
		if (d > 0.46) {
			discard;
		}
		float env = sin(v_life * 3.14159);
		ALBEDO = vec3(0.66, 0.86, 0.99);
		ALPHA = (d < 0.28 ? 0.34 : 0.18) * env;
	} else {
		// Crisp pixel water droplet / splash spark
		if (d > 0.44) {
			discard;
		}
		ALBEDO = (d < 0.24) ? vec3(0.90, 0.97, 1.00) : vec3(0.42, 0.76, 0.96);
		ALPHA = 0.95;
	}
}
