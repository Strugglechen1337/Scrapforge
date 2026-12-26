shader_type spatial;
// Ground of the ruined city: broken asphalt, kerbs, dirt lots, cracks and craters.
render_mode specular_disabled;
#include "res://scripts/comic.gdshaderinc"

uniform vec2 block = vec2(12.0, 10.0); // Must match CityBlocks.BLOCK.
uniform float road = 1.9;              // Half road width, CityBlocks.ROAD.
uniform vec3 craters[10];              // x, z, radius

varying vec3 world;

vec2 hash22(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

// Distance to the nearest border of irregular cells: crack lines.
float cracks(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	float a = 8.0, b = 8.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) {
		vec2 g = vec2(float(x), float(y));
		vec2 r = g + hash22(i + g) - f;
		float d = dot(r, r);
		if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
	}
	return sqrt(b) - sqrt(a);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	vec4 big = texture(grunge, p * 0.021);
	vec4 mid = texture(grunge, p * 0.083 + 0.31);
	vec4 fine = texture(grunge, p * 0.37);
	vec2 cell = abs(fract(p / block + 0.5) - 0.5) * block; // distance to the road axes
	float to_road = min(cell.x, cell.y) + (mid.r - 0.5) * 0.35;
	float on_road = 1.0 - smoothstep(road - 0.03, road + 0.03, to_road);
	float walk = (1.0 - on_road) * (1.0 - smoothstep(road + 0.72, road + 0.76, to_road));
	vec3 dirt = mix(vec3(0.150, 0.112, 0.075), vec3(0.225, 0.172, 0.118), smoothstep(0.38, 0.44, mid.r));
	dirt = mix(dirt, vec3(0.100, 0.076, 0.055), smoothstep(0.66, 0.70, big.r * 0.6 + mid.r * 0.4));
	vec3 asphalt = mix(vec3(0.088, 0.080, 0.074), vec3(0.122, 0.110, 0.098), smoothstep(0.45, 0.50, mid.r));
	// Faded centre line and crossings.
	vec2 along = cell.x < cell.y ? vec2(cell.x, p.y) : vec2(cell.y, p.x);
	float line = step(along.x, 0.07) * step(0.45, fract(along.y * 0.42)) * step(road + 0.6, max(cell.x, cell.y));
	float zebra = step(road + 0.25, max(cell.x, cell.y)) * step(max(cell.x, cell.y), road + 1.15) * step(0.5, fract(along.x * 1.55)) * step(along.x, road - 0.2);
	asphalt = mix(asphalt, vec3(0.34, 0.31, 0.25), max(line, zebra * 0.8) * smoothstep(0.35, 0.55, fine.r) * 0.75);
	vec3 slab = mix(vec3(0.205, 0.185, 0.160), vec3(0.250, 0.226, 0.194), step(0.5, hash22(floor(p * 1.25)).x));
	vec2 s = abs(fract(p * 1.25) - 0.5);
	slab *= 1.0 - 0.6 * smoothstep(0.465, 0.485, max(s.x, s.y));
	vec3 col = mix(dirt, asphalt, on_road);
	col = mix(col, slab, walk * smoothstep(0.30, 0.36, big.r * 0.4 + fine.r * 0.6));
	float kerb = smoothstep(0.05, 0.02, abs(to_road - road));
	col *= 1.0 - kerb * 0.6;
	// Dirt drifts over everything.
	float drift = smoothstep(0.60, 0.64, big.r * 0.55 + mid.r * 0.45);
	col = mix(col, dirt, drift * 0.85);
	float c = cracks(p * 0.62 + (mid.rg - 0.5) * 0.7);
	float crack = (1.0 - smoothstep(0.012, 0.030, c)) * smoothstep(0.40, 0.52, texture(grunge, p * 0.033 + 0.7).r);
	col *= 1.0 - crack * 0.72;
	col = mix(col, col * 1.28, (1.0 - smoothstep(0.03, 0.055, c)) * (1.0 - crack) * smoothstep(0.46, 0.55, texture(grunge, p * 0.033 + 0.7).r) * 0.6);
	col *= 1.0 - 0.45 * smoothstep(0.55, 0.8, fine.b);
	// Craters: lit far wall, dark near wall, thrown-up rim.
	for (int i = 0; i < 10; i++) {
		vec2 d = p - craters[i].xy;
		float r = craters[i].z;
		if (abs(d.x) < r * 1.7 && abs(d.y) < r * 1.7) {
			float q = length(d) / r + (mid.r - 0.5) * 0.30 + (fine.r - 0.5) * 0.12;
			float hole = 1.0 - smoothstep(0.96, 1.0, q);
			float rim = smoothstep(0.98, 1.02, q) * (1.0 - smoothstep(1.22, 1.30, q));
			float side = dot(normalize(d + 0.001), normalize(vec2(-0.57, -0.82)));
			vec3 inside = mix(vec3(0.030, 0.024, 0.020), vec3(0.115, 0.086, 0.060), smoothstep(-0.1, 0.0, -side * smoothstep(0.30, 0.9, q) - 0.18));
			inside = mix(vec3(0.022, 0.018, 0.016), inside, smoothstep(0.42, 0.50, q));
			col = mix(col, inside, hole);
			col = mix(col, dirt * mix(0.75, 1.35, step(0.0, side)), rim * 0.85);
		}
	}
	ALBEDO = col * (0.94 + 0.12 * step(0.5, fine.g));
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += comic_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR);
}
