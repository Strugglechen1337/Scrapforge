shader_type spatial;
// Drawn fire for particles: licks of white, yellow and red with hard edges that turn into dark smoke.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://scripts/veil.gdshaderinc"

uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;
uniform vec4 hot : source_color = vec4(1.0, 0.92, 0.55, 1.0);
uniform vec4 mid : source_color = vec4(1.0, 0.52, 0.08, 1.0);
uniform vec4 low : source_color = vec4(0.80, 0.13, 0.02, 1.0);
uniform vec4 ash : source_color = vec4(0.12, 0.09, 0.08, 1.0);
uniform float power = 2.0;
uniform float soot = 1.0;
// 1: opens up in front of the player.
uniform float veil = 0.0;

varying flat float seed;

void vertex() {
	seed = fract(float(INSTANCE_ID) * 0.618);
	float size = length(MODEL_MATRIX[0].xyz);
	mat4 facing = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * facing * mat4(vec4(size, 0.0, 0.0, 0.0), vec4(0.0, size, 0.0, 0.0), vec4(0.0, 0.0, size, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float age = 1.0 - COLOR.a;
	float lump = texture(grunge, UV * 0.30 + vec2(seed, seed * 3.7 + TIME * 0.25)).r;
	float r = length(p) + (lump - 0.5) * 1.0;
	float left = mix(0.72, -0.2, smoothstep(0.35, 1.0, age));
	float shape = 1.0 - smoothstep(left, left + 0.04, r);
	float heat = r + age * 0.95;
	vec3 col = mix(hot.rgb * power, mid.rgb * power, smoothstep(0.34, 0.38, heat));
	col = mix(col, low.rgb * power * 0.8, smoothstep(0.66, 0.70, heat));
	col = mix(col, ash.rgb, smoothstep(0.98, 1.02, heat) * soot);
	ALBEDO = col;
	ALPHA = shape * mix(1.0, mix(0.10, 1.0, hero_gap(VERTEX, VIEW_MATRIX)), veil);
}
