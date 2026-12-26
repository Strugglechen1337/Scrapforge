shader_type spatial;
// Glow of the experience pickups: halo, ball of energy with veins, lightning, and the comet on the way to the mech.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;

const vec3 DEEP = vec3(0.01, 0.20, 0.42);
const vec3 CYAN = vec3(0.04, 0.66, 0.85);
const vec3 PALE = vec3(0.62, 1.25, 1.30);

varying flat float kind;
varying flat float flies;
varying flat float seed;
// 1 near the player, 0 far away: only what is within reach crackles.
varying flat float lively;

void vertex() {
	kind = INSTANCE_CUSTOM.x;
	flies = INSTANCE_CUSTOM.y;
	lively = INSTANCE_CUSTOM.z;
	seed = fract(float(INSTANCE_ID) * 0.618);
	float size = length(MODEL_MATRIX[0].xyz);
	vec3 side = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	if (flies > 0.5) {
		// The quad's x axis points where the comet goes.
		vec3 way = vec3(INSTANCE_CUSTOM.z, 0.0, INSTANCE_CUSTOM.w);
		vec2 seen = normalize(vec2(dot(way, side), dot(way, up)) + vec2(0.0001, 0.0));
		vec3 ahead = side * seen.x + up * seen.y;
		up = up * seen.x - side * seen.y;
		side = ahead;
	}
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(side * size, 0.0), vec4(up * size, 0.0), INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}

// A ball in three hard tones with veins and a hot middle. Returns colour and coverage.
vec4 ball(vec2 p, float radius, float t) {
	float r = length(p) / radius;
	float lump = texture(grunge, p / radius * 0.22 + vec2(seed + t * 0.05, seed * 3.1 - t * 0.03)).r;
	float vein = 1.0 - smoothstep(0.012, 0.030, abs(lump - 0.5));
	vec3 col = mix(CYAN, DEEP, smoothstep(0.62, 0.70, r + (lump - 0.5) * 0.4));
	col = mix(col, PALE, max(vein * 0.85, 1.0 - smoothstep(0.24, 0.30, r + (lump - 0.5) * 0.35)));
	col = mix(col, vec3(1.6), 1.0 - smoothstep(0.12, 0.16, length(p / radius - vec2(-0.40, -0.45))));
	col = mix(col, vec3(0.10, 0.85, 1.05), smoothstep(0.86, 0.90, r));
	return vec4(col, 1.0 - smoothstep(0.97, 1.0, r));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float t = TIME;
	float r = length(p);
	vec3 col = vec3(0.08, 0.72, 0.95);
	float a = 0.0;
	if (flies > 0.5) {
		vec2 q = p - vec2(0.52, 0.0);
		float along = clamp(-q.x / 1.45, 0.0, 1.0);
		float streak = texture(grunge, vec2(p.x * 0.10 + t * 1.6, p.y * 1.4 + seed)).r;
		float wide = mix(0.30, 0.05, along);
		float tail = step(q.x, 0.0) * (1.0 - smoothstep(wide - 0.04, wide, abs(q.y) + (streak - 0.5) * 0.22 * along));
		a = tail * (1.0 - along) * 0.85;
		col = mix(col, PALE, smoothstep(0.52, 0.60, streak) * (1.0 - along));
		// Hoops that stay behind.
		for (int i = 0; i < 3; i++) {
			float k = fract(float(i) / 3.0 + t * 1.7);
			vec2 h = (q + vec2(0.15 + k * 0.95, 0.0)) / vec2(0.11, 0.36 - k * 0.12);
			float hoop = 1.0 - smoothstep(0.10, 0.16, abs(length(h) - 0.9));
			a = max(a, hoop * (1.0 - k));
			col = mix(col, PALE, hoop * 0.6);
		}
		a = max(a, pow(max(1.0 - length(q) / 0.46, 0.0), 1.5) * 0.7);
		vec4 core = ball(q, 0.29, t * 3.0);
		col = mix(col, core.rgb, core.a);
		a = max(a, core.a);
	} else {
		float reach = kind < 0.5 ? 0.92 : 0.80;
		a = pow(max(1.0 - r / reach, 0.0), 1.4) * (kind < 0.5 ? 0.34 : 0.50) * mix(0.45, 1.0, lively);
		if (kind > 0.5) {
			// Four forked bolts that jump to a new place several times a second.
			float beat = floor(t * 9.0 + seed * 7.0);
			float ang = atan(p.y, p.x);
			float sector = floor((ang + PI) / (PI * 0.5));
			float mid = (sector + 0.5) * PI * 0.5 - PI;
			float wob = (texture(grunge, vec2(r * 0.55 + beat * 0.37, sector * 0.23 + seed)).r - 0.5) * 1.5;
			float off = abs(ang - mid - wob) * r;
			float inner = kind < 1.5 ? 0.42 : 0.38;
			float on = step(0.35, fract(sin(beat * 12.9 + sector * 78.2 + seed * 31.0) * 43758.5));
			float len = smoothstep(inner, inner + 0.02, r) * (1.0 - smoothstep(0.80, 0.90, r));
			float bolt = (1.0 - smoothstep(0.012, 0.030, off)) * len * on * lively;
			float bolt_glow = (1.0 - smoothstep(0.0, 0.11, off)) * len * on * 0.6 * lively;
			col = mix(col, PALE, bolt);
			a = max(a, max(bolt, bolt_glow));
		}
		if (kind > 2.5) {
			float halo = 1.0 - smoothstep(0.010, 0.022, abs(r - 0.93));
			halo = max(halo, (1.0 - smoothstep(0.006, 0.016, abs(r - 0.86))) * step(0.3, fract(atan(p.y, p.x) * 1.9099 + t * 0.4)));
			a = max(a, halo * 0.75 * lively);
		}
		if (kind > 0.5 && (kind < 1.5 || kind > 2.5)) {
			vec4 core = ball(p, kind < 1.5 ? 0.33 : 0.29, t);
			col = mix(col, core.rgb, core.a);
			a = max(a, core.a);
		}
	}
	ALBEDO = col;
	ALPHA = clamp(a, 0.0, 1.0);
}
