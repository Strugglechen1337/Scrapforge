shader_type spatial;
// Sculpted models: pilots, their weapons, tanks. Colour, relief and gloss come from textures that
// tools/blender/sculpt reads out of the sculpture.
render_mode specular_disabled;
#include "res://scripts/comic.gdshaderinc"
#include "res://scripts/battle.gdshaderinc"

uniform sampler2D colour : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
// Red: openness, green: gloss, blue: light of its own.
uniform sampler2D mask : filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
// Colour of visors and lamps; alpha 0 keeps the painted one.
uniform vec4 lights : source_color = vec4(0.36, 0.90, 0.97, 0.0);
uniform float glow = 1.25;
// Light edge that lifts the figure of the player off the ground.
uniform float rim = 0.22;
// What battle does to it: 0 a face, 1 cloth and gear, 2 armour plates.
uniform int stuff = 2;
instance uniform float flash = 0.0;
instance uniform float heat = 0.0;
instance uniform float damage = 0.0;

varying float gloss;
varying vec3 local;
varying vec3 local_n;

void vertex() {
	local = VERTEX;
	local_n = NORMAL;
}

void fragment() {
	vec3 col = texture(colour, UV).rgb * tint.rgb;
	col = mix(vec3(dot(col, vec3(0.3, 0.59, 0.11))), col, 0.80);
	vec3 m = texture(mask, UV).rgb;
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = 1.15;
	gloss = m.g * (1.0 - damage * 0.7);
	col *= mix(0.42, 1.0, smoothstep(0.15, 0.95, m.r));
	col = mix(col, lights.rgb * max(col.r, max(col.g, col.b)), m.b * lights.a);
	vec3 emit = col * glow * m.b * (1.0 + heat);
	if (damage > 0.02) {
		if (stuff == 2) {
			float shine = gloss;
			battle_plate(col, emit, shine, comic_uv(local, comic_way(local_n)), 1.0 - m.b, m.r, damage);
			gloss = shine;
			if (m.b > 0.5) {
				battle_lamp(col, emit, damage);
			}
		} else if (stuff == 1) {
			battle_cloth(col, UV, m.g + m.b, damage);
		} else {
			battle_face(col, UV, damage);
		}
	}
	ALBEDO = mix(col, vec3(0.9, 0.75, 0.6), flash * 0.7);
	EMISSION = emit + vec3(0.55, 0.30, 0.18) * flash;
	float edge = smoothstep(0.45, 0.90, 1.0 - clamp(dot(comic_way(NORMAL), VIEW), 0.0, 1.0));
	EMISSION += vec3(0.75, 0.95, 1.0) * edge * m.r * rim * (stuff == 0 ? 0.35 : 1.0) * (1.0 - damage * 0.7);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}

void light() {
	// Softer steps than the comic paint: a face and folds of cloth need their half tones.
	float d = dot(NORMAL, LIGHT);
	vec3 lit = LIGHT_COLOR * min(ATTENUATION, NEAREST) * 0.318;
	float h = max(dot(NORMAL, comic_way(LIGHT + VIEW)), 0.001);
	float graze = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	if (stuff == 0) {
		// Light goes into skin and comes out red a little further round.
		DIFFUSE_LIGHT += lit * smoothstep(vec3(-0.34, -0.16, -0.10), vec3(1.05), vec3(d));
		DIFFUSE_LIGHT += lit * (pow(h, 70.0) * 1.1 + pow(h, 14.0) * 0.40) * gloss * (0.7 + 2.0 * graze * graze) * max(d, 0.0);
	} else {
		float soft = smoothstep(-0.12, 0.95, d);
		float step_ = smoothstep(0.02, 0.22, d);
		DIFFUSE_LIGHT += lit * mix(soft, step_, 0.10);
		// Threads catch the light where cloth turns away.
		DIFFUSE_LIGHT += lit * graze * graze * graze * 0.35 * soft * (1.0 - gloss);
		DIFFUSE_LIGHT += lit * (pow(h, 48.0) * 1.3 + pow(h, 10.0) * 0.35) * gloss * max(d, 0.0);
	}
}
