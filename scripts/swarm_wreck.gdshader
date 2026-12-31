shader_type spatial;
// Enemies that fall apart, each one the way it was killed. The whole flight is worked out here.
// INSTANCE_CUSTOM: start, style (see Wrecks3D.STYLES), direction of the blow, colour seed (+2 for elites, +4 for leaders).
render_mode specular_disabled, world_vertex_coords, depth_draw_always;
#include "res://scripts/comic.gdshaderinc"
#include "res://scripts/swarm_paint.gdshaderinc"

uniform float now = 0.0;
uniform float wrap = 64.0;
uniform float life = 3.4;
uniform vec3 centres[14];

varying flat vec4 inst;
varying float gloss;
varying float age;
varying float chance;

// Along the blow, scatter, away from the middle, up.
const vec4 MOVE[8] = {
	vec4(1.8, 1.2, 0.9, 2.8), vec4(4.6, 2.6, 3.6, 6.4), vec4(0.2, 0.3, 0.35, 0.3), vec4(1.4, 2.2, 3.0, 3.2),
	vec4(1.3, 0.9, 0.7, 2.6), vec4(0.8, 0.9, 0.6, 1.6), vec4(0.7, 0.4, 2.4, 2.6), vec4(3.4, 1.2, 1.4, 1.0)};
// How far a piece turns until it lies still.
const float SPIN[8] = {4.0, 11.0, 0.9, 8.0, 3.0, 2.5, 3.6, 2.0};

vec3 rnd(float a, float b) {
	vec3 p = fract(vec3(a, b, a + b) * vec3(0.1031, 0.1130, 0.0973) + 0.17);
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

vec3 turned(vec3 p, vec3 axis, float a) {
	return p * cos(a) + cross(axis, p) * sin(a) + axis * dot(axis, p) * (1.0 - cos(a));
}

void vertex() {
	inst = INSTANCE_CUSTOM;
	int style = clamp(int(round(inst.y)), 0, 7);
	int piece = clamp(int(round(UV2.y)), 0, 13);
	age = mod(now - inst.x + wrap, wrap);
	vec3 h = rnd(float(piece) * 7.31 + 1.0, fract(inst.w) * 91.7 + 3.0);
	chance = h.y;
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 middle = MODEL_MATRIX[3].xyz;
	vec3 c = (MODEL_MATRIX * vec4(centres[piece], 1.0)).xyz;
	vec2 out_way = c.xz - middle.xz;
	out_way /= max(length(out_way), 0.05);
	vec4 move = MOVE[style];
	vec3 speed = vec3(cos(inst.z), 0.0, sin(inst.z)) * move.x * (0.6 + 0.8 * h.x);
	speed += vec3(h.x - 0.5, 0.0, h.z - 0.5) * 2.0 * move.y + vec3(out_way.x, 0.0, out_way.y) * move.z;
	speed.y = move.w * (0.35 + 0.9 * h.y);
	float rest = (0.10 + 0.08 * h.z) * size;
	const float g = 15.0;
	// Flies, bounces once, lies.
	vec3 at = vec3(c.x, max(c.y - rest, 0.0), c.z);
	float air = age;
	float done = 0.0;
	for (int hop = 0; hop < 2; hop++) {
		float land = (speed.y + sqrt(max(speed.y * speed.y + 2.0 * g * at.y, 0.0))) / g;
		if (air < land) {
			break;
		}
		at += vec3(speed.x, 0.0, speed.z) * land;
		at.y = 0.0;
		speed = hop == 0 ? vec3(speed.x * 0.4, max(g * land - speed.y, 0.0) * 0.28, speed.z * 0.4) : vec3(0.0);
		air = hop == 0 ? air - land : 0.0;
	}
	at += speed * air - vec3(0.0, 0.5 * g * air * air, 0.0);
	at.y += rest;
	vec3 axis = normalize(h - 0.5 + vec3(0.01, 0.0, 0.02));
	float a = (1.0 - exp(-age * 3.2)) * SPIN[style] * (0.5 + h.z);
	vec3 off = VERTEX - c;
	if (style == 7) {
		off.y *= mix(1.0, 0.35, smoothstep(0.0, 0.12, age));
	}
	float left = 1.0;
	if (style == 5) {
		left = 1.0 - smoothstep(0.25 + 0.5 * h.x, 0.9 + 0.6 * h.x, age);
	} else if (style == 3) {
		left = 1.0 - smoothstep(1.3, 2.4, age);
	}
	VERTEX = at + turned(off, axis, a) * left - vec3(0.0, smoothstep(life - 0.9, life, age) * 0.9 * size, 0.0);
	NORMAL = turned(NORMAL, axis, a);
	TANGENT = turned(TANGENT, axis, a);
}

void fragment() {
	int style = clamp(int(round(inst.y)), 0, 7);
	vec3 m = texture(mask, UV).rgb;
	vec3 col = swarm_coat(UV, fract(inst.w), inst.w) * mix(0.30, 1.0, smoothstep(0.10, 0.90, m.r));
	NORMAL_MAP = texture(relief, UV).rgb;
	NORMAL_MAP_DEPTH = 1.2;
	gloss = m.g * 0.7;
	float patchy = texture(grunge, UV * 3.0 + chance).r;
	// Dead lamps, and soot over everything: nobody shall take a wreck for an enemy.
	vec3 emit = vec3(0.0);
	col *= mix(1.0, 0.55, smoothstep(0.0, 0.35, age));
	if (style == 2) {
		col = mix(col, vec3(0.016, 0.014, 0.013), smoothstep(0.0, 0.25, age + patchy * 0.3 - 0.15) * 0.94);
		emit = mix(vec3(0.55, 0.05, 0.0), vec3(1.3, 0.36, 0.05), patchy) * smoothstep(0.56, 0.86, patchy) * exp(-age * 1.3);
		gloss = 0.05;
	} else if (style == 3) {
		col = mix(vec3(0.05, 0.20, 0.38), vec3(0.24, 0.50, 0.68), smoothstep(0.25, 0.80, patchy)) * (0.4 + 0.6 * m.r);
		gloss = 0.9;
	} else if (style == 4) {
		float jolt = step(0.55, fract(sin(floor(age * 26.0) + chance * 40.0) * 43.7)) * (1.0 - smoothstep(0.35, 0.75, age));
		emit = vec3(0.35, 1.1, 1.7) * jolt * smoothstep(0.45, 0.6, patchy);
	} else if (style == 5) {
		emit = vec3(0.04, 0.42, 0.62) * smoothstep(0.05, 0.6, age) * (0.25 + 1.1 * smoothstep(0.45, 0.75, patchy));
	} else if (style == 1 || style == 6) {
		emit = vec3(1.1, 0.28, 0.04) * smoothstep(0.58, 0.82, patchy) * exp(-age * (style == 1 ? 2.4 : 4.0));
		col *= style == 1 ? 0.7 : 1.0;
	}
	ALBEDO = col;
	EMISSION = emit;
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
#ifdef AFTER_INK
	ALPHA = 1.0;
#endif
}

void light() {
	DIFFUSE_LIGHT += swarm_light(NORMAL, LIGHT, VIEW, ATTENUATION, LIGHT_COLOR, gloss);
}
