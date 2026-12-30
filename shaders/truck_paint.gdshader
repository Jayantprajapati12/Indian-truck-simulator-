shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 paint_color : source_color = vec4(0.72, 0.08, 0.035, 1.0);
uniform float metallic : hint_range(0.0, 1.0) = 0.72;
uniform float roughness : hint_range(0.08, 1.0) = 0.28;
uniform float clearcoat : hint_range(0.0, 1.0) = 0.65;
uniform float flake_scale : hint_range(20.0, 500.0) = 180.0;
uniform float flake_strength : hint_range(0.0, 0.25) = 0.035;
uniform float dirt_amount : hint_range(0.0, 0.35) = 0.06;
uniform float dirt_scale : hint_range(1.0, 40.0) = 13.0;
uniform float clearcoat_roughness : hint_range(0.02, 1.0) = 0.18;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

void fragment() {
    vec3 base = paint_color.rgb;
    vec2 cell = floor(UV * flake_scale);
    float flake = step(0.985, hash21(cell));
    float dirt = hash21(floor(UV * dirt_scale));
    float micro_a = hash21(floor(UV * flake_scale * 0.7));
    float micro_b = hash21(floor(UV * flake_scale * 1.4 + vec2(17.0, 9.0)));
    float grime = smoothstep(0.55, 0.98, dirt) * dirt_amount;
    ALBEDO = base * (1.0 - grime) + vec3(flake * flake_strength);
    METALLIC = metallic;
    ROUGHNESS = clamp(roughness + grime * 0.35 + (micro_a - 0.5) * 0.035, 0.08, 1.0);
    vec2 micro_normal = vec2(micro_a - micro_b, micro_b - micro_a) * flake_strength * 1.8;
    NORMAL_MAP = normalize(vec3(0.5 - micro_normal.x * 0.5, 0.5 - micro_normal.y * 0.5, 1.0));
    NORMAL_MAP_DEPTH = 0.22;
    SPECULAR = 0.62;
    CLEARCOAT = clearcoat;
    CLEARCOAT_GLOSS = 1.0 - clearcoat_roughness;
}
