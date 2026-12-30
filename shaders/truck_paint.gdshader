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
    float grime = smoothstep(0.55, 0.98, dirt) * dirt_amount;
    ALBEDO = base * (1.0 - grime) + vec3(flake * flake_strength);
    METALLIC = metallic;
    ROUGHNESS = clamp(roughness + grime * 0.35, 0.08, 1.0);
    SPECULAR = 0.62;
    CLEARCOAT = clearcoat;
    CLEARCOAT_ROUGHNESS = 0.18;
}
