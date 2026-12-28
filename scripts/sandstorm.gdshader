shader_type spatial;
// Sand between the camera and the ground. Thin around the player, so nothing hides there.
render_mode unshaded, depth_test_disabled, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;
uniform float haze = 0.0;
uniform vec2 wind = vec2(1.0, 0.0);
uniform vec3 dark = vec3(0.42, 0.27, 0.13);
uniform vec3 light = vec3(0.72, 0.52, 0.30);

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float wide = VIEWPORT_SIZE.x / VIEWPORT_SIZE.y;
	vec2 p = (SCREEN_UV - 0.5) * vec2(wide, 1.0);
	// The camera looks down at an angle: the world turns a little on the screen.
	vec2 way = normalize(vec2(wind.x * 0.86 - wind.y * 0.5, wind.x * 0.34 + wind.y * 0.6));
	vec2 q = vec2(dot(p, way), dot(p, vec2(-way.y, way.x)));
	float big = texture(grunge, vec2(q.x * 0.22 - TIME * 0.34, q.y * 0.55)).r;
	float mid = texture(grunge, vec2(q.x * 0.35 - TIME * 0.80, q.y * 1.7 + 0.3)).r;
	float fine = texture(grunge, vec2(q.x * 0.30 - TIME * 1.5, q.y * 6.0)).a;
	float veil = smoothstep(0.35, 0.85, big * 0.6 + mid * 0.4);
	float streak = smoothstep(0.62, 0.95, fine) * smoothstep(0.35, 0.7, mid);
	float rim = smoothstep(0.18, 0.72, length(p * vec2(0.72, 1.0)));
	ALBEDO = mix(dark, light, veil) * 0.75;
	ALPHA = haze * clamp(0.05 + veil * mix(0.16, 0.46, rim) + streak * 0.22 + rim * 0.22, 0.0, 0.72);
}
