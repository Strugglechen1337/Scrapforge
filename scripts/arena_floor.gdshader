shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Industrial floor in world space: riveted steel plates (hall) or wet concrete (yard),
// with per-plate tone, grime, worn lane paint and puddles that mirror the lamps.
uniform sampler2D metal_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D metal_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D metal_rough : filter_linear_mipmap, repeat_enable;
uniform sampler2D concrete_color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D floor_mask : filter_linear_mipmap, repeat_enable;
uniform float brightness = 0.17;
uniform float normal_depth = 0.8;
uniform float yard_blend = 0.0;
uniform vec2 lane_size = vec2(12.0, 8.0); // Must match ArenaDressing.LANE.
const float TILE = 9.6;

varying vec2 ground;

float hash21(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
        mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}
void vertex() {
    ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}
void fragment() {
    vec2 uv = ground / TILE;
    vec2 plate = floor(uv * 4.0);
    float tone = hash21(plate);
    vec3 detail = texture(floor_mask, ground * 0.21).rgb;
    float macro = noise(ground * 0.16) * 0.6 + noise(ground * 0.43 + 7.3) * 0.4;
    float grime = smoothstep(0.35, 0.75, macro);

    vec3 metal = texture(metal_color, uv).rgb;
    vec3 concrete = texture(concrete_color, ground * 0.22 + vec2(0.13, 0.27)).rgb;
    float rough = texture(metal_rough, uv).r;
    vec3 hall = metal * brightness * mix(0.78, 1.22, tone) * mix(vec3(0.94, 0.99, 1.07), vec3(1.08, 1.0, 0.90), hash21(plate + 3.7));
    vec3 yard = concrete * vec3(0.058, 0.064, 0.074) * mix(0.92, 1.08, detail.g);
    vec3 base = mix(hall, yard, yard_blend);
    base *= mix(1.08, 0.62, grime);

    // Lane paint, chipped by the plate texture and grime.
    vec2 cell = abs(fract(ground / lane_size) - 0.5) * lane_size;
    vec2 edge = lane_size * 0.5 - cell;
    float line = 1.0 - smoothstep(0.05, 0.065, abs(min(edge.x, edge.y) - 0.09));
    float chips = smoothstep(0.34, 0.60, noise(ground * 3.1) * 0.45 + detail.g * 0.2 + (1.0 - grime) * 0.25 + tone * 0.1);
    line *= chips * 0.55;
    base = mix(base, vec3(0.20, 0.155, 0.075), line);

    // Puddles: crisp shore, dark film, mirror surface.
    float wet = noise(ground * 0.33 + 21.0) * 0.65 + noise(ground * 1.1 + 4.0) * 0.27 + detail.g * 0.08;
    float puddle = smoothstep(mix(0.70, 0.57, yard_blend), mix(0.73, 0.61, yard_blend), wet);
    float damp = smoothstep(mix(0.60, 0.44, yard_blend), mix(0.72, 0.60, yard_blend), wet);
    base *= mix(1.0, 0.62, damp);

    ALBEDO = max(base, vec3(0.012));
    float r = mix(clamp(rough * 0.85 + (detail.g - 0.5) * 0.12 + grime * 0.12, 0.38, 0.92), 0.55 + detail.g * 0.2, yard_blend);
    r = mix(r, 0.34, damp * 0.7);
    ROUGHNESS = mix(r, 0.07, puddle);
    METALLIC = mix(mix(0.55, 0.0, yard_blend) * (1.0 - line), 0.0, puddle);
    SPECULAR = mix(0.45, 0.6, puddle);
    NORMAL_MAP = texture(metal_normal, uv).rgb;
    NORMAL_MAP_DEPTH = mix(normal_depth, 0.0, yard_blend) * (1.0 - puddle * 0.95);
}
