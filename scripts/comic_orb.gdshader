shader_type spatial;
// Ball lightning: a cracked ball of light with jagged arcs that jump twelve times a second.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;
uniform vec4 core : source_color = vec4(0.75, 0.95, 1.0, 1.0);
uniform vec4 body : source_color = vec4(0.16, 0.50, 1.0, 1.0);
uniform vec4 edge : source_color = vec4(0.04, 0.16, 0.62, 1.0);
uniform float power = 2.0;

varying flat float seed;

void vertex() {
	seed = fract(float(INSTANCE_ID) * 0.618);
	vec3 p = MODEL_MATRIX[3].xyz + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * length(MODEL_MATRIX[0].xyz);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0);
	float r = length(p);
	float beat = floor(TIME * 12.0 + seed * 7.0);
	float turn = atan(p.y, p.x);
	float ball = 0.40;
	float cracks = abs(texture(grunge, p * 0.34 + vec2(beat * 0.137, beat * 0.311)).r - 0.5);
	vec3 col = mix(core.rgb * power, body.rgb * power * 0.8, smoothstep(0.05, 0.20, r));
	col = mix(col, edge.rgb, smoothstep(0.27, 0.31, r));
	col = mix(core.rgb * power, col, smoothstep(0.015, 0.045, cracks));
	float inside = 1.0 - smoothstep(ball - 0.02, ball, r);
	// Six arcs, each at its own angle, kinked along its length.
	float arcs = 0.0;
	for (int i = 0; i < 6; i++) {
		float at = float(i) * 1.047 + sin(beat * 2.3 + float(i) * 4.1) * 0.45;
		float kink = (texture(grunge, vec2(r * 0.32 + float(i) * 0.21, beat * 0.173 + float(i) * 0.37)).r - 0.5) * 1.1;
		float off = abs(mod(turn - at - kink + PI, TAU) - PI) * r;
		float reach = 0.72 + 0.26 * sin(beat * 1.7 + float(i) * 2.9);
		arcs = max(arcs, (1.0 - smoothstep(0.035, 0.060, off + max(r - ball, 0.0) * 0.03)) * step(r, reach));
	}
	float halo = pow(max(1.0 - r, 0.0), 2.0) * 0.45;
	ALBEDO = mix(mix(body.rgb * power, core.rgb * power * 1.2, arcs), col, inside * (1.0 - arcs * step(0.3, r)));
	ALPHA = max(max(inside, arcs), halo);
}
