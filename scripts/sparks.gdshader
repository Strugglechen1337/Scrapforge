shader_type spatial;
// Glowing splinters of an explosion, drawn as streaks along their flight. The flight is worked out here,
// see debris_3d.gd.
render_mode skip_vertex_transform, unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float now = 0.0;
varying float left;
varying float cold;

void vertex() {
	vec3 speed = MODEL_MATRIX[0].xyz;
	vec3 when = MODEL_MATRIX[1].xyz; // start, life, size
	cold = MODEL_MATRIX[2].x;
	float drag = 3.6;
	float age = max(now - when.x, 0.0);
	left = clamp(1.0 - age / max(when.y, 0.01), 0.0, 1.0);
	float slow = exp(-drag * age);
	vec3 at = MODEL_MATRIX[3].xyz + speed * (1.0 - slow) / drag - vec3(0.0, 2.6 * age * age, 0.0);
	at.y = max(at.y, 0.03);
	vec3 moves = speed * slow - vec3(0.0, 5.2 * age, 0.0);
	vec3 along = (VIEW_MATRIX * vec4(moves, 0.0)).xyz;
	vec2 dir = normalize(along.xy + vec2(0.0001, 0.0));
	float wide = when.z * (left > 0.0 ? 1.0 : 0.0);
	float long_ = wide + min(length(along.xy) * 0.042, 0.85) * (left > 0.0 ? 1.0 : 0.0);
	vec3 seen = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	// The head is at the front, the streak behind it.
	seen.xy += dir * (VERTEX.x - 0.5) * long_ + vec2(-dir.y, dir.x) * VERTEX.y * wide;
	VERTEX = seen;
}

void fragment() {
	// With anti-aliasing UV can lie just outside the strip. A power of a negative number is not a number, and
	// the glow would blow that one pixel up into a white ball.
	float across = clamp(1.0 - abs(UV.y - 0.5) * 2.0, 0.0, 1.0);
	float shape = across * across * pow(clamp(UV.x, 0.0, 1.0), 1.6);
	vec3 warm = mix(vec3(0.9, 0.10, 0.01), vec3(1.0, 0.62, 0.20), smoothstep(0.15, 0.7, left));
	warm = mix(warm, vec3(1.0, 0.92, 0.72), smoothstep(0.65, 1.0, left) * across);
	vec3 blue = mix(vec3(0.02, 0.25, 1.0), vec3(0.55, 0.95, 1.0), smoothstep(0.2, 0.9, left));
	ALBEDO = mix(warm, blue, cold) * 2.4;
	ALPHA = shape * smoothstep(0.0, 0.35, left);
}
