shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back;

// Tahap 17D-4: Gentle West->East Nocturnal Canopy Wind Sway for Night Oak Trees (+0 DC!)
// Preserves exact user-approved OPSI 1 foliage tint (0.83, 0.83, 0.81), vertex colors, Nearest filtering & alpha scissor.

uniform sampler2D albedo_tex : source_color, filter_nearest, repeat_disable;
uniform vec4 albedo_tint : source_color = vec4(0.83, 0.83, 0.81, 1.0);
uniform float alpha_scissor : hint_range(0.1, 0.9) = 0.45;
uniform float sway_amp = 0.075;
uniform float sway_speed = 1.65;

void vertex() {
	vec3 world_v = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Scale sway smoothly by height above ground/lower terrace so upper canopy sways gently while base stays anchored
	float height_factor = clamp((world_v.y + 1.2) * 0.24, 0.0, 1.15);
	float gust = sin(TIME * sway_speed + world_v.x * 0.45 + world_v.z * 0.32);
	float flutter = cos(TIME * (sway_speed * 2.15) + world_v.x * 1.35 + world_v.y * 1.10) * 0.30;
	// Consistent West -> East (+X) bias + subtle Z breeze
	VERTEX.x += (gust * 0.72 + flutter + 0.25) * sway_amp * height_factor;
	VERTEX.z += (sin(TIME * (sway_speed * 0.85) + world_v.z * 0.55) * 0.35) * sway_amp * height_factor;
}

void fragment() {
	vec4 tex = texture(albedo_tex, UV);
	if (tex.a < alpha_scissor) {
		discard;
	}
	ALBEDO = tex.rgb * albedo_tint.rgb * COLOR.rgb;
	ROUGHNESS = 0.92;
	METALLIC = 0.0;
}
