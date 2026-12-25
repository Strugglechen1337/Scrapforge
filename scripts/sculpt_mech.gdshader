shader_type spatial;
// Sculpted mechs. The textures hold the shape, wear and bare metal; the livery is painted here.
render_mode specular_disabled;
#include "res://scripts/comic.gdshaderinc"
#include "res://scripts/battle.gdshaderinc"

uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
// Red: openness, green: gloss, blue: light of its own.
uniform sampler2D mask : filter_linear_mipmap_anisotropic;
// Red: covered with paint, green: second colour, blue: accent colour.
uniform sampler2D zones : filter_linear_mipmap_anisotropic;
uniform vec4 paint : source_color = vec4(0.36, 0.38, 0.25, 1.0);
uniform vec4 second : source_color = vec4(0.33, 0.34, 0.23, 1.0);
uniform vec4 camo : source_color = vec4(0.19, 0.20, 0.14, 1.0);
uniform vec4 camo_light : source_color = vec4(0.42, 0.38, 0.26, 1.0);
uniform vec4 accent : source_color = vec4(0.80, 0.42, 0.13, 1.0);
uniform vec4 lights : source_color = vec4(0.36, 0.90, 0.97, 0.0);
uniform float camo_amount = 0.0;
uniform float camo_size = 1.0;
uniform float glow = 1.25;
// Light edge that lifts the figure of the player off the ground.
uniform float rim = 0.22;
instance uniform float flash = 0.0;
instance uniform float heat = 0.0;
instance uniform float damage = 0.0;

varying vec3 local;
varying vec3 local_n;
varying float gloss;

void vertex() {
	local = VERTEX;
	local_n = NORMAL;
	float dent = textureLod(grunge, VERTEX.xy * 0.9 + VERTEX.zz * vec2(0.7, 0.4), 2.0).r;
	VERTEX -= NORMAL * smoothstep(0.62, 0.85, dent) * damage * 0.030;
}

void fragment() {
	vec3 base = texture(colour, UV).rgb;
	// Bare metal, hoses and rust stay behind the paint.
	base = mix(vec3(dot(base, vec3(0.3, 0.59, 0.11))), base, 0.62);
	vec3 m = texture(mask, UV).rgb;
	vec3 z = texture(zones, UV).rgb;
	vec2 uv = comic_uv(local, comic_way(local_n));
	vec3 coat = mix(paint.rgb, second.rgb, smoothstep(0.3, 0.7, z.g));
	float a = texture(grunge, (local.xz * 0.45 + local.yy * vec2(0.31, 0.62)) * camo_size).r;
	float b = texture(grunge, (local.zx * 0.41 + local.yy * vec2(0.55, 0.23)) * camo_size + 0.37).r;
	coat = mix(coat, camo.rgb, smoothstep(0.595, 0.605, a) * camo_amount * (1.0 - z.g));
	coat = mix(coat, camo_light.rgb, smoothstep(0.695, 0.705, b) * camo_amount * (1.0 - z.g));
	coat = mix(coat, accent.rgb, smoothstep(0.3, 0.7, z.b));
	// 0.342 is the plain grey of the bake in linear light.
	vec3 col = mix(base, base / 0.342 * coat, z.r);
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = 1.15;
	gloss = m.g * (1.0 - damage * 0.6);
	col *= mix(0.42, 1.0, smoothstep(0.15, 0.95, m.r));
	vec3 lit = mix(base, lights.rgb * max(base.r, max(base.g, base.b)), lights.a);
	col = mix(col, lit, m.b * lights.a);
	vec3 emit = lit * glow * m.b * (1.0 + heat);
	if (damage > 0.02) {
		float shine = gloss;
		battle_plate(col, emit, shine, uv, z.r, m.r, damage);
		gloss = shine;
		if (m.b > 0.5) {
			battle_lamp(col, emit, damage);
		}
	}
	ALBEDO = mix(col, vec3(0.9, 0.75, 0.6), flash * 0.7);
	EMISSION = emit + vec3(0.55, 0.30, 0.18) * flash;
	float edge = smoothstep(0.45, 0.90, 1.0 - clamp(dot(comic_way(NORMAL), VIEW), 0.0, 1.0));
	EMISSION += vec3(0.75, 0.95, 1.0) * edge * m.r * rim * (1.0 - damage * 0.7);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}

void light() {
	float d = dot(NORMAL, LIGHT);
	float soft = smoothstep(-0.12, 0.95, d);
	float step_ = smoothstep(0.02, 0.22, d);
	DIFFUSE_LIGHT += LIGHT_COLOR * min(ATTENUATION, NEAREST) * mix(soft, step_, 0.12) * 0.318;
	float h = max(dot(NORMAL, comic_way(LIGHT + VIEW)), 0.001);
	DIFFUSE_LIGHT += LIGHT_COLOR * min(ATTENUATION, NEAREST) * (pow(h, 48.0) * 1.3 + pow(h, 10.0) * 0.35) * gloss * max(d, 0.0) * 0.318;
}
