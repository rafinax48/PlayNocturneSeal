shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;

uniform vec4 core_color : source_color = vec4(0.22, 0.10, 0.42, 1.0);
uniform vec4 inner_glow_color : source_color = vec4(0.54, 0.34, 0.96, 1.0);
uniform vec4 outer_wisp_color : source_color = vec4(0.96, 0.62, 0.42, 1.0);
uniform float time_scale : hint_range(0.1, 3.0) = 1.0;
uniform float alpha_strength : hint_range(0.1, 1.0) = 0.88;

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float r = length(centered);
	float angle = atan(centered.y, centered.x);
	float t = TIME * time_scale;

	// Soft radial falloff so edges melt seamlessly with zero opaque sticker border
	float edge_fade = smoothstep(0.50, 0.18, r);

	// Animated occult spiral wisps
	float swirl_a = sin(angle * 4.0 - r * 18.0 + t * 2.2) * 0.5 + 0.5;
	float swirl_b = sin(angle * 3.0 + r * 14.0 - t * 1.6) * 0.5 + 0.5;
	float wisp_band = smoothstep(0.32, 0.86, swirl_a * 0.6 + swirl_b * 0.4) * smoothstep(0.48, 0.16, r);

	// Counter-rotating delicate arcane rune rings
	float ring_outer_mask = exp(-pow((r - 0.33) / 0.018, 2.0));
	float outer_ticks = smoothstep(0.15, 0.65, sin(angle * 16.0 + t * 1.15));
	float ring_outer = ring_outer_mask * (0.45 + 0.55 * outer_ticks);

	float ring_inner_mask = exp(-pow((r - 0.21) / 0.014, 2.0));
	float inner_ticks = smoothstep(0.10, 0.60, sin(angle * 12.0 - t * 1.55));
	float ring_inner = ring_inner_mask * (0.50 + 0.50 * inner_ticks);

	// Luminous calm occult core
	float core_glow = smoothstep(0.24, 0.0, r);

	vec3 col = mix(core_color.rgb, inner_glow_color.rgb, clamp(wisp_band * 0.75 + core_glow * 0.85, 0.0, 1.0));
	col += outer_wisp_color.rgb * (ring_outer * 0.95 + wisp_band * smoothstep(0.14, 0.42, r) * 0.55);
	col += inner_glow_color.rgb * (ring_inner * 1.05 + core_glow * 0.45);

	float alpha = clamp((edge_fade * (0.42 + 0.48 * wisp_band) + ring_outer * 0.55 + ring_inner * 0.60 + core_glow * 0.45) * alpha_strength, 0.0, 1.0);
	alpha *= smoothstep(0.50, 0.41, r);

	ALBEDO = col;
	ALPHA = alpha;
}
