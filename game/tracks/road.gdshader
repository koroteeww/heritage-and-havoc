shader_type spatial;
// Road surface. UV.x is the lateral distance from the centreline in metres,
// UV.y the distance along the track. UV2.x is street-lamp light on this ring,
// UV2.y the lateral offset of the racing line from the centreline, metres.

uniform vec4 asphalt_color : source_color = vec4(0.28, 0.28, 0.3, 1.0);
uniform vec4 shoulder_color : source_color = vec4(0.35, 0.33, 0.28, 1.0);
uniform float half_road = 5.5;
uniform float half_kerb = 6.4;
uniform bool striped_kerbs = false;
uniform bool centre_line = true;
uniform float dash_period = 9.0;
uniform vec4 lamp_color : source_color = vec4(1.0, 0.72, 0.4, 1.0);
// Surface character: 0 mountain (frost cracks, few repairs), 1 coast (sun-bleached,
// sand at the edges), 2 town (patchwork of repairs), 3 arena (rubbered and scuffed).
uniform int surface_variant = 0;

varying float lamp;
varying float line_x;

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
	line_x = UV2.y;
}

void fragment() {
	float x = UV.x;
	float ax = abs(x);
	float y = UV.y;
	// Per-variant amounts: repairs, faded wear, cracks, grit at the edges.
	vec4 v = vec4(0.12, 0.5, 0.7, 0.5);
	vec3 patch_tint = vec3(0.8);
	if (surface_variant == 1) {
		v = vec4(0.18, 0.9, 0.25, 1.0);
		patch_tint = vec3(0.78, 0.76, 0.74);
	} else if (surface_variant == 2) {
		v = vec4(0.42, 0.45, 0.45, 0.35);
		patch_tint = vec3(0.72, 0.72, 0.76);
	} else if (surface_variant == 3) {
		v = vec4(0.2, 0.7, 0.3, 0.8);
		patch_tint = vec3(0.85);
	}
	float n = vnoise(vec2(x, y) * 0.35) * 0.45 + vnoise(vec2(x, y) * 2.3) * 0.35 + hash(floor(vec2(x, y) * 14.0)) * 0.2;
	vec3 col = asphalt_color.rgb * (0.8 + 0.4 * n);
	// Faded, greyer asphalt in broad blotches.
	float fade = smoothstep(0.5, 0.85, vnoise(vec2(x * 0.12, y * 0.035) + 7.0)) * v.y;
	col = mix(col, col * 1.25 + vec3(0.025), fade);
	// Repairs: rectangles of newer, darker asphalt in a staggered grid of cells.
	vec2 pc = vec2(x / 3.2, y / 7.0 + floor(x / 3.2) * 0.37);
	vec2 cell = floor(pc);
	vec2 f = fract(pc);
	if (hash(cell + 11.0) < v.x) {
		vec2 lo = vec2(0.08, 0.05) + 0.3 * vec2(hash(cell + 1.7), hash(cell + 2.9));
		vec2 hi = vec2(0.6, 0.55) + 0.35 * vec2(hash(cell + 3.1), hash(cell + 4.3));
		float inside = step(lo.x, f.x) * step(f.x, hi.x) * step(lo.y, f.y) * step(f.y, hi.y);
		// Most repairs are fresh and dark; some have faded lighter than the road.
		vec3 tint = hash(cell + 5.5) < 0.7 ? patch_tint * 0.85 : patch_tint * 1.45;
		col = mix(col, asphalt_color.rgb * tint * (0.9 + 0.2 * n), inside);
	}
	// Hairline cracks along noise contours.
	float cr = abs(vnoise(vec2(x * 0.7, y * 0.25) + 3.0) - 0.5);
	col *= 1.0 - 0.35 * v.z * (1.0 - smoothstep(0.0, 0.018, cr));
	// Polished wheel paths in each lane.
	float lane = abs(ax - half_road * 0.5);
	col *= 1.0 - 0.06 * smoothstep(1.6, 0.4, abs(lane - 0.9));
	// Rubber laid down along the racing line: a dark band with two tyre tracks.
	float dl = abs(x - line_x);
	float rubber = smoothstep(1.6, 0.4, dl) * 0.16 + smoothstep(0.35, 0.05, abs(dl - 0.8)) * 0.12;
	rubber *= 0.7 + 0.6 * vnoise(vec2(x * 0.5, y * 0.08));
	col *= 1.0 - rubber;
	float rough = 0.82 - rubber * 0.6;
	// Painted lines, worn through in places.
	float wear = smoothstep(0.25, 0.55, vnoise(vec2(x * 1.5, y * 0.4) + 5.0));
	float edge = step(half_road - 0.45, ax) * step(ax, half_road - 0.28);
	float dash = centre_line ? step(ax, 0.09) * step(fract(y / dash_period), 0.45) : 0.0;
	float paint = max(edge, dash) * (0.75 + 0.25 * vnoise(vec2(x, y) * 3.0)) * wear * (1.0 - rubber * 1.5);
	col = mix(col, vec3(0.86, 0.85, 0.8), paint);
	// Edge breakup: the asphalt edge wanders and grit spills onto the road.
	float jag = (vnoise(vec2(y * 0.9, x)) - 0.5) * 0.7 + (hash(floor(vec2(y * 6.0, x * 6.0))) - 0.5) * 0.12;
	float grit = step(0.78 - 0.2 * v.w, vnoise(vec2(x, y) * 4.0)) * smoothstep(half_road - 1.2, half_road - 0.2, ax) * v.w;
	vec3 shoulder = shoulder_color.rgb * (0.65 + 0.6 * n);
	col = mix(col, shoulder, grit * 0.7);
	if (ax > half_road) {
		if (ax < half_kerb + jag) {
			if (striped_kerbs && ax < half_kerb) {
				float stripe = step(0.5, fract(y / 2.4));
				col = mix(vec3(0.72, 0.09, 0.07), vec3(0.88, 0.88, 0.86), stripe) * (0.85 + 0.2 * n);
				rough = 0.6;
			} else {
				col = mix(asphalt_color.rgb, vec3(0.55, 0.54, 0.52), 0.5) * (0.85 + 0.3 * n);
			}
		} else {
			col = shoulder;
			rough = 1.0;
		}
	}
	ALBEDO = col;
	ROUGHNESS = rough;
	SPECULAR = 0.35;
	EMISSION = lamp_color.rgb * lamp * col * 1.6;
}
