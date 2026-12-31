shader_type spatial;
// Instanced enemies with sculpted skin. INSTANCE_CUSTOM: hit flash (+2 while frozen), charge, place in the
// walk, colour seed (+2 for elites, +4 for leaders). UV2: part, piece of the wreck.
render_mode specular_disabled, depth_draw_always;
#include "res://scripts/comic.gdshaderinc"
#include "res://scripts/swarm_walk.gdshaderinc"
#include "res://scripts/swarm_paint.gdshaderinc"

uniform float glow = 5.0;

varying flat vec4 inst;
varying float gloss;

void vertex() {
	inst = INSTANCE_CUSTOM;
	vec3 v = VERTEX;
	mat3 turn = swarm_walk(int(round(UV2.x)), INSTANCE_CUSTOM.z, INSTANCE_CUSTOM.y, TIME, v);
	VERTEX = v;
	NORMAL = turn * NORMAL;
	TANGENT = turn * TANGENT;
}

void fragment() {
	bool elite = inst.w >= 2.0;
	vec3 m = texture(mask, UV).rgb;
	vec3 col = swarm_coat(UV, fract(inst.w), inst.w);
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = 1.2;
	col *= mix(0.26, 1.0, smoothstep(0.10, 0.90, m.r));
	gloss = m.g;
	float cold = step(1.5, inst.x);
	float struck = inst.x - 2.0 * cold;
	vec3 emit = col * m.b * (inst.w >= 4.0 ? vec3(2.4, 0.55, 0.25) : elite ? vec3(0.9, 0.35, 2.4) : vec3(1.0)) * glow * (1.0 + inst.y * 2.5);
	col = mix(col, vec3(0.16, 0.42, 0.66) * (0.35 + dot(col, vec3(0.55))), cold * 0.85);
	ALBEDO = mix(col, vec3(1.0, 0.85, 0.7), struck * 0.34);
	EMISSION = emit * (1.0 - 0.6 * cold) + vec3(0.0, 0.025, 0.05) * cold + vec3(0.34, 0.15, 0.06) * struck;
	// A thin edge of light lifts them off the ground.
	float edge = smoothstep(0.62, 1.0, 1.0 - clamp(dot(comic_way(NORMAL), VIEW), 0.0, 1.0));
	EMISSION += (inst.w >= 4.0 ? vec3(0.42, 0.20, 0.05) : elite ? vec3(0.20, 0.07, 0.30) : vec3(0.070, 0.062, 0.056)) * edge * m.r * (1.0 - cold);
	EMISSION += swarm_sky(NORMAL, VIEW, INV_VIEW_MATRIX, gloss, col) * mix(0.25, 1.0, m.r) * (1.0 - 0.7 * cold);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
#ifdef AFTER_INK
	ALPHA = 1.0;
#endif
}

void light() {
	DIFFUSE_LIGHT += swarm_light(NORMAL, LIGHT, VIEW, ATTENUATION, LIGHT_COLOR, gloss);
}
