shader_type spatial;
// The flag on a captured building: heavy cloth in the wind with the hex nut of the forge on it.
render_mode cull_disabled, specular_disabled;

uniform vec3 field : source_color = vec3(0.05, 0.42, 0.48);
uniform vec3 sign_colour : source_color = vec3(0.90, 0.86, 0.74);
uniform sampler2D grunge : filter_linear_mipmap, repeat_enable;
varying float fold;

void vertex() {
	float free = UV.x;
	float wave = sin(free * 7.0 - TIME * 6.3) * 0.13 + sin(free * 12.0 - TIME * 9.1 + UV.y * 2.0) * 0.05;
	VERTEX.z += wave * free;
	VERTEX.y -= free * free * 0.10 + 0.02 * sin(TIME * 3.0 + free * 4.0) * free;
	fold = (cos(free * 7.0 - TIME * 6.3) * 0.9 + cos(free * 12.0 - TIME * 9.1 + UV.y * 2.0) * 0.6) * free;
	NORMAL = normalize(vec3(-fold * 0.8, 0.0, 1.0));
}

void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.5, 1.0) * 2.0;
	vec2 q = abs(p);
	float hex = max(q.x * 0.866 + q.y * 0.5, q.y);
	float nut = (1.0 - smoothstep(0.54, 0.56, hex)) * smoothstep(0.25, 0.27, length(p));
	float dirt = texture(grunge, UV * vec2(0.9, 0.6)).r;
	float weave = 0.94 + 0.06 * sin(UV.x * 420.0) * sin(UV.y * 280.0);
	// Torn where it beats in the wind.
	if (UV.x > 0.955 - 0.10 * texture(grunge, vec2(UV.y * 1.7, 0.3)).r) {
		discard;
	}
	vec3 col = mix(field, sign_colour, nut) * mix(0.62, 1.05, dirt) * weave;
	ALBEDO = col * (1.0 + 0.22 * fold);
	ROUGHNESS = 1.0;
	BACKLIGHT = col * 0.35;
}
