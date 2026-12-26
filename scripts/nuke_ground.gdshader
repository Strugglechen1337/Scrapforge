shader_type spatial;
// Flat drawings of the strike. 0: target cross under the falling warhead. 1: front of the blast.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;
uniform int mode = 0;
instance uniform float fade = 1.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);
	vec2 round_uv = p / max(r, 0.001);
	if (mode == 0) {
		float ring = step(abs(r - 0.90), 0.05) + step(abs(r - 0.52), 0.035) * step(0.35, fract(a * 1.9099));
		float cross = step(min(abs(p.x), abs(p.y)), 0.025) * step(0.52, r) * step(r, 0.98);
		float leaf = step(0.14, r) * step(r, 0.40) * step(0.5, fract(a * 0.4775)) + step(r, 0.08);
		ALBEDO = vec3(1.0, 0.30, 0.03);
		ALPHA = clamp(ring + cross + leaf, 0.0, 1.0) * 0.92;
	} else {
		// Dust that the pressure drives before it, glowing while it is young.
		float n = texture(grunge, round_uv * 0.21).r;
		float curl = texture(grunge, round_uv * 0.7 + r * 0.25).r;
		float edge = 0.93 - n * 0.08;
		float outside = 1.0 - smoothstep(edge - 0.02, edge + 0.045, r + (curl - 0.5) * 0.05);
		float body = smoothstep(edge - 0.30, edge, r) * outside;
		float crest = smoothstep(edge - 0.10, edge - 0.01, r) * outside;
		vec3 dust = mix(vec3(0.42, 0.33, 0.24), vec3(0.80, 0.70, 0.56), curl);
		ALBEDO = mix(dust, vec3(1.6, 0.85, 0.35), crest * fade * fade);
		ALPHA = (body * 0.35 + crest * 0.45) * fade;
	}
}
