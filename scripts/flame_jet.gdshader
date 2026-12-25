shader_type spatial;
// The jet of a flamethrower out of a simulation (tools/effects/burn_sim.py): a long picture along the x
// axis of the node that always turns its flat side to the camera.
render_mode unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
#include "res://scripts/veil.gdshaderinc"
#include "res://scripts/book.gdshaderinc"

uniform sampler2D book : filter_linear_mipmap, repeat_disable;
// Loops per second.
uniform float pace = 0.95;
uniform float glow = 0.0;
// 0 out, 1 the full jet.
instance uniform float strength = 0.0;
instance uniform float offset = 0.0;

void vertex() {
	vec3 along = MODEL_MATRIX[0].xyz;
	vec3 from = MODEL_MATRIX[3].xyz;
	vec3 to_eye = normalize(INV_VIEW_MATRIX[3].xyz - from);
	vec3 side = normalize(cross(to_eye, normalize(along)));
	side *= side.y + 0.001 < 0.0 ? -1.0 : 1.0;
	float far = (VERTEX.x + 0.5) * mix(0.35, 1.0, strength);
	vec3 at = from + along * far + side * VERTEX.y * length(MODEL_MATRIX[1].xyz) * mix(0.55, 1.0, strength);
	VERTEX = (VIEW_MATRIX * vec4(at + to_eye * 0.35, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	float page = fract(TIME * pace + offset) * 32.0;
	float a = min(floor(page), 31.0);
	float b = mod(a + 1.0, 32.0);
	vec4 first = texture(book, (vec2(mod(a, 4.0), floor(a / 4.0)) + UV) / vec2(4.0, 8.0));
	vec4 second = texture(book, (vec2(mod(b, 4.0), floor(b / 4.0)) + UV) / vec2(4.0, 8.0));
	vec4 ink = book_linear(mix(first, second, page - a)) * smoothstep(0.0, 0.5, strength);
	ALBEDO = ink.rgb * (1.0 + glow * smoothstep(0.35, 1.0, ink.r));
	ALPHA = ink.a;
}
