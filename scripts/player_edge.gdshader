shader_type spatial;
// Contour of light round whatever the player controls. Drawn after the ink and the swarm, so it is
// the one bright line in a crowd. `strength` follows how many stand close.
render_mode unshaded, cull_front, depth_draw_never, shadows_disabled, fog_disabled, ambient_light_disabled, blend_mix;
stencil_mode read, compare_not_equal, 1;
uniform vec4 tint : source_color = vec4(0.62, 0.95, 1.0, 1.0);
uniform float strength = 0.0;
uniform float width = 2.6;

void vertex() {
	vec4 at = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec2 way = (PROJECTION_MATRIX * vec4(MODELVIEW_NORMAL_MATRIX * NORMAL, 0.0)).xy;
	float px = width * max(VIEWPORT_SIZE.y / 1080.0, 0.6);
	at.xy += normalize(way + vec2(1e-5)) * px / VIEWPORT_SIZE * 2.0 * at.w;
	POSITION = at;
}

void fragment() {
	ALBEDO = tint.rgb * 1.25;
	ALPHA = strength;
}
