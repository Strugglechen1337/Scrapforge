shader_type spatial;
// Shot of the railgun: a straight white core with lightning winding around it and rings of pressed air.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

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
	float halo = 0.0;
	for (int i = 0; i < 2; i++) {
		float f = float(i);
		float way = (texture(grunge, vec2(at.x * 0.09 + f * 0.4, beat * 0.19 + f * 0.53)).r - 0.5) * 1.7;
		way += (texture(grunge, vec2(at.x * 0.32 + f * 0.7, beat * 0.31)).r - 0.5) * 0.35;
		float d = abs(at.y - way);
		line = max(line, exp(-d * d * 900.0));
		halo += 0.0016 / (d * d + 0.006);
	}
	float beam = exp(-at.y * at.y * 260.0);
	float glow = exp(-at.y * at.y * 9.0) * 0.55;
	// Nothing may show where the strip ends.
	float edge = 1.0 - smoothstep(0.70, 1.0, abs(at.y));
	float e = length(vec2((fract(at.x / 2.4) - 0.5) * 2.4 / 0.16, at.y / 0.9));
	float rings = smoothstep(0.72, 0.8, e) * (1.0 - smoothstep(0.96, 1.04, e)) * 0.35;
	float white = max(beam, line);
	ALBEDO = (tint.rgb * (glow + halo + rings) + core.rgb * white) * power;
	ALPHA = edge;
}
