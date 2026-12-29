shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

// Tahap 17C-Fix: Subtle nocturnal moonlight/torchlight rim & shadow-floor material for Royal Guards
// Leaves locked sprite PNG (assets/sprites/npcs/royal_guard.png) 100% untouched!

uniform sampler2D sprite_tex : source_color, filter_nearest, repeat_disable;
uniform vec4 tint_color : source_color = vec4(1.0, 0.98, 0.95, 1.0);
uniform vec3 ambient_floor : source_color = vec3(0.30, 0.30, 0.36);
uniform vec3 rim_color : source_color = vec3(0.92, 0.78, 0.56);
uniform float rim_strength : hint_range(0.0, 1.5) = 0.52;

void fragment() {
	vec4 tex = texture(sprite_tex, UV);
	if (tex.a < 0.45) {
		discard;
	}

	// Sample 4 cardinal 1-texel neighbors clamped within active spritesheet column (2-col sheet, zero bleed!)
	vec2 px = 1.0 / vec2(textureSize(sprite_tex, 0));
	float col_min = (UV.x < 0.5) ? 0.0 : 0.5;
	float col_max = col_min + 0.5 - px.x * 0.5;
	float a_l = (UV.x - px.x < col_min) ? 0.0 : texture(sprite_tex, UV + vec2(-px.x, 0.0)).a;
	float a_r = (UV.x + px.x > col_max) ? 0.0 : texture(sprite_tex, UV + vec2(px.x, 0.0)).a;
	float a_u = (UV.y - px.y < 0.0) ? 0.0 : texture(sprite_tex, UV + vec2(0.0, -px.y)).a;
	float a_d = (UV.y + px.y > 1.0) ? 0.0 : texture(sprite_tex, UV + vec2(0.0, px.y)).a;
	float is_edge = step(min(min(a_l, a_r), min(a_u, a_d)), 0.45);

	vec3 base_col = tex.rgb * tint_color.rgb;
	ALBEDO = base_col;
	ROUGHNESS = 0.85;
	// Soft shadow-floor lift prevents guard sprites from crushing to black in shadows + subtle warm rim outline
	EMISSION = base_col * ambient_floor + rim_color * (is_edge * rim_strength * 0.65);
}
