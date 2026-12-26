shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
uniform sampler2D albedo_texture : source_color, filter_linear_mipmap;
uniform sampler2D own_normal : hint_normal, filter_linear_mipmap;
uniform sampler2D own_rough : filter_linear_mipmap;
uniform bool own_maps = false;
uniform sampler2D detail_normal : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D detail_rough : filter_linear_mipmap, repeat_enable;
uniform vec3 livery : source_color = vec3(0.62, 0.055, 0.035);
uniform bool hover = false;
varying vec4 instance_tint;
void vertex() {
    float phase = TIME * 8.0 + COLOR.b * 62.832;
    if (hover) {
        VERTEX.y += 0.14 + sin(phase * 0.5) * 0.045;
        VERTEX.x += VERTEX.y * sin(phase * 0.4) * 0.04;
    } else {
        float side = sign(VERTEX.x);
        float motion = UV2.x;
        float step_phase = phase + sign(VERTEX.z) * 2.0 + side * 1.57;
        VERTEX.z += sin(step_phase) * 0.12 * motion;
        VERTEX.y += max(0.0, cos(step_phase)) * 0.11 * motion;
    }
    instance_tint = COLOR;
}
void fragment() {
    vec3 tex = texture(albedo_texture, UV).rgb;
    float lum = dot(tex, vec3(0.2126, 0.7152, 0.0722));
    float red = step(0.12, tex.r) * step(tex.g * 1.5, tex.r) * step(tex.b * 1.4, tex.r);
    float grain = texture(detail_rough, UV * 2.0).r;
    vec3 steel = vec3(0.15, 0.16, 0.18) * (0.5 + lum * 1.8);
    vec3 paint_col = livery * (hover ? 0.35 + lum * 0.6 : 0.75 + lum * 1.2);
    float paint = hover ? 0.8 : max(red, smoothstep(0.30, 0.5, lum) * 0.6);
    paint *= smoothstep(0.28, 0.50, grain + 0.12);
    ALBEDO = mix(mix(steel, paint_col, paint), vec3(1.0, 0.86, 0.72), instance_tint.r * 0.6);
    float charge = instance_tint.g;
    NORMAL_MAP = own_maps ? texture(own_normal, UV).xyz : texture(detail_normal, UV * 2.0).xyz;
    NORMAL_MAP_DEPTH = own_maps ? 1.0 : 0.7;
    float rough = own_maps ? texture(own_rough, UV).g : 0.42 + (grain - 0.5) * 0.4;
    METALLIC = mix(0.75, 0.25, paint);
    ROUGHNESS = clamp(mix(rough, 0.6, paint * 0.7), 0.25, 0.85);
    SPECULAR = mix(0.5, 0.25, paint);
    float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
    vec3 glow = hover ? vec3(1.6, 0.04, 0.14) * charge * (red * 1.5 + 0.55) : vec3(0.0);
    EMISSION = glow + fres * vec3(0.10, 0.12, 0.16) + instance_tint.r * vec3(0.26, 0.17, 0.10);
}
