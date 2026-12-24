shader_type spatial;
// Sculpted mechs. The textures hold the shape, wear and bare metal; the livery is painted here.
render_mode specular_disabled;
#include "res://scripts/comic.gdshaderinc"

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
	vec2 uv = comic_uv(local, normalize(local_n));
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
		float skin = z.r;
		col = mix(col, comic_rust(col, uv * 1.3 + 0.61, m.r, damage * 0.36), skin);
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
			float w = atan(d.y, d.x);
			float jag = sin(w * 6.0 + h.x * 40.0) * 0.45 + sin(w * 11.0 + h.y * 40.0) * 0.35;
			float r = length(d) / (k == 0 ? 0.15 : 0.25) - jag * 0.22;
			col *= mix(0.30, 1.0, smoothstep(0.9, 1.9, r));
			// Only the side away from the light shows its bent edge.
			col = mix(col, vec3(0.20, 0.17, 0.14), step(r, 0.98) * step(d.x * 0.4, d.y) * mix(0.3, 0.9, skin));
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
		if (m.b > 0.5) {
			// Lamps and the visor turn to a weak orange and flicker.
			float weak = smoothstep(0.55, 0.72, damage);
			emit = mix(emit, vec3(1.0, 0.36, 0.05) * dot(emit, vec3(0.5)), weak);
			emit *= mix(1.0, 0.25 + 0.75 * step(0.25, fract(sin(floor(TIME * 11.0)) * 43.7)), weak);
			emit *= 1.0 - smoothstep(0.95, 1.0, damage);
			col = mix(col, vec3(0.02), smoothstep(0.95, 1.0, damage));
		}
	}
	ALBEDO = mix(col, vec3(0.9, 0.75, 0.6), flash * 0.7);
	EMISSION = emit + vec3(0.55, 0.30, 0.18) * flash;
	float edge = smoothstep(0.45, 0.90, 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0));
	EMISSION += vec3(0.75, 0.95, 1.0) * edge * m.r * rim * (1.0 - damage * 0.7);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}

void light() {
	float d = dot(NORMAL, LIGHT);
	float soft = smoothstep(-0.12, 0.95, d);
	float step_ = smoothstep(0.02, 0.22, d);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * mix(soft, step_, 0.12) * 0.318;
	float h = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (pow(h, 48.0) * 1.3 + pow(h, 10.0) * 0.35) * gloss * max(d, 0.0) * 0.318;
}
