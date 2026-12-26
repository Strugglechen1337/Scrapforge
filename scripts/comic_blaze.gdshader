shader_type spatial;
// Flames and smoke out of a simulation (tools/effects/burn_sim.py), in an endless loop of 8 x 8 pages,
// many at once in one draw call.
// INSTANCE_CUSTOM: place in the loop, 1 to open up in front of the player, mirrored below 0, brightness.
render_mode unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
#include "res://scripts/veil.gdshaderinc"
#include "res://scripts/book.gdshaderinc"

uniform sampler2D book : filter_linear_mipmap, repeat_disable;
uniform float seat = 0.08;
uniform float glow = 0.0;
// Light in the air around a flame.
uniform float halo = 0.0;
// Loops per second.
uniform float pace = 0.9;
// Moves towards the camera, as a share of the size.
uniform float pull = 0.2;

varying flat vec4 inst;

void vertex() {
	inst = INSTANCE_CUSTOM;
	float size = length(MODEL_MATRIX[0].xyz);
	vec2 p = VERTEX.xy;
	p.x *= inst.z < 0.0 ? -1.0 : 1.0;
	p.y += 0.5 - seat;
	vec3 at = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz + vec3(p * size, 0.0);
	at *= 1.0 - pull * size / max(length(at), 1.0);
	POSITION = PROJECTION_MATRIX * vec4(at, 1.0);
	VERTEX = at;
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	float page = fract(TIME * pace + inst.x) * 64.0;
	float a = min(floor(page), 63.0);
	float b = mod(a + 1.0, 64.0);
	vec4 first = texture(book, (vec2(mod(a, 8.0), floor(a / 8.0)) + UV) / 8.0);
	vec4 second = texture(book, (vec2(mod(b, 8.0), floor(b / 8.0)) + UV) / 8.0);
	vec4 ink = book_linear(mix(first, second, page - a));
	ink *= mix(1.0, mix(0.22, 1.0, hero_gap(VERTEX, VIEW_MATRIX)), inst.y);
	// Bright smoke is cold: no glow of a fire below it.
	ink.rgb = mix(ink.rgb, vec3(dot(ink.rgb, vec3(0.25, 0.5, 0.25))), smoothstep(1.4, 2.0, inst.w));
	ink.rgb *= inst.w * (1.0 + glow * smoothstep(0.35, 1.0, ink.r));
	float near = clamp(1.0 - length((UV - vec2(0.5, 0.66)) * vec2(2.0, 2.9)), 0.0, 1.0);
	ALBEDO = ink.rgb + vec3(1.0, 0.33, 0.06) * near * near * halo * (0.92 + 0.08 * sin(TIME * 7.0 + inst.x * 40.0));
	ALPHA = ink.a;
}
