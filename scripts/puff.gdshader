shader_type spatial;
// Smoke and dust for particles: four clouds from tools/effects/blast_render.gd in four ages. The alpha of the
// particle says how old the cloud is, its colour tints it.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://scripts/book.gdshaderinc"

uniform sampler2D book : filter_linear_mipmap, repeat_disable;
uniform float opacity = 0.85;
// Firelight from within, for the smoke of explosions.
uniform float ember = 0.0;

varying flat float cloud;

void vertex() {
	float seed = fract(float(INSTANCE_ID) * 0.618);
	cloud = floor(fract(seed * 7.3) * 4.0);
	// The clouds are lit from the upper left: they are only tilted a little.
	float a = (fract(seed * 13.7) - 0.5) * 1.3;
	float size = length(MODEL_MATRIX[0].xyz) * 1.12;
	vec3 right = INV_VIEW_MATRIX[0].xyz * cos(a) + INV_VIEW_MATRIX[1].xyz * sin(a);
	vec3 up = INV_VIEW_MATRIX[1].xyz * cos(a) - INV_VIEW_MATRIX[0].xyz * sin(a);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right * size, 0.0), vec4(up * size, 0.0), vec4(INV_VIEW_MATRIX[2].xyz * size, 0.0), MODEL_MATRIX[3]);
}

void fragment() {
	float left = clamp(COLOR.a * 1.25, 0.0, 1.0);
	float age = clamp((1.0 - left) * 3.0, 0.0, 2.999);
	vec4 c = book_page(book, UV, cloud * 4.0 + age, 4.0);
	vec3 tint = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	float fade = opacity * smoothstep(0.0, 0.45, left);
	// The clouds are painted in a light grey.
	ALBEDO = (c.rgb * tint * 1.45 + vec3(1.0, 0.16, 0.02) * ember * left * left * c.a) * fade;
	ALPHA = c.a * fade;
}
