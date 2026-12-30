shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 leaf_color : source_color = vec4(0.12, 0.32, 0.10, 1.0);
uniform float leaf_variation : hint_range(0.0, 0.5) = 0.22;
uniform float roughness_value : hint_range(0.3, 1.0) = 0.88;
uniform float clearcoat_amount : hint_range(0.0, 1.0) = 0.08;

float hash_leaf(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 cell = floor(UV * 42.0);
	float noise_a = hash_leaf(cell);
	float noise_b = hash_leaf(cell * 0.47 + vec2(13.0, 7.0));
	float variation = (noise_a * 0.62 + noise_b * 0.38 - 0.5) * leaf_variation;
	float fleck = smoothstep(0.76, 0.96, noise_a) * 0.10;
	ALBEDO = clamp(leaf_color.rgb * (1.0 + variation) + vec3(fleck * 0.35, fleck, fleck * 0.2), vec3(0.0), vec3(1.0));
	ROUGHNESS = clamp(roughness_value + (noise_b - 0.5) * 0.08, 0.3, 1.0);
	METALLIC = 0.0;
	SPECULAR = 0.28;
	AO = 1.0 - smoothstep(0.12, 0.88, noise_a) * 0.10;
	CLEARCOAT = clearcoat_amount;
	CLEARCOAT_GLOSS = 0.24;
}