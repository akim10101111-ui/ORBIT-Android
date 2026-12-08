shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 base_tint : source_color = vec4(0.39, 0.37, 0.29, 1.0);
uniform vec4 light_tint : source_color = vec4(0.49, 0.46, 0.36, 1.0);
uniform vec4 dark_tint : source_color = vec4(0.24, 0.25, 0.21, 1.0);
uniform float detail_scale = 1.0;
uniform bool use_pbr_textures = false;
uniform sampler2D ground_albedo : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D ground_normal : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D ground_roughness : filter_linear_mipmap_anisotropic;
uniform sampler2D ground_ao : filter_linear_mipmap_anisotropic;
uniform float texture_repeat = 0.5;
varying vec3 world_position;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float noise21(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    float a = hash21(i);
    float b = hash21(i + vec2(1.0, 0.0));
    float c = hash21(i + vec2(0.0, 1.0));
    float d = hash21(i + vec2(1.0, 1.0));
    return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
    float value = 0.0;
    float amplitude = 0.5;
    for (int i = 0; i < 4; i++) {
        value += noise21(p) * amplitude;
        p *= 2.03;
        amplitude *= 0.48;
    }
    return value;
}

void vertex() {
    world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    vec2 p = world_position.xz * detail_scale;
    float macro = fbm(p * 0.045);
    float mid = fbm(p * 0.42);
    float grain = noise21(p * 7.0);
    float variation = macro * 0.62 + mid * 0.28 + grain * 0.10;
    float patches = smoothstep(0.34, 0.72, variation);
    vec3 ground = mix(dark_tint.rgb, base_tint.rgb, smoothstep(0.18, 0.68, variation));
    ground = mix(ground, light_tint.rgb, patches * 0.34);
    float grit = (grain - 0.5) * 0.075 + (mid - 0.5) * 0.12;
    if (use_pbr_textures) {
        vec2 terrain_uv = world_position.xz * texture_repeat;
        vec3 pbr_albedo = texture(ground_albedo, terrain_uv).rgb;
        vec3 pbr_normal = texture(ground_normal, terrain_uv).rgb;
        ALBEDO = pbr_albedo * mix(base_tint.rgb, vec3(1.0), 0.28) + vec3(grit * 0.22);
        NORMAL_MAP = pbr_normal;
        ROUGHNESS = texture(ground_roughness, terrain_uv).r;
        AO = texture(ground_ao, terrain_uv).r;
    } else {
        ALBEDO = max(ground + vec3(grit), vec3(0.0));
        ROUGHNESS = 0.96;
    }
    METALLIC = 0.0;
}
