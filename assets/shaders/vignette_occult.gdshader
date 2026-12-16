shader_type canvas_item;

uniform float danger_pulse : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 centered = UV - 0.5;
	float dist = length(centered * vec2(1.15, 1.0));
	float vignette = smoothstep(0.32, 0.78, dist);

	vec3 dark_edge = vec3(0.02, 0.012, 0.04);
	vec3 danger_edge = vec3(0.55, 0.05, 0.12);
	vec3 final_col = mix(dark_edge, danger_edge, danger_pulse * 0.65);

	float alpha = clamp(vignette * (0.68 + danger_pulse * 0.24), 0.0, 0.9);
	COLOR = vec4(final_col, alpha);
}
