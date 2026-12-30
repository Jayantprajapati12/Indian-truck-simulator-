shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.30, 0.36, 0.19, 1.0);
uniform float noise_scale : hint_range(0.2, 12.0) = 2.8;
uniform float bump_strength : hint_range(0.0, 1.0) = 0.32;
uniform float roughness_value : hint_range(0.2, 1.0) = 0.92;

float hash_noise(vec2 p) {
	p = fract(p * vec2(123.34, 345.45));
	p += dot(p, p + 34.345);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash_noise(i);
	float b = hash_noise(i + vec2(1.0, 0.0));
	float c = hash_noise(i + vec2(0.0, 1.0));
	float d = hash_noise(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 p = UV * noise_scale * 18.0;
	float broad = value_noise(p * 0.18);
	float grain = value_noise(p * 1.7);
	float fine = value_noise(p * 5.0);
	float height_noise = broad * 0.48 + grain * 0.38 + fine * 0.14;
	float variation = (height_noise - 0.5) * 0.24;
	ALBEDO = base_color.rgb * (0.86 + height_noise * 0.28 + variation);
	ROUGHNESS = clamp(roughness_value + (grain - 0.5) * 0.12, 0.2, 1.0);
	METALLIC = 0.0;
	float dx = dFdx(height_noise) * bump_strength;
	float dy = dFdy(height_noise) * bump_strength;
	NORMAL_MAP = normalize(vec3(-dx, -dy, 1.0));
	NORMAL_MAP_DEPTH = bump_strength;
}
