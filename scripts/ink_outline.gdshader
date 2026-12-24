shader_type spatial;
// Ink lines around everything. Raw depth is linear across a flat surface in screen space, so its
// second difference is zero on planes and jumps at outlines and creases: no normal buffer needed.
render_mode unshaded, depth_test_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled, fog_disabled, blend_mix, cull_disabled;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float width = 1.15;
uniform float strength = 0.88;
uniform vec4 ink : source_color = vec4(0.028, 0.022, 0.024, 1.0);

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 px = width * max(VIEWPORT_SIZE.y / 1080.0, 1.0) / VIEWPORT_SIZE;
	float c = textureLod(depth, SCREEN_UV, 0.0).r;
	float l = textureLod(depth, SCREEN_UV - vec2(px.x, 0.0), 0.0).r;
	float r = textureLod(depth, SCREEN_UV + vec2(px.x, 0.0), 0.0).r;
	float u = textureLod(depth, SCREEN_UV - vec2(0.0, px.y), 0.0).r;
	float d = textureLod(depth, SCREEN_UV + vec2(0.0, px.y), 0.0).r;
	float e = max(abs(l + r - 2.0 * c), abs(u + d - 2.0 * c)) / max(c, 1e-6);
	ALBEDO = ink.rgb;
	ALPHA = smoothstep(0.0045, 0.0125, e) * strength;
}
