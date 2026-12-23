shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap;
uniform sampler2D walk_vat : filter_nearest, repeat_disable;
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_rough : filter_linear_mipmap, repeat_enable;
uniform vec3 livery : source_color = vec3(0.62, 0.055, 0.035);
uniform float vat_range = 0.616054864;
uniform float vat_rows = 7.0;
uniform float vat_height = 224.0;
uniform float walk_duration = 0.65;

varying vec4 instance_tint;
varying vec3 part;
void vertex() {
    float phase = fract(TIME / walk_duration + COLOR.b);
    // Blend neighbouring baked frames, otherwise the walk visibly steps.
    float at = phase * 32.0;
    float frame = floor(at);
    float next = mod(frame + 1.0, 32.0);
    vec3 a = textureLod(walk_vat, UV2 + vec2(0.0, frame * vat_rows / vat_height), 0.0).rgb;
    vec3 b = textureLod(walk_vat, UV2 + vec2(0.0, next * vat_rows / vat_height), 0.0).rgb;
    part = VERTEX;
    VERTEX += (mix(a, b, at - frame) * 2.0 - 1.0) * vat_range;
    instance_tint = COLOR;
}
void fragment() {
    vec3 tex = texture(albedo_texture, UV).rgb;
    float red = step(0.4, tex.r) * step(0.10, tex.g) * step(0.08, tex.b) * step(tex.g * 1.5, tex.r);
    float optic = red * step(0.78, UV.x) * step(0.76, UV.y);
    float lum = dot(tex, vec3(0.2126, 0.7152, 0.0722));
    float grain = texture(detail_rough, UV * 3.0).r;
    // Oxide-red paint on the body, bare worn steel on the legs.
    float body = 1.0 - smoothstep(0.40, 0.62, length(part.xz));
    float paint = body * smoothstep(0.30, 0.55, grain + 0.12);
    vec3 steel = vec3(0.17, 0.18, 0.20) * (0.55 + lum * 1.6);
    vec3 base = mix(steel, livery * (0.6 + lum * 1.1), paint);
    ALBEDO = mix(base, vec3(1.0, 0.86, 0.72), instance_tint.r * 0.6);
    NORMAL_MAP = texture(detail_normal, UV * 3.0).xyz;
    NORMAL_MAP_DEPTH = 0.7;
    METALLIC = mix(0.75, 0.25, paint);
    ROUGHNESS = clamp(mix(0.34, 0.5, paint) + (grain - 0.5) * 0.35, 0.2, 0.9);
    float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
    EMISSION = optic * vec3(3.4, 0.06, 0.30) + fres * vec3(0.10, 0.12, 0.16) + instance_tint.r * vec3(0.26, 0.17, 0.10);
}
