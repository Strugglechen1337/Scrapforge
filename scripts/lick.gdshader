shader_type spatial;
// Fire for particles: four balls of flame from tools/effects/blast_render.gd that burn out with the alpha of
// the particle.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://scripts/book.gdshaderinc"

uniform sampler2D book : filter_linear_mipmap, repeat_disable;
uniform float power = 1.2;

varying flat float cloud;

void vertex() {
	float seed = fract(float(INSTANCE_ID) * 0.618);
	cloud = floor(fract(seed * 7.3) * 4.0);
	float a = seed * 6.28318;
	float size = length(MODEL_MATRIX[0].xyz) * 1.12;
	vec3 right = INV_VIEW_MATRIX[0].xyz * cos(a) + INV_VIEW_MATRIX[1].xyz * sin(a);
	vec3 up = INV_VIEW_MATRIX[1].xyz * cos(a) - INV_VIEW_MATRIX[0].xyz * sin(a);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right * size, 0.0), vec4(up * size, 0.0), vec4(INV_VIEW_MATRIX[2].xyz * size, 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	float left = clamp(COLOR.a, 0.0, 1.0);
	vec4 c = book_page(book, UV, cloud * 4.0 + clamp((1.0 - left) * 3.0, 0.0, 2.999), 4.0);
	float fade = smoothstep(0.0, 0.35, left);
	ALBEDO = c.rgb * power * fade;
	ALPHA = c.a * 0.6 * fade;
}
