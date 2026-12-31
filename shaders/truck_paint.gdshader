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
uniform bool use_texture_maps = false;
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_texture : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D roughness_texture : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform vec2 texture_uv_scale = vec2(1.0, 1.0);
uniform float normal_map_strength : hint_range(0.0, 2.0) = 1.0;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

void fragment() {
    vec2 material_uv = UV * max(texture_uv_scale, vec2(0.001));
    vec3 base = paint_color.rgb;
    if (use_texture_maps) {
        vec4 sampled_albedo = texture(albedo_texture, material_uv);
        vec3 sampled_normal = texture(normal_texture, material_uv).rgb;
        float sampled_roughness = texture(roughness_texture, material_uv).r;
        // The albedo map is a neutral coating-detail mask. Multiplying it by the
        // per-truck paint tint preserves catalogue colour variants and surface grain.
        ALBEDO = sampled_albedo.rgb * paint_color.rgb;
        METALLIC = metallic;
        ROUGHNESS = clamp(sampled_roughness, 0.08, 1.0);
        NORMAL_MAP = sampled_normal;
        NORMAL_MAP_DEPTH = normal_map_strength;\n        // Keep the sampled micro-normal in tangent space; strength is controlled per vehicle.
        SPECULAR = 0.62;
        CLEARCOAT = clearcoat;
    } else {
    vec2 cell = floor(material_uv * flake_scale);
    float flake = step(0.985, hash21(cell));
    float dirt = hash21(floor(material_uv * dirt_scale));
    float micro_a = hash21(floor(material_uv * flake_scale * 0.7));
    float micro_b = hash21(floor(material_uv * flake_scale * 1.4 + vec2(17.0, 9.0)));
    float grime = smoothstep(0.55, 0.98, dirt) * dirt_amount;
    ALBEDO = base * (1.0 - grime) + vec3(flake * flake_strength);
    METALLIC = metallic;
    ROUGHNESS = clamp(roughness + grime * 0.35 + (micro_a - 0.5) * 0.035, 0.08, 1.0);
    vec2 micro_normal = vec2(micro_a - micro_b, micro_b - micro_a) * flake_strength * 1.8;
    NORMAL_MAP = vec3(0.5 - micro_normal.x * 0.5, 0.5 - micro_normal.y * 0.5, 1.0);
    NORMAL_MAP_DEPTH = 0.22;
    SPECULAR = 0.62;
    CLEARCOAT = clearcoat;
    }
}
