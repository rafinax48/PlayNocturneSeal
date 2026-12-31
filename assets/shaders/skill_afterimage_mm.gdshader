shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

uniform sampler2D sprite_sheet : source_color, filter_nearest;

varying vec4 v_inst_custom;
varying vec4 v_inst_color;

void vertex() {
	v_inst_custom = INSTANCE_CUSTOM;
	v_inst_color = COLOR;
}

void fragment() {
	// v_inst_custom: x=uv_x, y=uv_y, z=uv_w (negative flips horizontally), w=uv_h
	float u_local = UV.x;
	float u_scale = abs(v_inst_custom.z);
	if (v_inst_custom.z < 0.0) {
		u_local = 1.0 - u_local;
	}
	vec2 atlas_uv = vec2(
		v_inst_custom.x + u_local * u_scale,
		v_inst_custom.y + UV.y * v_inst_custom.w
	);
	vec4 tex = texture(sprite_sheet, atlas_uv);
	if (tex.a < 0.5) {
		discard;
	}
	float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 ghost_rgb = mix(tex.rgb, v_inst_color.rgb * (0.68 + lum * 0.58), 0.72);
	ALBEDO = ghost_rgb;
	ALPHA = tex.a * v_inst_color.a;
}
