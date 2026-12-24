shader_type spatial;
// A drawn flame, comet or tracer behind something that flies. The strip lies along the flight and
// always turns its width to the camera. UV.x runs from the head to the tail.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;

uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;
uniform vec4 hot : source_color = vec4(1.0, 0.95, 0.65, 1.0);
uniform vec4 mid : source_color = vec4(1.0, 0.55, 0.10, 1.0);
uniform vec4 rim : source_color = vec4(0.85, 0.16, 0.03, 1.0);
uniform float power = 2.0;
// How ragged the flame is and how fast it runs back.
uniform float rag = 0.55;
uniform float flow = 3.0;
// Where the strip is widest.
uniform float head = 0.14;
// Drawn rings of pressed air around the flight.
uniform vec4 ring : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform vec2 ring_at = vec2(0.35, 0.62);

varying flat float seed;

void vertex() {
	seed = fract(float(INSTANCE_ID) * 0.618);
	vec3 p = (MODEL_MATRIX * vec4(0.0, VERTEX.y, VERTEX.z, 1.0)).xyz;
	vec3 along = normalize(MODEL_MATRIX[2].xyz);
	vec3 side = normalize(cross(along, CAMERA_POSITION_WORLD - p));
	p += side * VERTEX.x * length(MODEL_MATRIX[0].xyz);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

float hoop(vec2 p, float at) {
	float e = length(vec2((p.x - at) / 0.055, p.y / 0.92));
	return smoothstep(0.70, 0.78, e) * (1.0 - smoothstep(0.98, 1.06, e)) * step(0.35, fract(abs(p.y) * 1.3 + p.x * 9.0 + 0.4));
}

void fragment() {
	float x = UV.x;
	float y = UV.y * 2.0 - 1.0;
	float n = texture(grunge, vec2(x * 0.45 - TIME * flow * 0.35 + seed, y * 0.16 + seed * 5.0)).r - 0.5;
	float body = x < head ? sqrt(max(1.0 - pow(1.0 - x / head, 2.0), 0.0)) : pow(max(1.0 - (x - head) / (1.0 - head), 0.0), 0.8);
	float width = body * (ring.a > 0.0 ? 0.55 : 0.92);
	float d = abs(y + n * rag * 0.5 * x) / max(width, 0.001) + n * rag * (0.35 + x * 1.4);
	float aa = fwidth(d) + 0.02;
	float heat = d + x * 0.75;
	vec3 col = mix(hot.rgb, mid.rgb, smoothstep(0.42, 0.42 + aa, heat));
	col = mix(col, rim.rgb, smoothstep(0.95, 0.95 + aa, heat));
	float shape = (1.0 - smoothstep(1.0 - aa, 1.0, d)) * step(0.001, width);
	float air = max(hoop(vec2(x, y), ring_at.x), hoop(vec2(x, y * 1.45), ring_at.y)) * ring.a;
	ALBEDO = mix(ring.rgb * 1.3, col * power, shape);
	ALPHA = max(shape, air);
}
