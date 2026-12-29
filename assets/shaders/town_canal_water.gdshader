shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_opaque;

// Tahap 17C-2: Nocturnal Pixel-Art City Canal Water (gl_compatibility safe, 0 lights, cast_shadow=OFF)
// World-quantized 16-bit HD-2D texel grid (28 px/m), West->East scrolling current,
// shoreline edge foam along north/south canal banks, and sluice splash ripples at x = +-4.2!

uniform vec3 col_deep  : source_color = vec3(0.06, 0.14, 0.23);
uniform vec3 col_mid   : source_color = vec3(0.11, 0.25, 0.37);
uniform vec3 col_light : source_color = vec3(0.20, 0.42, 0.56);
uniform vec3 col_foam  : source_color = vec3(0.62, 0.82, 0.90);
uniform float flow_speed = 0.62;
uniform float chunk_len = 18.0;
uniform float x_origin = 0.0;
uniform float canal_width = 2.84;

void fragment() {
	// Quantize UV to crisp pixel-art grid in true world X/Z (100% seamless across AABB-safe chunks!)
	vec2 world_xy = vec2(x_origin + (UV.x - 0.5) * chunk_len, UV.y * canal_width);
	vec2 q = floor(world_xy * 20.0) / 20.0;
	float t = TIME * flow_speed;

	// Horizontal West -> East current bands (pixel-stepped waves)
	float w1 = sin((q.x - t * 1.45) * 3.1 + sin(q.y * 4.2 + t * 0.9) * 0.85);
	float w2 = sin((q.x - t * 2.15) * 6.4 - q.y * 5.6);
	float w3 = cos((q.x - t * 0.85) * 1.9 + q.y * 3.0);
	float wave = (w1 * 0.45 + w2 * 0.30 + w3 * 0.25) * 0.5 + 0.5;

	// Edge distance to North bank (UV.y=0) and South bank (UV.y=1)
	float edge_d = min(UV.y, 1.0 - UV.y) * canal_width;
	float foam_jitter = 0.055 * sin(q.x * 5.0 - t * 2.8) + 0.035 * cos(q.x * 11.0 + t * 1.7);
	float bank_foam = step(edge_d, 0.16 + foam_jitter);

	// Sluice splash foam rings under the 2 Fountain spillways (x = +-4.2, near North bank y ~ 0.28 m)
	float d_sl1 = length(vec2(q.x + 4.2, q.y - 0.32));
	float d_sl2 = length(vec2(q.x - 4.2, q.y - 0.32));
	float d_sl = min(d_sl1, d_sl2);
	float sl_ring = step(abs(d_sl - fract(TIME * 0.95) * 0.85), 0.09) * step(d_sl, 0.95);
	float sl_core = step(d_sl, 0.26 + 0.06 * sin(TIME * 7.0 + q.x * 9.0));

	// Bridge pier ripple highlights near x = +-3.2, +-23.3, +-26.7
	float pier_d = min(min(abs(abs(q.x) - 3.2), abs(abs(q.x) - 23.3)), abs(abs(q.x) - 26.7));
	float pier_foam = step(pier_d, 0.14 + 0.04 * sin(q.y * 9.0 - t * 3.0)) * step(0.15, UV.y) * step(UV.y, 0.85);

	// Crisp moonlight pixel glints along wave crests
	float glint = step(0.86, wave) * step(0.68, sin(q.x * 13.0 - t * 2.4) * cos(q.y * 9.0 + t * 1.1) * 0.5 + 0.5);

	// Discrete 4-step nocturnal pixel palette
	vec3 col = col_deep;
	if (wave > 0.38) {
		col = col_mid;
	}
	if (wave > 0.68) {
		col = col_light;
	}
	if (bank_foam > 0.5 || sl_core > 0.5 || sl_ring > 0.5 || pier_foam > 0.5 || glint > 0.5) {
		col = col_foam;
	}

	// Subtle cool dark shadow under the 3 bridges (x in [-3.1..3.1], [-26.6..-23.4], [23.4..26.6])
	float under_bridge = 0.0;
	if ((abs(world_xy.x) < 3.15 && world_xy.y > 1.35) || (abs(abs(world_xy.x) - 25.0) < 1.65 && world_xy.y > 1.35)) {
		under_bridge = 1.0;
	}
	col *= mix(1.0, 0.62, under_bridge);

	ALBEDO = col;
	ALPHA = 0.90;
}
