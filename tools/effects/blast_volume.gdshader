shader_type canvas_item;
// One moment of an explosion as a volume of smoke and fire: lumps that burst out of each other, burning pieces
// that drag smoke behind them, a ring of dust on the ground and bolts of electricity.
// blast_render.gd says where everything is. Writes light and coverage, linear, multiplied with alpha.
render_mode unshaded, blend_disabled;

uniform vec4 puffs[28];      // middle, radius
uniform float puff_heat[28];
uniform int puff_count = 0;
uniform vec4 tail_a[40];     // start, radius
uniform vec4 tail_b[40];     // end, radius
uniform vec2 tail_heat[40];  // heat at start and end
uniform int tail_count = 0;
uniform vec4 bolts[120];     // from, to on the picture
uniform vec2 bolt_look[120]; // width, light
uniform int bolt_count = 0;
uniform vec4 ring = vec4(0.0); // radius, thickness, density, heat
uniform float seat = 0.24;
uniform float pitch = 0.62;
uniform float spread = 1.0;   // how far the lumps have grown, stretches the noise along
uniform float churn = 0.0;    // makes the smoke roll
uniform float erode = 0.0;    // eats the smoke up from its edges
uniform float rough = 0.16;
uniform float fine = 1.0;
uniform float thick = 26.0;
uniform float fire = 7.0;
uniform float crack = 0.7;    // how much hotter it is between the lumps
uniform vec3 soot = vec3(0.07);
uniform vec3 dust = vec3(0.34, 0.27, 0.19);
uniform bool cold = false;
uniform bool ground = true;
uniform vec3 shell = vec3(0.0); // radius, light, darkness of a bubble
uniform vec4 flash = vec4(0.0); // place, size, light

vec3 hash3(ivec3 q) {
	uvec3 v = uvec3(q + ivec3(9000)) * uvec3(1664525u) + uvec3(1013904223u);
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	v ^= v >> 16u;
	v.x += v.y * v.z; v.y += v.z * v.x; v.z += v.x * v.y;
	return vec3(v & uvec3(65535u)) / 32767.5 - 1.0;
}

float noise(vec3 p) {
	vec3 f = floor(p);
	ivec3 i = ivec3(f);
	vec3 r = p - f;
	vec3 w = r * r * r * (r * (r * 6.0 - 15.0) + 10.0);
	float n[8];
	for (int k = 0; k < 8; k++) {
		ivec3 c = ivec3(k & 1, (k >> 1) & 1, (k >> 2) & 1);
		n[k] = dot(hash3(i + c), r - vec3(c));
	}
	return mix(mix(mix(n[0], n[1], w.x), mix(n[2], n[3], w.x), w.y), mix(mix(n[4], n[5], w.x), mix(n[6], n[7], w.x), w.y), w.z);
}

// Round lumps with sharp creases between them, 0 in the creases to about 1.
float lumps(vec3 p, int octaves) {
	float sum = 0.0;
	float size = 0.62;
	vec3 roll = vec3(0.0, -churn, churn * 0.4);
	for (int k = 0; k < octaves; k++) {
		sum += abs(noise(p + roll)) * size * 1.9;
		p = mat3(vec3(0.0, 1.6, 1.2), vec3(-1.6, 0.72, -0.96), vec3(-1.2, -0.96, 1.28)) * p + 3.1;
		roll *= 1.5;
		size *= 0.48;
	}
	return sum;
}

float soft_min(float a, float b, float k) {
	float h = max(k - abs(a - b), 0.0) / k;
	return min(a, b) - h * h * k * 0.25;
}

// x: distance to the surface, y: heat, z: how much of it is dust.
vec3 field(vec3 p, int octaves) {
	float body = 9.0;
	float warm = 0.0;
	float weight = 0.0001;
	for (int k = 0; k < puff_count; k++) {
		vec3 way = p - puffs[k].xyz;
		float d = length(way) - puffs[k].w;
		body = soft_min(body, d, 0.10);
		float near = exp(-max(d + 0.05, 0.0) * 16.0) + 0.0001;
		warm += puff_heat[k] * near;
		weight += near;
	}
	warm /= weight;
	float tail = 9.0;
	float tail_warm = 0.0;
	for (int k = 0; k < tail_count; k++) {
		vec3 along = tail_b[k].xyz - tail_a[k].xyz;
		float t = clamp(dot(p - tail_a[k].xyz, along) / max(dot(along, along), 0.00001), 0.0, 1.0);
		float d = length(p - tail_a[k].xyz - along * t) - mix(tail_a[k].w, tail_b[k].w, t);
		if (d < tail) {
			tail = d;
			tail_warm = mix(tail_heat[k].x, tail_heat[k].y, t);
		}
	}
	float d = min(body, tail);
	if (tail < body) {
		warm = tail_warm;
	}
	float is_dust = 0.0;
	if (ring.z > 0.0) {
		float r = length(p.xz);
		float around = 9.0;
		around = length(vec2(r - ring.x, (ground ? max(p.y - ring.y * 0.4, 0.0) : p.y) * 1.3)) - ring.y;
		if (around < d) {
			d = around;
			warm = ring.w;
			is_dust = 1.0;
		}
	}
	if (d > 0.35) {
		return vec3(d - 0.25, warm, is_dust);
	}
	vec3 at = p / mix(1.0, spread, is_dust > 0.5 ? 0.6 : 1.0);
	float bumps = lumps(at * 5.2 * fine, octaves);
	float amount = rough * (is_dust > 0.5 ? 0.45 : (tail < body ? 0.30 : 1.0));
	d += amount * (0.55 - bumps);
	d += erode * (0.35 + 0.9 * noise(at * 7.0 + 11.0));
	// The creases lie deeper and are hotter, the lumps that stick out have cooled down.
	warm *= max(0.0, 1.0 + crack * (0.55 - bumps) * 2.3);
	return vec3(d, warm, is_dust);
}

vec3 glow_of(float heat) {
	float h = clamp(heat, 0.0, 1.35);
	if (cold) {
		vec3 c = mix(vec3(0.0, 0.03, 0.22), vec3(0.01, 0.34, 1.0), smoothstep(0.05, 0.5, h));
		c = mix(c, vec3(0.10, 0.85, 1.0), smoothstep(0.35, 0.85, h));
		c = mix(c, vec3(0.75, 1.0, 1.0), smoothstep(0.8, 1.25, h));
		return c * pow(h, 1.8) * 1.6;
	}
	vec3 c = mix(vec3(0.35, 0.008, 0.0), vec3(1.0, 0.10, 0.004), smoothstep(0.08, 0.40, h));
	c = mix(c, vec3(1.0, 0.27, 0.014), smoothstep(0.35, 0.72, h));
	c = mix(c, vec3(1.0, 0.50, 0.075), smoothstep(0.68, 1.02, h));
	c = mix(c, vec3(1.0, 0.84, 0.46), smoothstep(0.98, 1.28, h));
	return c * pow(h, 2.6) * 2.2;
}

float to_bolt(vec2 p, vec4 s) {
	vec2 way = s.zw - s.xy;
	float t = clamp(dot(p - s.xy, way) / max(dot(way, way), 0.00001), 0.0, 1.0);
	return length(p - s.xy - way * t);
}

void fragment() {
	vec2 page = vec2(UV.x * 2.0 - 1.0, (1.0 - UV.y - seat) * 2.0);
	float s = sin(pitch);
	float c = cos(pitch);
	vec3 ahead = vec3(0.0, -s, -c);
	vec3 up = vec3(0.0, c, -s);
	vec3 from = vec3(page.x, 0.0, 0.0) + up * page.y - ahead * 2.2;
	vec3 sun = normalize(vec3(-0.45, 0.80, 0.40));
	vec3 light = vec3(0.0);
	float through = 1.0;
	float t = 0.6 + fract(sin(dot(floor(UV / TEXTURE_PIXEL_SIZE), vec2(12.99, 78.23))) * 43758.5) * 0.012;
	for (int i = 0; i < 190; i++) {
		vec3 p = from + ahead * t;
		if (t > 3.9 || through < 0.01 || (ground && p.y < -0.01)) {
			break;
		}
		vec3 f = field(p, 5);
		if (f.x > 0.02) {
			t += max(f.x * 0.55, 0.012);
			continue;
		}
		float step_ = 0.013;
		float dense = smoothstep(0.02, -0.07, f.x) * (f.z > 0.5 ? thick * ring.z : thick);
		// How much smoke lies between here and the sun.
		float shade = 0.0;
		for (int k = 1; k <= 5; k++) {
			float far = 0.028 * float(k * k) * 0.62 + 0.02;
			shade += smoothstep(0.03, -0.08, field(p + sun * far, 2).x) * (0.025 + 0.02 * float(k));
		}
		float lit = exp(-shade * 13.0);
		vec3 paint = mix(soot, dust, f.z);
		float open = smoothstep(-0.10, 0.02, f.x);
		vec3 tone = paint * (vec3(1.0, 0.95, 0.88) * lit * 2.3 + vec3(0.36, 0.42, 0.52) * (0.35 + 0.65 * open) * (0.55 + 0.45 * clamp(p.y * 2.0 + 0.5, 0.0, 1.0)));
		// The fire shines on the smoke around it.
		vec3 shine = vec3(0.0);
		for (int k = 0; k < puff_count; k++) {
			float gap = length(p - puffs[k].xyz) / max(puffs[k].w, 0.02);
			shine += glow_of(puff_heat[k] * 0.9) / (0.7 + gap * gap * gap);
		}
		tone += paint * shine * 0.9;
		float solid = 1.0 - exp(-dense * step_);
		light += through * solid * (tone + glow_of(f.y) * fire);
		through *= 1.0 - solid;
		t += step_;
	}
	float alpha = 1.0 - through;
	vec3 extra = vec3(0.0);
	if (shell.x > 0.0) {
		vec2 q = page;
		float r = length(q) / shell.x;
		float rim = smoothstep(0.80, 0.985, r) * (1.0 - smoothstep(0.985, 1.02, r));
		float inside = 1.0 - smoothstep(0.96, 1.01, r);
		float veins = pow(1.0 - clamp(abs(noise(vec3(q * 5.0, churn * 2.0))) * 3.0, 0.0, 1.0), 5.0) * inside;
		extra += vec3(0.10, 0.62, 1.0) * (rim * rim * 1.5 + veins * 0.35 * r) * shell.y;
		float dark = inside * shell.z * (0.35 + 0.65 * r * r);
		light = light * (1.0 - dark * 0.3) + vec3(0.010, 0.030, 0.085) * dark;
		alpha = max(alpha, dark);
	}
	float core = 0.0;
	float halo = 0.0;
	for (int k = 0; k < bolt_count; k++) {
		float d = to_bolt(page, bolts[k]);
		float w = bolt_look[k].x;
		core = max(core, (1.0 - smoothstep(w * 0.25, w, d)) * bolt_look[k].y);
		halo = max(halo, w * w / (d * d + w * w * 1.2) * bolt_look[k].y);
	}
	// A bolt that dies turns from white to blue.
	extra += mix(vec3(0.05, 0.50, 1.0), vec3(0.72, 1.0, 1.0), smoothstep(0.15, 0.75, core)) * core * 3.0;
	extra += vec3(0.03, 0.40, 1.0) * halo * 1.1;
	if (flash.w > 0.0) {
		float d = length(page - flash.xy) / flash.z;
		vec3 tint = cold ? vec3(0.25, 0.8, 1.0) : vec3(1.0, 0.62, 0.22);
		extra += (tint * exp(-d * d * 3.0) + vec3(1.0) * exp(-d * d * 14.0)) * flash.w;
	}
	COLOR = vec4(light + extra * mix(1.0, 0.7, alpha), alpha);
}
