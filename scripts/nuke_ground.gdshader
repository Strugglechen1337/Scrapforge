shader_type spatial;
// Flat drawings of the strike. 0: target cross under the falling warhead. 1: front of the blast.
// 2 and 3: far and near half of a bright hoop round the cloud. 4: wreath of flames on the floor.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;
uniform int mode = 0;
instance uniform float fade = 1.0;

varying float nearer;

void vertex() {
	nearer = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).z - (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).z;
}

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
	} else if (mode == 1) {
		float edge = 0.95 - texture(grunge, round_uv * 0.21).r * 0.10;
		float outside = 1.0 - smoothstep(edge, edge + 0.012, r);
		float body = smoothstep(edge - 0.30, edge, r) * outside;
		float hot = smoothstep(edge - 0.07, edge - 0.05, r) * outside;
		ALBEDO = mix(vec3(1.0, 0.45, 0.10), vec3(1.0, 0.95, 0.75), hot);
		ALPHA = max(body * 0.45, hot * 0.95) * fade;
	} else if (mode < 4) {
		if ((mode == 2) == (nearer > 0.0)) {
			discard;
		}
		float n = texture(grunge, round_uv * 0.18 + 0.3).r;
		float wide = (0.035 + 0.075 * n) * fade;
		float d = abs(r - 0.84 + (n - 0.5) * 0.06);
		float hot = 1.0 - smoothstep(wide * 0.62, wide * 0.72, d);
		float body = 1.0 - smoothstep(wide, wide + 0.012, d);
		ALBEDO = mix(vec3(1.1, 0.30, 0.04), vec3(1.5, 1.15, 0.62), hot);
		ALPHA = max(body, (1.0 - smoothstep(wide, wide + 0.14, d)) * 0.28) * smoothstep(0.0, 0.25, fade);
	} else {
		// Long tongues outwards, short ones inwards, burnt floor between them.
		float n = texture(grunge, round_uv * 0.62).r;
		float tongue = pow(abs(sin(a * 9.0 + sin(a * 4.0) * 1.7)), 5.0);
		float outer = 0.60 + 0.16 * n + 0.22 * tongue;
		float inner = 0.56 - 0.12 * n;
		float flame = smoothstep(inner, inner + 0.02, r) * (1.0 - smoothstep(outer, outer + 0.015, r));
		float k = clamp((r - inner) / max(outer - inner, 0.01), 0.0, 1.0);
		float heat = sin(k * PI) * 0.9 + (texture(grunge, p * 1.3).r - 0.5) * 0.9;
		vec3 col = mix(vec3(0.75, 0.09, 0.01), vec3(1.1, 0.36, 0.03), smoothstep(0.30, 0.36, heat));
		col = mix(col, vec3(1.4, 1.0, 0.35), smoothstep(0.72, 0.78, heat));
		float burnt = (1.0 - smoothstep(0.50, 0.92, r + (n - 0.5) * 0.25)) * 0.72;
		float glow = pow(max(1.0 - r, 0.0), 1.2) * 0.5;
		ALBEDO = mix(mix(vec3(0.030, 0.016, 0.010), vec3(1.0, 0.28, 0.03), glow * fade), col, flame * step(0.02, fade));
		ALPHA = max(flame * smoothstep(0.0, 0.3, fade - (1.0 - n) * 0.35), burnt * smoothstep(0.0, 0.3, fade));
	}
}
