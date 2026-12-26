shader_type spatial;
// Shot of the railgun: a straight white core with lightning winding around it and rings of pressed air.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;
uniform vec4 core : source_color = vec4(0.85, 0.98, 1.0, 1.0);
uniform vec4 tint : source_color = vec4(0.05, 0.36, 1.0, 1.0);
uniform float power = 2.2;

varying vec2 at;

void vertex() {
	at = vec2(VERTEX.x * length(MODEL_MATRIX[0].xyz), VERTEX.z * 2.0);
}

void fragment() {
	float beat = floor(TIME * 24.0);
	float line = 0.0;
	for (int i = 0; i < 2; i++) {
		float f = float(i);
		float way = (texture(grunge, vec2(at.x * 0.09 + f * 0.4, beat * 0.19 + f * 0.53)).r - 0.5) * 1.7;
		way += (texture(grunge, vec2(at.x * 0.32 + f * 0.7, beat * 0.31)).r - 0.5) * 0.35;
		line = max(line, 1.0 - smoothstep(0.045, 0.075, abs(at.y - way)));
	}
	float beam = 1.0 - smoothstep(0.07, 0.11, abs(at.y));
	float glow = pow(max(1.0 - abs(at.y), 0.0), 2.0) * 0.6;
	float e = length(vec2((fract(at.x / 2.4) - 0.5) * 2.4 / 0.16, at.y / 0.9));
	float rings = smoothstep(0.72, 0.8, e) * (1.0 - smoothstep(0.96, 1.04, e)) * 0.7;
	float white = max(beam, line);
	ALBEDO = mix(tint.rgb, core.rgb, max(white, rings)) * power;
	ALPHA = max(max(white, glow), rings);
}
