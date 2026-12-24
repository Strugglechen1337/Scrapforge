shader_type spatial;
// One billow of the mushroom cloud. COLOR: r = heat, g = 1 for fire and 0 for smoke, a = how much is left.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;

varying flat float seed;

void vertex() {
	seed = fract(float(INSTANCE_ID) * 0.618);
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}

vec3 ramp(float h) {
	vec3 c = mix(vec3(0.10, 0.012, 0.005), vec3(0.62, 0.070, 0.006), smoothstep(0.10, 0.22, h));
	c = mix(c, vec3(1.0, 0.24, 0.015), smoothstep(0.32, 0.40, h));
	c = mix(c, vec3(1.25, 0.62, 0.07), smoothstep(0.54, 0.62, h));
	return mix(c, vec3(1.5, 1.30, 0.75), smoothstep(0.76, 0.84, h));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 at = UV * 0.30 + vec2(seed, seed * 3.7);
	float lump = texture(grunge, at).r;
	float fine = texture(grunge, at * 2.1 + 0.4).r;
	float r = length(p) + (lump - 0.5) * 0.55;
	float left = mix(-0.25, 0.78, smoothstep(0.0, 0.7, COLOR.a));
	float body = 1.0 - smoothstep(left, left + 0.03, r);
	float heat = COLOR.r;
	// Smoke: three greys, burning cracks, and firelight from below.
	float light = dot(p, vec2(-0.45, -0.85)) + (lump - 0.5) * 1.1;
	vec3 smoke = mix(vec3(0.020, 0.016, 0.018), vec3(0.070, 0.056, 0.057), smoothstep(-0.12, -0.06, light));
	smoke = mix(smoke, vec3(0.150, 0.125, 0.122), smoothstep(0.34, 0.40, light));
	float crack = 1.0 - smoothstep(heat * 0.030, heat * 0.030 + 0.016, abs(fine - 0.5));
	float below = clamp(p.y * 0.55 + (fine - 0.5) * 0.9 + heat * 0.75 - 0.50, 0.0, 1.0);
	smoke = mix(smoke, ramp(0.28 + heat * 0.36), crack * smoothstep(0.08, 0.3, heat));
	smoke = mix(smoke, ramp(below * 1.1 + 0.08), smoothstep(0.10, 0.16, below));
	vec3 fire = ramp(heat * 1.05 - max(r, 0.0) * 0.55 + (fine - 0.5) * 0.75 + 0.10);
	vec3 col = mix(smoke, fire, COLOR.g);
	float rim = smoothstep(left - 0.07, left - 0.045, r);
	ALBEDO = mix(col, mix(vec3(0.008), vec3(0.16, 0.02, 0.0), COLOR.g), rim * 0.9);
	ALPHA = body;
}
