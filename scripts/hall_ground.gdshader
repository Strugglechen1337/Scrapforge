shader_type spatial;
// Factory hall: plates of concrete, transport lanes with rails and gratings, marked bays, fans, cables, puddles.
render_mode specular_disabled;
#include "res://scripts/ground.gdshaderinc"

uniform vec2 bay = vec2(24.0, 18.0); // Distance of the lanes, SiteLayouts.HALL_STEP.
uniform float lane = 1.55;           // Half lane width.
uniform vec2 fans[6];
uniform vec3 pools[10];              // x, z, warmth of the ceiling lamps

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float grate(vec2 p, float bars) {
	return step(0.42, fract(p.x * bars));
}

void fragment() {
	vec2 p = world.xz;
	vec4 big = texture(grunge, p * 0.021);
	vec4 mid = texture(grunge, p * 0.083 + 0.31);
	vec4 fine = texture(grunge, p * 0.37);
	vec2 local = (fract(p / bay + 0.5) - 0.5) * bay;
	vec2 cell = abs(local);
	vec2 along = cell.x < cell.y ? vec2(local.x, p.y) : vec2(local.y, p.x);
	float from_axis = min(cell.x, cell.y);
	float far = max(cell.x, cell.y);
	float on_lane = step(from_axis, lane);

	vec2 slab = floor(p / 1.8);
	vec3 col = mix(vec3(0.088, 0.088, 0.086), vec3(0.108, 0.106, 0.101), smoothstep(0.36, 0.62, mid.r));
	col *= 0.86 + 0.24 * hash22(slab).x;
	col = mix(col, col * 1.12, on_lane);
	vec2 s = abs(fract(p / 1.8) - 0.5);
	float joint = smoothstep(0.480, 0.490, max(s.x, s.y));
	col *= 1.0 - 0.6 * joint;
	vec2 bolt = abs(s - 0.445);
	col = mix(col, vec3(0.045), smoothstep(0.022, 0.014, length(bolt)) * 0.8);
	// Rust and oil.
	col = mix(col, vec3(0.100, 0.066, 0.044), smoothstep(0.68, 0.76, big.r * 0.5 + mid.r * 0.5) * 0.40);
	col = mix(col, col * 0.72, smoothstep(0.76, 0.79, texture(grunge, p * 0.05 + 0.13).r));

	bool crossing = far < lane;
	if (on_lane > 0.5 && !crossing) {
		// Gratings in the middle of the lane, hatched in front of the crossing.
		float seg = fract(along.y / 3.0) * 3.0;
		if (far > lane + 2.1 && abs(along.x) < 0.36 && seg > 0.22) {
			bool frame = abs(along.x) > 0.31 || seg < 0.28 || seg > 2.94;
			col = frame ? vec3(0.13, 0.135, 0.14) : mix(vec3(0.010), vec3(0.105, 0.11, 0.115), grate(vec2(along.y, along.x), 7.5));
		} else if (far < lane + 1.35) {
			col = mix(col, mix(vec3(0.024), vec3(0.46, 0.285, 0.035), hatch(p, 1.35)), smoothstep(0.24, 0.36, fine.r) * 0.86);
		}
	}
	// Rails along every lane.
	vec2 rail2 = abs(cell - (lane - 0.22));
	float rail = min(rail2.x, rail2.y);
	col *= 1.0 - 0.7 * smoothstep(0.12, 0.08, rail);
	col = mix(col, mix(vec3(0.055, 0.052, 0.05), vec3(0.26, 0.26, 0.26), step(rail, 0.024)), step(rail, 0.055));

	// Yellow and black border around every bay, with cut corners.
	vec2 in_bay = cell - lane;
	float border = min(min(in_bay.x, in_bay.y), (in_bay.x + in_bay.y - 1.3) * 0.7071) - 0.42;
	if (abs(border) < 0.075) col = mix(col, mix(vec3(0.026), vec3(0.47, 0.30, 0.04), step(0.5, fract((p.x + p.y) * 1.5))), smoothstep(0.26, 0.40, fine.r * 0.7 + mid.r * 0.3) * 0.9);

	float c = cracks(p * 0.38 + (mid.rg - 0.5) * 0.7);
	col *= 1.0 - 0.6 * (1.0 - smoothstep(0.008, 0.020, c)) * smoothstep(0.58, 0.64, texture(grunge, p * 0.033 + 0.7).r);

	for (int i = 0; i < 6; i++) {
		vec2 d = p - fans[i];
		// Bundle of cables from the fan to the next lane.
		float run = d.y * (i % 2 == 0 ? 1.0 : -1.0);
		if (run > 1.4 && run < 8.0) {
			float x = d.x - sin((run - 1.4) * 1.05) * 0.55;
			float w = abs(x);
			if (w < 0.42) {
				col *= 0.55;
				float strand = abs(fract((x + 0.27) / 0.18) - 0.5);
				if (w < 0.27) col = mix(vec3(0.016), i % 3 == 1 ? vec3(0.13, 0.055, 0.035) : vec3(0.075, 0.075, 0.08), step(strand, 0.24));
				if (w < 0.33 && fract(run * 0.55) < 0.09) col = vec3(0.17, 0.172, 0.17);
			}
		}
		float r = length(d);
		if (r < 1.75) {
			vec2 u = vec2(d.x + d.y, d.x - d.y) * 0.7071;
			float a = atan(d.y, d.x);
			vec3 steel = vec3(0.150, 0.152, 0.150) * (0.85 + 0.3 * mid.g);
			vec3 f = steel * 0.30;
			if (r < 1.62) f = steel;
			if (abs(r - 1.40) < 0.045) f = vec3(0.42, 0.265, 0.035);
			if (abs(r - 1.55) < 0.02 || abs(r - 1.26) < 0.025) f = vec3(0.018);
			if (r < 1.16) {
				vec2 h = abs(fract(p * 9.0) - 0.5);
				f = max(h.x, h.y) > 0.36 ? vec3(0.085) : vec3(0.010);
				float arm = min(abs(u.x), abs(u.y));
				if (arm < 0.23) f = vec3(0.02);
				if (arm < 0.19) f = steel * 1.12;
				if (r < 0.30) f = vec3(0.03);
				if (r < 0.26) f = steel * 1.3;
			}
			if (r > 1.45 && length(vec2(fract(a / 6.28318 * 16.0) - 0.5, (r - 1.51) * 4.0)) < 0.16) f = vec3(0.30);
			col = r < 1.68 ? f : col * 0.4;
		}
	}
	// Puddles mirror a little of the cold light.
	float wet = smoothstep(0.800, 0.810, texture(grunge, p * 0.043 + 0.55).r * 0.8 + fine.r * 0.2) * (1.0 - on_lane);
	float glint = smoothstep(0.60, 0.68, texture(grunge, p * vec2(0.05, 0.4) + 0.2).g);
	col = mix(col, mix(vec3(0.028, 0.040, 0.040), vec3(0.085, 0.125, 0.140), glint * 0.7), wet * 0.9);

	vec3 lit = vec3(0.0);
	for (int i = 0; i < 10; i++) {
		float k = smoothstep(7.5, 1.0, distance(p, pools[i].xy));
		lit += mix(vec3(0.62, 0.80, 1.0), vec3(1.55, 0.78, 0.30), pools[i].z) * (step(0.02, k) * 0.12 + step(0.38, k) * 0.20 + k * 0.35);
	}
	ALBEDO = col * (1.0 - 0.4 * smoothstep(0.55, 0.8, fine.b));
	EMISSION = ALBEDO * lit;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += comic_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR);
}
