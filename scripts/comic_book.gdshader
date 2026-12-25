shader_type spatial;
// An explosion: one of the books from tools/effects/blast_render.gd, always turned to the camera.
// The books carry their colours multiplied with alpha: smoke covers, fire only adds light.
render_mode unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled, cull_disabled, fog_disabled;
#include "res://scripts/veil.gdshaderinc"
#include "res://scripts/book.gdshaderinc"

uniform sampler2D book : filter_linear_mipmap, repeat_disable;
// Height of the seat of the explosion within the frame, 0 bottom to 1 top.
uniform float seat = 0.5;
uniform float glow = 1.0;
uniform float grid = 6.0;
instance uniform float page = 0.0;
instance uniform float turn = 0.0;
instance uniform float flip = 1.0;

void vertex() {
	vec2 p = VERTEX.xy;
	p.x *= flip;
	p = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * p;
	p.y += 0.5 - seat;
	MODELVIEW_MATRIX = VIEW_MATRIX * MODEL_MATRIX;
	vec3 at = MODELVIEW_MATRIX[3].xyz + vec3(p * length(MODEL_MATRIX[0].xyz), 0.0);
	// Drawn nearer to the camera at the same size on the screen, so the floor does not cut it off.
	at *= 1.0 - 0.5 * length(MODEL_MATRIX[0].xyz) / max(length(at), 1.0);
	POSITION = PROJECTION_MATRIX * vec4(at, 1.0);
	VERTEX = at;
	MODELVIEW_MATRIX = mat4(1.0);
}

void fragment() {
	vec4 ink = book_page(book, UV, page, grid);
	ink *= mix(0.30, 1.0, hero_gap(VERTEX, VIEW_MATRIX));
	ALBEDO = ink.rgb * (1.0 + glow * smoothstep(0.35, 1.0, max(ink.r, ink.b)));
	ALPHA = ink.a;
}
