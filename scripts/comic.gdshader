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
// 0 new, 1 shot to pieces.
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
	if (damage > 0.02) {
		bool skin = cls < 0.5 || cls > 3.5;
		// Rust and soot spread first.
		if (skin) {
			col = comic_rust(col, uv * 1.3 + 0.61, ao, rust + damage * 0.24);
		}
		float worst = smoothstep(0.55, 0.9, damage);
		col = mix(col, vec3(dot(col, vec3(0.35))) * vec3(1.0, 0.82, 0.70), damage * 0.45);
		col *= mix(1.0, 0.45, damage * smoothstep(0.42, 0.62, texture(grunge, uv * 0.23 + 0.3).r));
		// Bullet holes: black core, torn bright rim, scorched ring.
		for (int k = 0; k < 2; k++) {
			vec2 grid = uv * (k == 0 ? 6.2 : 2.3) + float(k) * 7.3;
			vec2 cell = floor(grid);
			vec3 h = fract(sin(vec3(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)), dot(cell, vec2(419.2, 371.9)))) * 43758.5453);
			// The big holes only come late.
			if (h.z > (k == 0 ? damage * 0.55 - 0.06 : worst * 0.34)) {
				continue;
			}
			vec2 d = fract(grid) - 0.32 - h.xy * 0.36;
			float a = atan(d.y, d.x);
			float jag = sin(a * 6.0 + h.x * 40.0) * 0.45 + sin(a * 11.0 + h.y * 40.0) * 0.35;
			float r = length(d) / (k == 0 ? 0.15 : 0.25) - jag * 0.22;
			col *= mix(0.30, 1.0, smoothstep(0.9, 1.9, r));
			// Only the side away from the light shows its bent edge.
			col = mix(col, vec3(0.20, 0.17, 0.14), step(r, 0.98) * step(d.x * 0.4, d.y) * (skin ? 0.9 : 0.3));
			col = mix(col, vec3(0.012, 0.010, 0.010), step(r, 0.80));
			// Something burns inside the big ones.
			if (k == 1) {
				float glut = texture(grunge, uv * 1.1 + TIME * 0.05).r;
				float fire = step(r, 0.62) * smoothstep(0.50, 0.62, glut);
				emit += mix(vec3(1.1, 0.14, 0.015), vec3(1.6, 0.55, 0.08), smoothstep(0.7, 0.8, glut)) * fire * worst;
			}
			if (r < 0.78) {
				gloss = 0.0;
			}
		}
		if (cls > 2.5 && cls < 3.5) {
			// Lamps and the visor turn from their colour to a weak orange and flicker.
			float weak = smoothstep(0.55, 0.72, damage);
			emit = mix(emit, vec3(1.0, 0.36, 0.05) * dot(emit, vec3(0.5)), weak);
			emit *= mix(1.0, 0.25 + 0.75 * step(0.25, fract(sin(floor(TIME * 11.0)) * 43.7)), weak);
			emit *= 1.0 - smoothstep(0.95, 1.0, damage);
			col = mix(col, vec3(0.02), smoothstep(0.95, 1.0, damage));
		}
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
