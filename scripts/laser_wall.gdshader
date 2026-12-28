shader_type spatial;
// The cutting beam that runs through the underground factory.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add;

uniform float power = 1.0;

void fragment() {
	float up = 1.0 - UV.y;
	float bars = smoothstep(0.5, 0.0, abs(fract(up * 5.0) - 0.5)) ;
	float beam = smoothstep(0.16, 0.02, abs(fract(up * 5.0) - 0.5));
	float flick = 0.86 + 0.14 * sin(TIME * 41.0 + UV.x * 60.0);
	ALBEDO = (vec3(1.0, 0.10, 0.04) * (0.10 + bars * 0.22) + vec3(1.6, 0.75, 0.50) * beam) * power * flick;
}
