shader_type spatial;
// Freight yard: concrete slabs, asphalt roads with markings, two railway tracks, tyre marks.
render_mode specular_disabled;
#include "res://scripts/ground.gdshaderinc"

uniform float road_step = 22.0;     // Roads across, SiteLayouts.YARD_STEP.
uniform float road = 2.1;           // Half road width.
uniform vec2 tracks = vec2(-9.0, 13.0); // z of both tracks.
uniform vec2 lamps[8];

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Faded arcs where trucks turned.
float tyres(vec2 p, vec2 c, float r) {
	float d = abs(length(p - c) - r);
	float a = atan(p.y - c.y, p.x - c.x);
	return (smoothstep(0.13, 0.09, d) + smoothstep(0.13, 0.09, abs(d - 0.62))) * smoothstep(0.1, 0.5, sin(a * 1.0 + r * 3.0));
}

void fragment() {
	vec2 p = world.xz;
	vec4 big = texture(grunge, p * 0.021);
	vec4 mid = texture(grunge, p * 0.083 + 0.31);
	vec4 fine = texture(grunge, p * 0.37);
	float cx = (fract(p.x / road_step + 0.5) - 0.5) * road_step;
	vec2 cell = abs(vec2(cx, p.y));
	// Rounded kerb corners.
	vec2 q = cell - road;
	float kerb_d = min(q.x, q.y);
	vec2 e = vec2(1.1) - q;
	if (q.x > 0.0 && q.y > 0.0 && e.x > 0.0 && e.y > 0.0) kerb_d = min(kerb_d, 1.1 - length(e));
	float on_road = 1.0 - smoothstep(-0.02, 0.02, kerb_d);

	// Slabs of two metres, single ones replaced.
	vec2 slab = floor(p * 0.5);
	vec3 concrete = mix(vec3(0.112, 0.110, 0.103), vec3(0.140, 0.136, 0.126), smoothstep(0.38, 0.62, mid.r));
	concrete *= 0.90 + 0.16 * hash22(slab).x;
	vec2 s = abs(fract(p * 0.5) - 0.5);
	concrete *= 1.0 - 0.55 * smoothstep(0.482, 0.492, max(s.x, s.y));
	concrete = mix(concrete, vec3(0.070, 0.065, 0.058), smoothstep(0.66, 0.71, big.r * 0.55 + mid.r * 0.45) * 0.7);
	concrete = mix(concrete, concrete * 1.22, smoothstep(0.74, 0.77, fine.r * 0.4 + mid.g * 0.6) * 0.5);

	vec3 asphalt = mix(vec3(0.052, 0.053, 0.056), vec3(0.070, 0.070, 0.072), smoothstep(0.44, 0.52, mid.r));
	asphalt *= 0.92 + 0.14 * step(0.55, fine.g);
	float worn = smoothstep(0.32, 0.52, fine.r);
	vec2 along = cell.x < cell.y ? vec2(cell.x, p.y) : vec2(cell.y, p.x);
	float far = max(cell.x, cell.y);
	float line = step(along.x, 0.065) * step(0.45, fract(along.y * 0.36)) * step(road + 2.4, far);
	float side = step(abs(along.x - road + 0.22), 0.04) * step(road + 1.2, far) * step(0.12, fract(along.y * 0.21));
	float zebra = step(road + 0.55, far) * step(far, road + 1.9) * step(0.5, fract(along.x * 1.6 + 0.25)) * step(along.x, road - 0.25);
	asphalt = mix(asphalt, vec3(0.30, 0.297, 0.28), max(max(line, side * 0.7), zebra) * worn * 0.8);

	// Hatched loading zones along the kerbs, some of the yellow is gone.
	vec2 zone = vec2(floor(p.x / 5.5), floor(p.y / 6.0));
	vec2 zh = hash22(zone + 3.7);
	vec2 zp = p - (zone + 0.5) * vec2(5.5, 6.0);
	float area = step(zh.x, 0.20) * step(0.0, -box_edge(zp, vec2(2.1, 1.0 + zh.y)));
	float rim = area * step(-0.09, box_edge(zp, vec2(2.1, 1.0 + zh.y)));
	float strip = step(0.35, kerb_d) * step(kerb_d, 1.0) * step(0.72, texture(grunge, floor(p / 7.0) * 0.137).r);
	float yellow = max(max(rim, area * hatch(p, 0.9)), strip * hatch(p, 0.9));
	concrete = mix(concrete, vec3(0.33, 0.215, 0.040), yellow * smoothstep(0.30, 0.44, fine.r * 0.7 + mid.r * 0.3) * 0.82);

	vec3 col = mix(concrete, asphalt, on_road);
	float kerb = 1.0 - smoothstep(0.07, 0.10, abs(kerb_d - 0.09));
	col = mix(col, vec3(0.20, 0.195, 0.18) * (kerb_d < 0.07 ? 0.45 : 1.0), kerb * step(0.0, kerb_d + 0.02));

	// Tracks: ballast and sleepers on the slabs, flush with the asphalt on the roads.
	float tz = abs(p.y - tracks.x) < abs(p.y - tracks.y) ? p.y - tracks.x : p.y - tracks.y;
	float bed = abs(tz) + (fine.r - 0.5) * 0.25;
	if (bed < 1.05) {
		vec3 stones = mix(vec3(0.060, 0.050, 0.043), vec3(0.155, 0.128, 0.105), step(0.5, texture(grunge, p * 1.7).r));
		float sleeper = step(abs(fract(p.x * 1.55) - 0.5), 0.23) * step(abs(tz), 0.80);
		stones = mix(stones, vec3(0.088, 0.055, 0.036) * (0.8 + 0.5 * fine.g), sleeper);
		col = mix(col, stones, (1.0 - on_road) * smoothstep(1.02, 0.97, bed));
		float rail = abs(abs(tz) - 0.42);
		col *= 1.0 - 0.75 * smoothstep(0.13, 0.09, rail);
		col = mix(col, mix(vec3(0.17, 0.085, 0.045), vec3(0.42, 0.41, 0.40), step(rail, 0.022)), step(rail, 0.05));
	}
	float skid = 0.0;
	skid = max(skid, tyres(p, vec2(-5.2, -5.4), 4.1));
	skid = max(skid, tyres(p, vec2(5.6, 5.2), 4.4));
	skid = max(skid, tyres(p, vec2(26.5, -5.0), 4.0));
	skid = max(skid, tyres(p, vec2(-17.0, 5.6), 4.3));
	col *= 1.0 - 0.38 * skid * smoothstep(0.3, 0.6, fine.r);

	float c = cracks(p * 0.42 + (mid.rg - 0.5) * 0.7);
	float where = texture(grunge, p * 0.033 + 0.7).r;
	float crack = (1.0 - smoothstep(0.009, 0.022, c)) * smoothstep(0.50, 0.58, where);
	col *= 1.0 - crack * 0.68;
	col *= 1.0 - 0.35 * smoothstep(0.55, 0.8, fine.b);
	col = blast(col, p, vec3(0.115, 0.104, 0.090), mid.r, fine.r);
	float lit = 0.0;
	for (int i = 0; i < 8; i++) lit += smoothstep(4.2, 0.6, distance(p, lamps[i]));
	ALBEDO = col;
	EMISSION = col * vec3(0.75, 0.92, 1.0) * min(lit, 1.0) * 0.55;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += comic_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR);
}
