// Skin of the sculpted swarm. The textures come from tools/blender/sculpt/build_swarm.py.
uniform sampler2D colour : source_color, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, filter_linear_mipmap;
// Red: openness, green: gloss, blue: light of its own.
uniform sampler2D mask : filter_linear_mipmap;
// Red: takes the paint, green: takes the second paint.
uniform sampler2D zones : filter_linear_mipmap;
uniform vec4 paint : source_color = vec4(0.30, 0.29, 0.27, 1.0);
uniform vec4 accent : source_color = vec4(0.50, 0.16, 0.09, 1.0);
uniform bool mixed_paint = false;

// The grey the paint was baked in.
const float BAKED = 0.342;

vec3 swarm_coat(vec2 uv, float seed, bool elite) {
	vec3 col = texture(colour, uv).rgb;
	vec2 zone = texture(zones, uv).rg;
	vec3 coat = paint.rgb;
	if (mixed_paint) {
		// A scrap army: every machine wears the paint of its former owner.
		coat = seed < 0.30 ? paint.rgb : (seed < 0.52 ? vec3(0.20, 0.12, 0.07) : (seed < 0.68 ? vec3(0.070, 0.130, 0.165) : (seed < 0.84 ? vec3(0.105, 0.140, 0.060) : vec3(0.225, 0.070, 0.045))));
	}
	if (elite) {
		coat = mix(coat, vec3(0.19, 0.06, 0.29), 0.75);
	}
	vec3 bare = col;
	col = mix(col, bare / BAKED * coat, zone.r);
	return mix(col, bare / BAKED * accent.rgb, zone.g);
}

// Half tones for the relief, and a highlight on bare metal.
vec3 swarm_light(vec3 n, vec3 l, vec3 v, float atten, vec3 color, float gloss) {
	float d = dot(n, l);
	vec3 lit = color * min(atten, NEAREST) * 0.318;
	float h = max(dot(n, comic_way(l + v)), 0.001);
	return lit * (mix(smoothstep(-0.10, 0.95, d), smoothstep(0.02, 0.22, d), 0.25) + (pow(h, 40.0) * 1.2 + pow(h, 10.0) * 0.30) * gloss * max(d, 0.0));
}
