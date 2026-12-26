// Shared by the grounds of all arenas.
#include "res://scripts/comic.gdshaderinc"

uniform vec3 craters[10]; // x, z, radius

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

// Blows the craters into a ground of colour `col`: lit far wall, dark near wall, thrown-up rim of `dirt`.
vec3 blast(vec3 col, vec2 p, vec3 dirt, float mid, float fine) {
	for (int i = 0; i < 10; i++) {
		vec2 d = p - craters[i].xy;
		float r = craters[i].z;
		if (abs(d.x) < r * 1.7 && abs(d.y) < r * 1.7) {
			float q = length(d) / r + (mid - 0.5) * 0.30 + (fine - 0.5) * 0.12;
			float hole = 1.0 - smoothstep(0.96, 1.0, q);
			float rim = smoothstep(0.98, 1.02, q) * (1.0 - smoothstep(1.22, 1.30, q));
			float side = dot(normalize(d + 0.001), normalize(vec2(-0.57, -0.82)));
			vec3 inside = mix(vec3(0.030, 0.024, 0.020), vec3(0.115, 0.086, 0.060), smoothstep(-0.1, 0.0, -side * smoothstep(0.30, 0.9, q) - 0.18));
			inside = mix(vec3(0.022, 0.018, 0.016), inside, smoothstep(0.42, 0.50, q));
			col = mix(col, inside, hole);
			col = mix(col, dirt * mix(0.75, 1.35, step(0.0, side)), rim * 0.85);
		}
	}
	return col;
}

// 1 on a yellow stripe of a hatched area.
float hatch(vec2 p, float per_metre) {
	return step(0.5, fract((p.x + p.y) * per_metre));
}

float box_edge(vec2 p, vec2 half_size) {
	vec2 d = abs(p) - half_size;
	return max(d.x, d.y);
}
