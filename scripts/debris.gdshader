shader_type spatial;
// Pieces that fly out of an explosion, bounce once or twice and stay lying for a moment. All of the flight is
// worked out here: an instance only carries where, how fast and when it started, see debris_3d.gd.
render_mode skip_vertex_transform, diffuse_lambert, specular_disabled, cull_disabled;

uniform float now = 0.0;
varying float heat;
varying vec3 paint;

vec3 turned(vec3 p, vec3 axis, float a) {
	return p * cos(a) + cross(axis, p) * sin(a) + axis * dot(axis, p) * (1.0 - cos(a));
}

void vertex() {
	vec3 speed = MODEL_MATRIX[0].xyz;
	vec3 when = MODEL_MATRIX[1].xyz; // start, life, size
	vec3 what = MODEL_MATRIX[2].xyz; // seed, heat, brightness
	float age = max(now - when.x, 0.0);
	float left = 1.0 - age / max(when.y, 0.01);
	vec3 at = MODEL_MATRIX[3].xyz;
	const float g = 15.0;
	float air = age;
	float spin = 1.0;
	for (int hop = 0; hop < 3; hop++) {
		float land = (speed.y + sqrt(max(speed.y * speed.y + 2.0 * g * max(at.y, 0.0), 0.0))) / g;
		if (hop == 2) {
			air = 0.0;
			break;
		}
		if (air < land) {
			break;
		}
		at += vec3(speed.x, 0.0, speed.z) * land;
		at.y = 0.0;
		speed = vec3(speed.x * 0.5, max(g * land - speed.y, 0.0) * 0.32, speed.z * 0.5);
		air -= land;
		spin *= 0.5;
	}
	at += speed * air - vec3(0.0, 0.5 * g * air * air, 0.0);
	float grown = left <= 0.0 ? 0.0 : when.z * smoothstep(0.0, 0.18, left);
	vec3 shape = vec3(1.0 + 0.7 * fract(what.x * 3.7), 0.45 + 0.6 * fract(what.x * 5.3), 0.8 + 0.5 * fract(what.x * 7.9));
	vec3 axis = normalize(vec3(fract(what.x * 11.0) - 0.5, fract(what.x * 13.0) - 0.5, fract(what.x * 17.0) - 0.4));
	float a = what.x * 40.0 + (1.0 - exp(-age * 2.2)) * 16.0 * (0.4 + fract(what.x * 19.0));
	vec3 p = turned(VERTEX * shape, axis, a) * grown;
	vec3 n = turned(normalize(NORMAL / shape), axis, a);
	VERTEX = (VIEW_MATRIX * vec4(at + p + vec3(0.0, when.z * 0.35, 0.0), 1.0)).xyz;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	heat = what.y * exp(-age * 2.6);
	paint = mix(vec3(0.030, 0.029, 0.030), vec3(0.20, 0.155, 0.11), what.z) * (0.7 + 0.6 * fract(what.x * 23.0));
	if (what.z > 1.5) {
		// Ice.
		paint = mix(vec3(0.16, 0.42, 0.62), vec3(0.62, 0.86, 0.95), fract(what.x * 23.0));
	}
}

void fragment() {
	ALBEDO = paint;
	EMISSION = mix(vec3(0.5, 0.03, 0.0), vec3(1.6, 0.55, 0.10), heat) * heat * heat * 2.0;
}
