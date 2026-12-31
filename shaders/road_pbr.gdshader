shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.105, 0.115, 0.13, 1.0);
uniform float wetness : hint_range(0.0, 1.0) = 0.0;
uniform float snow_cover : hint_range(0.0, 1.0) = 0.0;
uniform float aggregate_scale : hint_range(20.0, 240.0) = 118.0;
uniform float aggregate_strength : hint_range(0.0, 0.5) = 0.18;
uniform float crack_strength : hint_range(0.0, 1.0) = 0.18;

float hash_road(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
	return fract(p.x * p.y);
}

float noise_road(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash_road(cell);
	float b = hash_road(cell + vec2(1.0, 0.0));
	float c = hash_road(cell + vec2(0.0, 1.0));
	float d = hash_road(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 uv = UV;
	vec2 grain_uv = uv * vec2(aggregate_scale * 0.72, aggregate_scale * 2.4);
	float broad = noise_road(uv * vec2(18.0, 58.0));
	float grain = noise_road(grain_uv);
	float fine = hash_road(floor(grain_uv * 2.3));
	float aggregate = (grain * 0.68 + fine * 0.32 - 0.5) * aggregate_strength;
	float seam = smoothstep(0.985, 1.0, noise_road(uv * vec2(42.0, 135.0))) * crack_strength;
	float dry_roughness = clamp(0.88 + (grain - 0.5) * 0.12 + (broad - 0.5) * 0.08, 0.68, 1.0);
	vec3 asphalt = base_color.rgb * (0.88 + broad * 0.12 + aggregate - seam * 0.22);
	vec3 wet_tone = asphalt * vec3(0.76, 0.82, 0.90);
	vec3 snow_tone = mix(wet_tone, vec3(0.72, 0.77, 0.82), 0.78);
	ALBEDO = mix(mix(asphalt, wet_tone, wetness), snow_tone, snow_cover);
	ROUGHNESS = mix(dry_roughness, 0.22, wetness);
	ROUGHNESS = mix(ROUGHNESS, 0.92, snow_cover);
	METALLIC = 0.0;
	SPECULAR = mix(0.24, 0.62, wetness);
	float height_detail = broad * 0.28 + grain * 0.55 + fine * 0.17 - seam * 0.4;
	vec2 normal_detail = vec2(dFdx(height_detail), dFdy(height_detail)) * 1.8;
	NORMAL_MAP = vec3(0.5 - normal_detail.x * 0.5, 0.5 - normal_detail.y * 0.5, 1.0);
	NORMAL_MAP_DEPTH = 0.38;
}
