shader_type canvas_item;
// The map of the campaign: land with contour lines, coloured by region, sea around it, a scan line.

uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;
uniform float wide = 2.6;

float height(vec2 p) {
	float h = texture(grunge, p * 0.16 + 0.13).r * 0.62 + texture(grunge, p * 0.37 + 0.5).r * 0.28 + texture(grunge, p * 0.9).r * 0.10;
	return h;
}

void fragment() {
	vec2 uv = UV;
	vec2 p = vec2(uv.x * wide, uv.y);
	float h = height(p);
	vec2 rim = min(uv, 1.0 - uv) * vec2(wide, 1.0);
	float land = smoothstep(0.02, 0.26, min(rim.x, rim.y) + (h - 0.5) * 0.55);
	vec3 col = mix(vec3(0.130, 0.105, 0.078), vec3(0.200, 0.160, 0.115), smoothstep(0.35, 0.65, h));
	// Regions: ice in the north, green around the reactor, rust in the south, soot in the far east.
	float ice = smoothstep(0.50, 0.24, uv.y + (h - 0.5) * 0.5) * smoothstep(0.46, 0.58, uv.x) * smoothstep(0.90, 0.78, uv.x);
	col = mix(col, vec3(0.34, 0.43, 0.52) * (0.75 + h * 0.6), ice);
	float glow = smoothstep(0.24, 0.05, distance(p, vec2(0.80 * wide, 0.47)) + (h - 0.5) * 0.3);
	col = mix(col, vec3(0.085, 0.165, 0.070), glow * 0.8);
	float rust = smoothstep(0.66, 0.80, uv.y + (h - 0.5) * 0.3) * smoothstep(0.50, 0.60, uv.x) * smoothstep(0.90, 0.80, uv.x);
	col = mix(col, vec3(0.200, 0.092, 0.052), rust * 0.75);
	float soot = smoothstep(0.86, 0.94, uv.x + (h - 0.5) * 0.1) * smoothstep(0.42, 0.60, uv.y);
	col = mix(col, vec3(0.120, 0.045, 0.030), soot * 0.85);
	float line = abs(fract(h * 15.0) - 0.5);
	col *= 1.0 - 0.30 * smoothstep(0.40, 0.48, line);
	vec3 sea = vec3(0.020, 0.036, 0.055) + 0.012 * smoothstep(0.42, 0.48, abs(fract(h * 9.0 + TIME * 0.02) - 0.5));
	col = mix(sea, col, smoothstep(0.40, 0.44, land));
	col = mix(col, vec3(0.30, 0.42, 0.48), smoothstep(0.05, 0.0, abs(land - 0.42)) * 0.55);
	vec2 net = abs(fract(p * 8.0) - 0.5);
	col += vec3(0.10, 0.22, 0.26) * smoothstep(0.488, 0.497, max(net.x, net.y)) * 0.5;
	col += vec3(0.05, 0.13, 0.15) * smoothstep(0.03, 0.0, abs(fract(uv.x - TIME * 0.05) - 0.5) * 0.6);
	COLOR = vec4(pow(col, vec3(0.62)) * 0.86, 1.0);
}
