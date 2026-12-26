shader_type spatial;
// Drawn smoke and dust: a wobbly blob with a lit and a shaded half that breaks up as it fades.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;
uniform float ink = 0.0;
uniform float opacity = 0.85;

varying flat float seed;

void vertex() {
	seed = fract(float(INSTANCE_ID) * 0.618);
	float size = length(MODEL_MATRIX[0].xyz);
	mat4 facing = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * facing * mat4(vec4(size, 0.0, 0.0, 0.0), vec4(0.0, size, 0.0, 0.0), vec4(0.0, 0.0, size, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float lump = texture(grunge, UV * 0.34 + vec2(seed, seed * 3.7)).r;
	float r = length(p) + (lump - 0.5) * 0.75;
	// Particle alpha drives the size of what is left, not its transparency.
	float left = mix(-0.25, 0.74, smoothstep(0.0, 0.7, COLOR.a));
	float body = 1.0 - smoothstep(left, left + 0.035, r);
	float light = smoothstep(-0.02, 0.03, dot(p, vec2(-0.55, -0.83)) + (lump - 0.5) * 0.9 + 0.12);
	vec3 tint = pow(max(COLOR.rgb, vec3(0.0)), vec3(2.2));
	vec3 col = mix(tint * vec3(0.50, 0.47, 0.50), tint, light);
	float rim = smoothstep(left - 0.10, left - 0.07, r);
	ALBEDO = mix(col, vec3(0.05, 0.04, 0.035), rim * ink);
	ALPHA = body * opacity;
}
