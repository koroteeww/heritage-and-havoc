shader_type spatial;
// Car paint with crash dents. Up to 32 impacts, stored in the car root's
// local space: impacts[i] = (position.xyz, radius), dirs[i] = (push dir.xyz, depth).
// to_car maps this mesh's local space into car-root space.

uniform vec4 albedo : source_color = vec4(0.8, 0.1, 0.05, 1.0);
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, hint_default_white;
uniform float metallic : hint_range(0.0, 1.0) = 0.3;
uniform float roughness : hint_range(0.0, 1.0) = 0.35;
uniform vec3 emission : source_color = vec3(0.0);
uniform float emission_energy = 1.0;
uniform float scratch = 0.0;  // 0..1 overall wear that dulls the paint
uniform mat4 to_car = mat4(1.0);
uniform float max_depth = 0.25;  // deepest dent on this part (panels deform more than glass or trim)
uniform int impact_count = 0;
uniform vec4 impacts[32];
uniform vec4 dirs[32];

varying float v_dent;

void vertex() {
	vec3 p = (to_car * vec4(VERTEX, 1.0)).xyz;
	vec3 offset = vec3(0.0);
	vec3 tilt = vec3(0.0);
	float dent = 0.0;
	for (int i = 0; i < impact_count; i++) {
		vec3 c = impacts[i].xyz;
		float r = max(impacts[i].w, 0.01);
		float d = distance(p, c);
		if (d < r) {
			float depth = min(dirs[i].w, max_depth);
			float f = 1.0 - d / r;
			float w = f * f * (3.0 - 2.0 * f);
			offset += dirs[i].xyz * depth * w;
			// Tilt the normal toward the crater centre so the dent catches light.
			vec3 radial = (p - c) / max(d, 0.001);
			tilt += radial * depth * (6.0 * f * (1.0 - f)) / r;
			dent = max(dent, w);
		}
	}
	mat3 to_mesh = inverse(mat3(to_car));
	VERTEX += to_mesh * offset;
	NORMAL = normalize(NORMAL + to_mesh * tilt * 0.8);
	v_dent = dent;
}

void fragment() {
	vec4 tex = texture(albedo_texture, UV);
	vec3 col = albedo.rgb * tex.rgb;
	// Creased metal looks duller and slightly darker.
	col = mix(col, col * 0.55, v_dent * 0.6 + scratch * 0.25);
	ALBEDO = col;
	METALLIC = metallic;
	ROUGHNESS = clamp(roughness + v_dent * 0.35 + scratch * 0.2, 0.0, 1.0);
	EMISSION = emission * emission_energy;
}
