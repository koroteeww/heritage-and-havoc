shader_type spatial;
// Road surface. UV.x is the lateral distance from the centreline in metres,
// UV.y the distance along the track. UV2.x is street-lamp light on this ring.

uniform vec4 asphalt_color : source_color = vec4(0.28, 0.28, 0.3, 1.0);
uniform vec4 shoulder_color : source_color = vec4(0.35, 0.33, 0.28, 1.0);
uniform float half_road = 5.5;
uniform float half_kerb = 6.4;
uniform bool striped_kerbs = false;
uniform bool centre_line = true;
uniform float dash_period = 9.0;
uniform vec4 lamp_color : source_color = vec4(1.0, 0.72, 0.4, 1.0);

varying float lamp;

// Sine-free hash: stays stable on GPUs with low-precision sin.
float hash(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	lamp = UV2.x;
}

void fragment() {
	float x = UV.x;
	float ax = abs(x);
	float y = UV.y;
	float n = vnoise(vec2(x, y) * 0.35) * 0.45 + vnoise(vec2(x, y) * 2.3) * 0.35 + hash(floor(vec2(x, y) * 14.0)) * 0.2;
	vec3 col = asphalt_color.rgb * (0.8 + 0.4 * n);
	// Polished wheel paths.
	float lane = abs(ax - half_road * 0.5);
	col *= 1.0 - 0.07 * smoothstep(1.6, 0.4, abs(lane - 0.9));
	float rough = 0.82;
	float edge = step(half_road - 0.45, ax) * step(ax, half_road - 0.28);
	float dash = centre_line ? step(ax, 0.09) * step(fract(y / dash_period), 0.45) : 0.0;
	float paint = max(edge, dash) * (0.75 + 0.25 * vnoise(vec2(x, y) * 3.0));
	col = mix(col, vec3(0.86, 0.85, 0.8), paint);
	if (ax > half_road) {
		if (ax < half_kerb) {
			if (striped_kerbs) {
				float stripe = step(0.5, fract(y / 2.4));
				col = mix(vec3(0.72, 0.09, 0.07), vec3(0.88, 0.88, 0.86), stripe) * (0.85 + 0.2 * n);
				rough = 0.6;
			} else {
				col = mix(asphalt_color.rgb, vec3(0.55, 0.54, 0.52), 0.5) * (0.85 + 0.3 * n);
			}
		} else {
			col = shoulder_color.rgb * (0.65 + 0.6 * n);
			rough = 1.0;
		}
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
	EMISSION = lamp_color.rgb * lamp * col * 1.6;
}
