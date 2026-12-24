shader_type spatial;
// Mechs, weapons, bosses and small objects of the comic style.
render_mode specular_disabled;
#include "res://scripts/comic.gdshaderinc"

uniform vec4 paint : source_color = vec4(0.30, 0.31, 0.21, 1.0);
uniform vec4 camo : source_color = vec4(0.19, 0.20, 0.14, 1.0);
uniform vec4 camo_light : source_color = vec4(0.42, 0.38, 0.26, 1.0);
uniform vec4 accent : source_color = vec4(0.80, 0.42, 0.13, 1.0);
uniform vec4 glow_tint : source_color = vec4(1.0);
uniform float camo_amount = 0.0;
uniform float rust = 0.24;
uniform float glow = 2.2;
uniform float detail = 1.0;
// Weapons: how strongly bare steel glows when `heat` rises.
uniform float hot_metal = 0.0;
// Older models carry no vertex data: one class and one base colour for the whole surface.
uniform float fixed_class = -1.0;
uniform vec4 fixed_base : source_color = vec4(1.0);
instance uniform float flash = 0.0;
instance uniform float heat = 0.0;

varying vec3 local;
varying vec3 local_n;
varying float gloss;

void vertex() {
	local = VERTEX;
	local_n = NORMAL;
}

void fragment() {
	bool fixed = fixed_class > -0.5;
	float cls = fixed ? fixed_class : round(UV.y);
	vec3 base = fixed ? fixed_base.rgb : pow(COLOR.rgb, vec3(2.2));
	float ao = fixed ? 1.0 : COLOR.a;
	vec3 n = normalize(local_n);
	vec2 uv = comic_uv(local, n) * detail;
	vec4 fine = texture(grunge, uv * 1.7);
	vec3 col = base;
	vec3 emit = vec3(0.0);
	gloss = 0.0;
	if (cls < 0.5 || cls > 3.5) {
		vec3 coat = paint.rgb;
		if (cls < 0.5) {
			float a = texture(grunge, local.xz * 0.45 + local.yy * vec2(0.31, 0.62)).r;
			float b = texture(grunge, local.zx * 0.41 + local.yy * vec2(0.55, 0.23) + 0.37).r;
			coat = mix(coat, camo.rgb, step(0.60, a) * camo_amount);
			coat = mix(coat, camo_light.rgb, step(0.70, b) * camo_amount);
		} else if (cls < 4.5) {
			coat = accent.rgb;
		} else {
			coat = mix(vec3(0.62, 0.36, 0.035), vec3(0.018), step(0.5, fract((local.x + local.y + local.z * 0.6) * 11.0 * detail)));
		}
		col = base * coat;
		// Chipped paint shows bright steel, then rust.
		col = mix(col, vec3(0.30, 0.29, 0.27), smoothstep(0.35, 0.6, fine.b) * 0.75);
		col = comic_rust(col, uv, ao, rust);
	} else if (cls < 1.5) {
		col = comic_rust(base, uv + 0.4, ao, rust * 0.62);
		gloss = 0.5;
		emit = vec3(1.0, 0.17, 0.025) * heat * heat * hot_metal * smoothstep(0.0, 0.5, base.r + 0.35);
	} else if (cls > 2.5) {
		emit = base * glow_tint.rgb * glow * (1.0 + heat * 2.0);
	}
	col *= comic_strokes(uv * 1.3);
	col = comic_ao(col, ao);
	ALBEDO = mix(col, vec3(0.9, 0.75, 0.6), flash * 0.7);
	EMISSION = emit + vec3(0.55, 0.30, 0.18) * flash;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}

void light() {
	DIFFUSE_LIGHT += comic_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR);
	float h = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * smoothstep(0.93, 0.955, h) * gloss * 0.5;
}
