shader_type spatial;
// Instanced enemies. INSTANCE_CUSTOM: hit flash (+2 while frozen), charge, place in the walk, colour seed (+2 for elites).
render_mode specular_disabled;
#include "res://scripts/comic.gdshaderinc"

uniform vec4 paint : source_color = vec4(0.30, 0.29, 0.27, 1.0);
uniform vec4 accent : source_color = vec4(0.50, 0.16, 0.09, 1.0);
uniform bool mixed_paint = false;
uniform float rust = 0.30;
uniform float glow = 3.0;
// 0 legs swing sideways (2, 4 or 6 of them), 1 biped, 2 wings
uniform int gait_mode = 0;
uniform vec3 pivots[10];

varying vec3 local;
varying vec3 local_n;
varying flat vec4 inst;

mat3 rot_x(float a) { float s = sin(a), c = cos(a); return mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c, s), vec3(0.0, -s, c)); }
mat3 rot_y(float a) { float s = sin(a), c = cos(a); return mat3(vec3(c, 0.0, -s), vec3(0.0, 1.0, 0.0), vec3(s, 0.0, c)); }
mat3 rot_z(float a) { float s = sin(a), c = cos(a); return mat3(vec3(c, s, 0.0), vec3(-s, c, 0.0), vec3(0.0, 0.0, 1.0)); }

void vertex() {
	local = VERTEX;
	local_n = NORMAL;
	inst = INSTANCE_CUSTOM;
	int part = int(round(UV.x));
	float t = INSTANCE_CUSTOM.z * TAU;
	mat3 r = mat3(1.0);
	vec3 pivot = vec3(0.0);
	vec3 lift = vec3(0.0);
	if (part > 0) {
		pivot = pivots[part];
		float side = sign(pivot.x);
		if (gait_mode == 0) {
			// Neighbouring legs alternate, so three (or two) always stand.
			int pair = (part - 1) / 2;
			float ph = t + (((pair + (side > 0.0 ? 0 : 1)) % 2 == 0) ? 0.0 : PI);
			r = rot_y(sin(ph) * 0.30 * side) * rot_z(max(cos(ph), 0.0) * 0.26 * side);
		} else if (gait_mode == 1) {
			float ph = t + (side > 0.0 ? 0.0 : PI);
			float swing = sin(ph);
			if (part >= 5) {
				r = rot_x(swing * 0.30 - INSTANCE_CUSTOM.y * 0.5);
			} else {
				if (part >= 3) {
					// The shin bends in the knee first, then follows the thigh.
					mat3 k = rot_x(max(cos(ph), 0.0) * 0.55);
					VERTEX = pivot + k * (VERTEX - pivot);
					NORMAL = k * NORMAL;
					pivot = pivots[part - 2];
				}
				r = rot_x(-swing * 0.46);
			}
		} else if (gait_mode == 4) {
			// Four jointed legs, always two diagonal ones on the ground.
			int leg = (part - 1) % 4;
			float ph = t + ((leg == 0 || leg == 3) ? 0.0 : PI);
			if (part > 4) {
				float bend = leg < 2 ? 1.0 : -1.0;
				mat3 k = rot_x(max(cos(ph), 0.0) * 0.55 * bend);
				VERTEX = pivot + k * (VERTEX - pivot);
				NORMAL = k * NORMAL;
				pivot = pivots[part - 4];
			}
			r = rot_x(-sin(ph) * 0.42);
		} else {
			r = rot_z(sin(TIME * 62.0 + float(part)) * 0.55 * side);
		}
	} else if (gait_mode == 1 || gait_mode == 4) {
		lift.y = abs(sin(t)) * 0.035;
	} else if (gait_mode == 0) {
		lift.y = sin(t * 2.0) * 0.012;
	}
	VERTEX = pivot + r * (VERTEX - pivot) + lift;
	NORMAL = r * NORMAL;
}

void fragment() {
	float cls = round(UV.y);
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	float ao = COLOR.a;
	vec2 uv = comic_uv(local, normalize(local_n));
	bool elite = inst.w >= 2.0;
	float seed = fract(inst.w);
	vec3 col = base;
	vec3 emit = vec3(0.0);
	if (cls < 0.5 || cls > 3.5) {
		vec3 coat = paint.rgb;
		if (cls > 4.5) {
			coat = mix(vec3(0.52, 0.30, 0.03), vec3(0.018), step(0.5, fract((local.x + local.y) * 7.0)));
		} else if (cls > 3.5) {
			coat = accent.rgb;
		} else if (mixed_paint) {
			// A scrap army: every machine wears the paint of its former owner.
			coat = seed < 0.30 ? paint.rgb : (seed < 0.52 ? vec3(0.17, 0.10, 0.06) : (seed < 0.68 ? vec3(0.055, 0.105, 0.135) : (seed < 0.84 ? vec3(0.085, 0.115, 0.045) : vec3(0.19, 0.055, 0.035))));
		}
		if (elite && cls < 0.5) coat = mix(coat, vec3(0.16, 0.05, 0.24), 0.75);
		col = base * coat;
		col = comic_rust(col, uv * 0.8 + seed, ao, rust);
	} else if (cls > 2.5) {
		emit = base * (elite ? vec3(0.75, 0.3, 2.2) : vec3(1.0)) * glow * (1.0 + inst.y * 2.5);
	}
	col *= comic_strokes(uv * 0.9);
	col = comic_ao(col, ao);
	float cold = step(1.5, inst.x);
	float struck = inst.x - 2.0 * cold;
	col = mix(col, vec3(0.16, 0.42, 0.66) * (0.35 + dot(col, vec3(0.55))), cold * 0.85);
	ALBEDO = mix(col, vec3(1.0, 0.85, 0.7), struck * 0.55);
	EMISSION = emit * (1.0 - 0.6 * cold) + vec3(0.0, 0.025, 0.05) * cold + vec3(0.62, 0.27, 0.11) * struck;
	// A warm edge lifts them off the ground.
	float edge = smoothstep(0.50, 0.85, 1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0));
	EMISSION += (elite ? vec3(0.20, 0.07, 0.30) : vec3(0.30, 0.12, 0.05)) * edge * ao * (1.0 - cold);
	ROUGHNESS = 1.0;
	METALLIC = 0.0;
}

void light() {
	DIFFUSE_LIGHT += comic_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR);
}
