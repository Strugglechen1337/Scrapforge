shader_type spatial;
// Houses that collapse. Every chunk falls on its own path; the settled chunks are the rubble.
// INSTANCE_CUSTOM: seconds since the collapse (0 = standing, below 0 = progress of the newest damage
// stage), hit point x, z in house space, damage stage + seed.
render_mode specular_disabled;
#include "res://scripts/comic.gdshaderinc"

const float G = 9.0;

varying vec3 local;
varying vec3 local_n;
varying float surf;
varying float worn;
varying flat vec2 struck;
varying float fallen; // 1 once a chunk lies on the ground

vec3 hash3(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1130, 0.0973) + 0.17);
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

mat3 axis_angle(vec3 a, float r) {
	float s = sin(r), c = cos(r), o = 1.0 - c;
	return mat3(vec3(o * a.x * a.x + c, o * a.x * a.y + a.z * s, o * a.z * a.x - a.y * s),
		vec3(o * a.x * a.y - a.z * s, o * a.y * a.y + c, o * a.y * a.z + a.x * s),
		vec3(o * a.z * a.x + a.y * s, o * a.y * a.z - a.x * s, o * a.z * a.z + c));
}

uniform vec3 dust = vec3(0.255, 0.215, 0.165); // What settles on everything that faces up.
uniform float dust_amount = 0.45;

void vertex() {
	local = VERTEX;
	local_n = NORMAL;
	float code = round(UV.x);
	surf = mod(code, 16.0);
	float t = max(INSTANCE_CUSTOM.x, 0.0);
	float stage = floor(INSTANCE_CUSTOM.w);
	float seed = fract(INSTANCE_CUSTOM.w);
	float fresh = INSTANCE_CUSTOM.x < 0.0 ? -INSTANCE_CUSTOM.x : 1.0;
	worn = max(stage - 1.0 + fresh, 0.0) * step(0.5, stage);
	struck = INSTANCE_CUSTOM.yz;
	fallen = 0.0;
	if ((t > 0.0 || stage > 1.5) && surf != 5.0) {
		float kind = floor(code / 16.0);
		vec3 c = vec3(UV2.x, UV2.y, UV.y);
		vec3 h = hash3(c * 7.3 + seed * 13.0);
		vec2 away = c.xz - INSTANCE_CUSTOM.yz;
		// The crack runs away from the mech, upper parts hang on a moment longer.
		float tl = max(t - length(away) * 0.075 - c.y * 0.055 - h.x * 0.06, 0.0);
		float up = 0.4 + h.y * 1.3;
		float rest = 0.07 + h.z * 0.20;
		float land = (up + sqrt(up * up + 2.0 * G * max(c.y - rest, 0.0))) / G;
		// Shot to pieces from the top and from the side that was hit. What fell stays where it is.
		float order = (1.0 - min(c.y / 3.4, 1.0)) * 0.55 + min(length(away) / 4.0, 1.0) * 0.35 + h.x * 0.08;
		float level = floor(order / 0.10) + 2.0;
		if (level < stage - 0.5) tl = land;
		else if (level < stage + 0.5) tl = max(tl, fresh * 1.6);
		float f = min(tl, land);
		vec2 push = normalize(away + vec2(0.001)) * (0.35 + h.x * 1.0) + normalize(-INSTANCE_CUSTOM.yz + vec2(0.001)) * 0.35;
		vec3 to = c + vec3(push.x * f, up * f - 0.5 * G * f * f, push.y * f);
		to.y = tl >= land ? rest : max(to.y, rest);
		// Walls topple flat, slabs only tilt.
		float turn = kind < 0.5 ? (h.x - 0.5) * 0.7 : (h.y < 0.5 ? -1.0 : 1.0) * (1.25 + h.z * 0.5);
		vec3 axis = kind > 1.5 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0);
		float k = clamp(f / max(land, 0.01), 0.0, 1.0);
		fallen = k;
		mat3 r = axis_angle(vec3(0.0, 1.0, 0.0), (h.z - 0.5) * 1.6 * k) * axis_angle(axis, turn * k * k);
		VERTEX = to + r * (VERTEX - c) * mix(1.0, 0.86, k);
		NORMAL = r * NORMAL;
	}
}

void fragment() {
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	float ao = COLOR.a;
	vec3 n = normalize(local_n);
	vec2 uv = comic_uv(local, n);
	vec4 g = texture(grunge, uv * 0.33);
	vec4 fine = texture(grunge, uv * 1.1);
	vec3 col = base;
	vec3 glow = vec3(0.0);
	if (surf < 1.5) {
		// Plaster that broke off shows the bricks below; brick houses are bare.
		float bare = surf > 0.5 ? 1.0 : smoothstep(0.70, 0.712, g.r * 0.8 + fine.r * 0.2 + (1.0 - ao) * 0.10);
		if (abs(n.y) > 0.7) bare = 0.0;
		vec2 b = uv * vec2(4.4, 9.5);
		b.x += 0.5 * mod(floor(b.y), 2.0);
		vec2 q = fract(b);
		float joint = max(smoothstep(0.10, 0.04, min(q.x, 1.0 - q.x) * 0.9), smoothstep(0.16, 0.08, min(q.y, 1.0 - q.y)));
		float tone = fract(sin(dot(floor(b), vec2(12.99, 78.23))) * 43758.5);
		vec3 brick = (surf > 0.5 ? base : vec3(0.21, 0.085, 0.048)) * (0.78 + 0.42 * step(0.4, tone) * tone);
		brick = mix(brick, brick * 0.42, joint * 0.85);
		float rim = surf > 0.5 ? 0.0 : smoothstep(0.685, 0.70, g.r * 0.8 + fine.r * 0.2 + (1.0 - ao) * 0.10) * (1.0 - bare);
		col = mix(col * (1.0 - rim * 0.55), brick, bare);
		// Soot and rain streaks.
		float streak = texture(grunge, vec2(uv.x * 1.3, uv.y * 0.12)).r;
		col *= mix(1.0, 0.66, smoothstep(0.60, 0.70, streak) * step(abs(n.y), 0.5));
		col *= mix(1.0, 0.72, smoothstep(0.80, 0.83, fine.b + g.b * 0.5));
	} else if (surf > 2.5 && surf < 3.5) {
		col = comic_rust(base, uv, ao, 0.42);
	} else if (surf > 5.5 && surf < 7.5) {
		if (surf > 6.5 && ao > 0.0) {
			// Corrugated sheet: ridge, lit flank, groove, dark flank.
			float w = fract(uv.x * 3.4);
			col *= w < 0.42 ? 1.0 : (w < 0.52 ? 0.52 : (w < 0.88 ? 0.80 : 1.34));
		}
		col = comic_rust(col, uv, ao, 0.13);
		col = mix(col, col * 1.5 + 0.02, smoothstep(0.86, 0.90, fine.b) * 0.5);
	} else if (surf > 7.5 && surf < 8.5) {
		glow = base * 2.6;
	} else if (surf > 8.5 && surf < 9.5) {
		vec3 stripe = mix(vec3(0.020), vec3(0.62, 0.36, 0.03), step(0.5, fract((uv.x + uv.y) * 3.4)));
		col = comic_rust(stripe, uv, ao, 0.18);
	} else if (surf > 9.5) {
		// Cast concrete: soot from above, rust below the joints, chipped patches.
		float streak = texture(grunge, vec2(uv.x * 0.9, uv.y * 0.10)).r;
		col *= mix(1.0, 0.70, smoothstep(0.56, 0.66, streak) * step(abs(n.y), 0.5));
		col = mix(col, vec3(0.20, 0.095, 0.045), smoothstep(0.80, 0.84, streak) * step(abs(n.y), 0.5) * 0.55);
		col *= mix(1.0, 0.80, smoothstep(0.62, 0.66, g.r));
	}
	if (worn > 0.0 && surf != 5.0) {
		// Shell holes: more of them near the side that was hit, black inside, broken edge around.
		float side = 1.0 - smoothstep(0.6, 4.5, distance(local.xz, struck));
		float many = (0.10 + worn * 0.10) * (0.35 + side);
		vec2 cell = uv * 3.1;
		vec2 id = floor(cell);
		vec3 dice = hash3(vec3(id, dot(id, vec2(3.7, 9.1))));
		vec2 d = fract(cell) - 0.5 - (dice.yz - 0.5) * 0.4;
		float r = length(d) + (fine.r - 0.5) * 0.16;
		float size = 0.09 + dice.z * 0.17;
		float here = step(dice.x, many) * step(abs(n.y), 0.6);
		col = mix(col, col * 1.55 + 0.03, here * (1.0 - smoothstep(size + 0.07, size + 0.09, r)));
		col = mix(col, vec3(0.018, 0.015, 0.014), here * (1.0 - smoothstep(size, size + 0.02, r)));
		// Smoke stains creep up from there.
		float soot = smoothstep(0.62, 0.30, g.r + (1.0 - side) * 0.5 - worn * 0.045);
		col = mix(col, vec3(0.022, 0.019, 0.018), soot * min(worn * 0.16, 0.72));
	}
	col *= comic_strokes(uv * 0.55);
	// Rubble steps back behind the fight: less colour, more dirt.
	col = mix(col, vec3(dot(col, vec3(0.3, 0.59, 0.11))) * vec3(1.05, 1.0, 0.94), fallen * 0.55) * mix(1.0, 0.72, fallen);
	// Dust lies on everything that faces up.
	col = mix(col, dust, smoothstep(0.55, 0.85, n.y) * dust_amount);
	ALBEDO = comic_ao(col, ao);
	EMISSION = glow;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += comic_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR);
}
