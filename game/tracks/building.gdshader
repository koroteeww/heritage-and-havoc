shader_type spatial;
// Building block drawn from a unit box. INSTANCE_CUSTOM.xyz holds the block's
// width, height and depth in metres, .w a random seed. Windows are painted
// procedurally; at night some are lit and ground-floor shops glow.

uniform float night = 0.0;
uniform float lit_fraction = 0.45;
uniform vec4 window_light : source_color = vec4(1.0, 0.72, 0.38, 1.0);
uniform vec4 shop_light : source_color = vec4(1.0, 0.7, 0.42, 1.0);
uniform vec4 glass_color : source_color = vec4(0.12, 0.14, 0.18, 1.0);
uniform vec4 shutter_color : source_color = vec4(0.25, 0.4, 0.3, 1.0);

varying vec3 obj_p;
varying vec3 obj_n;
varying float seed;

// Sine-free hash: stays stable on GPUs with low-precision sin.
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	obj_p = VERTEX * INSTANCE_CUSTOM.xyz;
	obj_n = NORMAL;
	seed = INSTANCE_CUSTOM.w;
}

void fragment() {
	vec3 base = COLOR.rgb * (0.88 + 0.12 * hash(floor(obj_p.xy * 2.0) + seed));
	vec3 col = base;
	vec3 emit = vec3(0.0);
	float rough = 0.95;
	if (abs(obj_n.y) < 0.5) {
		float u = abs(obj_n.x) > 0.5 ? obj_p.z : obj_p.x;
		float v = obj_p.y;
		// Darker plinth and a stain band at street level.
		col *= mix(0.7, 1.0, smoothstep(0.0, 0.6, v));
		if (v > 0.35 && v < 3.0) {
			vec2 cell = vec2(u / 4.2, 0.0);
			float fx = fract(cell.x);
			float shop = step(0.1, fx) * step(fx, 0.9) * step(0.5, v) * step(v, 2.6);
			float on = step(0.35, hash(vec2(floor(cell.x), 7.0) + seed));
			col = mix(col, glass_color.rgb, shop);
			emit += shop_light.rgb * shop * on * night * 0.55;
			rough = mix(rough, 0.2, shop);
		} else if (v >= 3.4) {
			vec2 cell = vec2(u / 3.2, (v - 3.4) / 3.1);
			vec2 f = fract(cell);
			vec2 id = floor(cell);
			float win = step(0.3, f.x) * step(f.x, 0.7) * step(0.22, f.y) * step(f.y, 0.78);
			float sill = step(0.26, f.x) * step(f.x, 0.74) * step(0.17, f.y) * step(f.y, 0.22);
			float on = step(1.0 - lit_fraction, hash(id + seed * 3.1));
			float shut = (1.0 - night) * step(0.6, hash(id + seed * 5.7));
			vec3 wcol = mix(glass_color.rgb, shutter_color.rgb, shut);
			col = mix(col, wcol, win);
			col = mix(col, base * 1.25, sill);
			emit += window_light.rgb * win * on * night * 1.1 * (0.6 + 0.6 * hash(id + 1.0));
			rough = mix(rough, 0.25, win * (1.0 - shut));
		}
	} else {
		col = base * 0.55;
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	EMISSION = emit;
}
