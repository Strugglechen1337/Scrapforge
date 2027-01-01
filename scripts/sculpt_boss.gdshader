shader_type spatial;
// Bosses: the steel of the swarm on machines of several parts. The textures come from
// tools/blender/sculpt/build_bosses.py.
render_mode specular_disabled, depth_draw_always;
#include "res://scripts/comic.gdshaderinc"
#include "res://scripts/swarm_paint.gdshaderinc"

uniform vec4 glow_tint : source_color = vec4(1.0);
uniform float glow = 2.6;
instance uniform float flash = 0.0;
instance uniform float heat = 0.0;
// The core lies open: embers in every gap of the armour.
instance uniform float vent = 0.0;

varying float gloss;

void fragment() {
	vec3 m = texture(mask, UV).rgb;
	vec3 col = swarm_coat(UV, 0.0, 0.0);
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = 1.2;
	col *= mix(0.26, 1.0, smoothstep(0.10, 0.90, m.r));
	gloss = m.g;
	// The lamps of a captured machine take the colour of its new owner.
	float bright = max(col.r, max(col.g, col.b));
	vec3 lamp = mix(bright * glow_tint.rgb, col, step(2.99, dot(glow_tint.rgb, vec3(1.0))));
	EMISSION = lamp * m.b * glow * (1.0 + heat * 2.0);
	EMISSION += swarm_sky(NORMAL, VIEW, INV_VIEW_MATRIX, gloss, col) * mix(0.25, 1.0, m.r);
	float edge = smoothstep(0.62, 1.0, 1.0 - clamp(dot(comic_way(NORMAL), VIEW), 0.0, 1.0));
	EMISSION += vec3(0.070, 0.062, 0.056) * edge * m.r + vec3(0.55, 0.30, 0.18) * flash;
	float gap = 1.0 - smoothstep(0.30, 0.86, m.r);
	EMISSION += (vec3(2.6, 0.72, 0.10) * gap + vec3(0.60, 0.17, 0.03) * edge) * vent;
	ALBEDO = mix(col, vec3(0.9, 0.75, 0.6), flash * 0.7);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
#ifdef AFTER_INK
	ALPHA = 1.0;
#endif
}

void light() {
	DIFFUSE_LIGHT += swarm_light(NORMAL, LIGHT, VIEW, ATTENUATION, LIGHT_COLOR, gloss);
}
