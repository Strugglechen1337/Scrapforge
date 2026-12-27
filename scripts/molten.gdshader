shader_type spatial;
// Molten metal: the puddle on the floor and the stream that feeds it.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;
uniform float heat = 1.0;
uniform float seed = 0.0;
uniform bool falling = false;

void fragment() {
	vec3 white = vec3(1.55, 0.86, 0.24);
	vec3 orange = vec3(0.92, 0.19, 0.02);
	vec3 crust = vec3(0.10, 0.028, 0.012);
	if (falling) {
		float rush = texture(grunge, vec2(UV.x * 1.5 + seed, UV.y * 1.2 - TIME * 2.2)).r;
		ALBEDO = mix(orange, white, smoothstep(0.25, 0.7, rush));
		ALPHA = smoothstep(0.0, 0.25, UV.y);
	} else {
		vec2 p = (UV - 0.5) * 2.0;
		float r = length(p);
		float shore = texture(grunge, p * 0.22 + seed).r * 0.22 + texture(grunge, p * 0.6 - seed).r * 0.10;
		float inside = 1.0 - smoothstep(0.93, 0.97, r + shore * 0.5);
		vec2 flow = p * 0.45 + seed + vec2(TIME * 0.012, sin(TIME * 0.4 + seed * 9.0) * 0.012);
		float skin = texture(grunge, flow).r * 0.7 + texture(grunge, flow * 2.3 - TIME * 0.01).r * 0.3;
		// Cools from the edge: plates of crust drift on the bright metal.
		float cold = smoothstep(0.50, 0.64, skin + 0.06 + (1.0 - heat) * 0.55 + smoothstep(0.55, 1.0, r + shore) * 0.24);
		vec3 hot = mix(orange, white, smoothstep(0.40, 0.14, skin) * heat);
		ALBEDO = mix(hot, crust, cold) + orange * 0.12 * heat;
		ALPHA = inside * smoothstep(0.0, 0.3, heat);
	}
}
