shader_type spatial;
// A cloud of gas that creeps over the ground, drawn as a few flat layers.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;
uniform float amount = 0.0;
uniform float seed = 0.0;

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	float r = length(p);
	float big = texture(grunge, p * 0.16 + seed + vec2(TIME * 0.022, -TIME * 0.014)).r;
	float mid = texture(grunge, p * 0.40 - seed + vec2(-TIME * 0.030, TIME * 0.026)).r;
	float body = smoothstep(0.30, 0.66, big * 0.6 + mid * 0.4);
	float rim = 1.0 - smoothstep(0.55, 1.0, r + (mid - 0.5) * 0.5);
	ALBEDO = mix(vec3(0.05, 0.22, 0.03), vec3(0.34, 0.86, 0.12), body);
	ALPHA = amount * rim * (0.16 + body * 0.30);
}
