// Shared look of the comic style: painted surfaces, hard light bands, no textures except one grunge map.
// Vertex data comes from tools/blender/concept/kit.py.
uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;

const vec3 RUST_DARK = vec3(0.105, 0.040, 0.020);
const vec3 RUST_LIGHT = vec3(0.300, 0.115, 0.045);

vec2 comic_uv(vec3 p, vec3 n) {
	vec3 a = abs(n);
	return a.y > a.x && a.y > a.z ? p.xz : (a.x > a.z ? p.zy : p.xy);
}

// Brush strokes in three steps, the way a panel is shaded by hand.
float comic_strokes(vec2 uv) {
	float s = texture(grunge, uv).g;
	return 0.90 + 0.10 * smoothstep(0.30, 0.36, s) + 0.10 * smoothstep(0.66, 0.72, s);
}

// Rust patches with a dark rim, more of them where dirt collects.
vec3 comic_rust(vec3 col, vec2 uv, float ao, float amount) {
	vec4 g = texture(grunge, uv * 0.55);
	float v = g.r * 0.74 + texture(grunge, uv * 2.3).r * 0.20 + (1.0 - ao) * 0.22;
	float edge = 1.0 - amount;
	float body = smoothstep(edge, edge + 0.018, v);
	float rim = smoothstep(edge - 0.03, edge - 0.012, v) * (1.0 - body);
	vec3 flakes = mix(RUST_DARK, RUST_LIGHT, smoothstep(0.35, 0.65, g.g));
	return mix(mix(col, col * 0.45, rim), flakes, body);
}

vec3 comic_ao(vec3 col, float ao) {
	return col * mix(vec3(0.20, 0.19, 0.24), vec3(1.0), smoothstep(0.05, 0.95, ao));
}

// Colours and normals between the corners of a triangle can end up a hair below zero or without a
// length. Some phones turn that into a black or white spot for one picture.
vec3 comic_colour(vec3 c) {
	return pow(max(c, vec3(0.0)), vec3(2.2));
}

vec3 comic_way(vec3 v) {
	return v / max(length(v), 0.0001);
}

// Right next to a lamp the light would grow without end and burn everything white.
const float NEAREST = 1.1;

// Two hard light bands and a small highlight on metal.
vec3 comic_diffuse(vec3 n, vec3 l, float atten, vec3 color) {
	float d = dot(n, l);
	atten = min(atten, NEAREST);
	float band = smoothstep(0.0, 0.07, d) * 0.52 + smoothstep(0.42, 0.50, d) * 0.48;
	return color * band * smoothstep(0.02, 0.35, atten) * atten * 0.318;
}
