shader_type spatial;
// Marks where the player is on the screen, so that player_edge.gdshader only draws outside of it.
render_mode unshaded, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled, ambient_light_disabled, cull_disabled;
stencil_mode write, compare_always, 1;

void fragment() {
	ALBEDO = vec3(0.0);
	ALPHA = 0.0;
}
