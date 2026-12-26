shader_type spatial;
// Sculpted models: pilots, their weapons, tanks. Colour, relief and gloss come from textures that
// tools/blender/sculpt reads out of the sculpture.
render_mode specular_disabled;
#include "res://scripts/comic.gdshaderinc"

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
instance uniform float flash = 0.0;
instance uniform float heat = 0.0;
instance uniform float damage = 0.0;

varying float gloss;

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
	// Soot and burns.
	if (damage > 0.02) {
		float soot = texture(grunge, UV * 2.3).r;
		col *= mix(1.0, 0.25, damage * smoothstep(0.75 - damage * 0.4, 0.9 - damage * 0.3, soot));
		emit *= 1.0 - smoothstep(0.7, 1.0, damage);
	}
	ALBEDO = mix(col, vec3(0.9, 0.75, 0.6), flash * 0.7);
	EMISSION = emit + vec3(0.55, 0.30, 0.18) * flash;
	float edge = smoothstep(0.45, 0.90, 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0));
	EMISSION += vec3(0.75, 0.95, 1.0) * edge * m.r * rim * (1.0 - damage * 0.7);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}

void light() {
	// Softer steps than the comic paint: a face and folds of cloth need their half tones.
	float d = dot(NORMAL, LIGHT);
	float soft = smoothstep(-0.12, 0.95, d);
	float step_ = smoothstep(0.02, 0.22, d);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * mix(soft, step_, 0.12) * 0.318;
	float h = max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * (pow(h, 48.0) * 1.3 + pow(h, 10.0) * 0.35) * gloss * max(d, 0.0) * 0.318;
}
