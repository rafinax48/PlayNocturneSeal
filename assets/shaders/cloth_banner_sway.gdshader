shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

// Tahap 17D-5: Subtle West->East Wind Cloth Sway for Rampart/Gate Banners, Building Banners & Cloth Awnings (+0 DC!)
// Pinned cleanly at top edge (UV.y = 0) and ripples gently toward bottom hem (UV.y = 1), filter_nearest, shadow OFF.

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_enable;
uniform vec4 albedo_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform vec3 emission_col : source_color = vec3(0.0, 0.0, 0.0);
uniform float emission_energy = 0.0;
uniform float alpha_scissor : hint_range(0.0, 0.9) = 0.0;
uniform vec2 uv_scale = vec2(1.0, 1.0);
uniform float sway_amp = 0.055;
uniform float sway_speed = 2.4;

void vertex() {
	vec3 world_v = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Pin top mounting bar (UV.y == 0 -> weight 0), full gentle ripple near bottom hem (UV.y == 1 -> weight 1)
	float pin = clamp(UV.y, 0.0, 1.0);
	float w = pin * pin;
	float wave = sin(TIME * sway_speed + world_v.x * 0.65 + world_v.y * 2.2) * 0.72
			   + cos(TIME * (sway_speed * 1.65) + world_v.z * 0.8 + world_v.y * 3.4) * 0.28;
	// West -> East (+X) wind billow + slight forward/back flutter along Z
	VERTEX.x += (wave * 0.55 + 0.30) * sway_amp * w;
	VERTEX.z += (wave * 0.85) * sway_amp * w;
}

void fragment() {
	vec4 tex = texture(albedo_tex, UV * uv_scale);
	if (alpha_scissor > 0.01 && tex.a < alpha_scissor) {
		discard;
	}
	ALBEDO = tex.rgb * albedo_tint.rgb;
	ROUGHNESS = 0.94;
	METALLIC = 0.0;
	if (emission_energy > 0.001) {
		EMISSION = tex.rgb * emission_col * emission_energy;
	}
}
