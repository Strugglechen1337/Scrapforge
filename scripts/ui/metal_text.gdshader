shader_type canvas_item;
// Face of the cast lettering: gradient, a hard light edge, scratches and pits.

uniform vec4 top : source_color;
uniform vec4 low : source_color;
uniform float from = 0.0;
uniform float to = 60.0;
uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	float k = clamp((at.y - from) / (to - from), 0.0, 1.0);
	vec3 col = mix(top.rgb, low.rgb, smoothstep(0.15, 1.0, k));
	col = mix(col, top.rgb, step(abs(k - 0.46), 0.012) * 0.5);
	vec4 g = texture(grunge, at / 420.0);
	col *= 0.90 + 0.12 * smoothstep(0.30, 0.36, g.g) + 0.08 * smoothstep(0.64, 0.70, g.g);
	float crack = 1.0 - smoothstep(0.004, 0.012, abs(texture(grunge, at / 260.0 + 0.3).r - 0.52));
	col *= 1.0 - crack * 0.45 * step(0.55, g.b);
	COLOR = vec4(col, texture(TEXTURE, UV).a);
}
