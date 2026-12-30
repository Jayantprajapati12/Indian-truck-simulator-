shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 base_color : source_color = vec4(0.72, 0.58, 0.40, 1.0);
uniform float surface_roughness : hint_range(0.3, 1.0) = 0.88;
uniform float grain_scale : hint_range(8.0, 180.0) = 64.0;
uniform float grain_strength : hint_range(0.0, 0.3) = 0.10;
uniform float displacement_strength : hint_range(0.0, 0.035) = 0.006;
uniform float clearcoat_amount : hint_range(0.0, 1.0) = 0.12;

float hash_building(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 17.17);
	return fract(p.x * p.y);
}

void vertex() {
	float height_noise = hash_building(floor(UV * grain_scale));
	VERTEX += NORMAL * ((height_noise - 0.5) * displacement_strength);
}

void fragment() {
	vec2 cell = floor(UV * grain_scale);
	float grain = hash_building(cell);
	float broad = hash_building(floor(UV * 9.0));
	float plaster = (grain - 0.5) * grain_strength + (broad - 0.5) * 0.06;
	float roughness_map = clamp(surface_roughness + (grain - 0.5) * 0.16 + (broad - 0.5) * 0.08, 0.3, 1.0);
	float cavity = smoothstep(0.18, 0.82, grain) * 0.12;
	ALBEDO = base_color.rgb * (0.94 + plaster);
	ROUGHNESS = roughness_map;
	METALLIC = 0.0;
	AO = 1.0 - cavity;
	SPECULAR = 0.28;
	CLEARCOAT = clearcoat_amount;
	CLEARCOAT_GLOSS = 0.32;
	vec2 normal_detail = vec2(dFdx(plaster), dFdy(plaster)) * 2.2;
	NORMAL_MAP = normalize(vec3(0.5 - normal_detail.x * 0.5, 0.5 - normal_detail.y * 0.5, 1.0));
	NORMAL_MAP_DEPTH = 0.32;
}
