// Skin of the sculpted swarm. The textures come from tools/blender/sculpt/build_swarm.py.
uniform sampler2D colour : source_color, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, filter_linear_mipmap;
// Red: openness, green: gloss, blue: light of its own.
uniform sampler2D mask : filter_linear_mipmap;
// Red: takes the paint, green: takes the second paint.
uniform sampler2D zones : filter_linear_mipmap;
uniform vec4 paint : source_color = vec4(0.30, 0.29, 0.27, 1.0);
uniform vec4 accent : source_color = vec4(0.200, 0.060, 0.032, 1.0);
uniform bool mixed_paint = false;

// The grey the paint was baked in.
const float BAKED = 0.342;

// Paint that stood in the sun for years: greyer and darker than it left the factory.
vec3 weathered(vec3 c) {
	return mix(c, vec3(dot(c, vec3(0.30, 0.55, 0.15))), 0.28) * 0.64;
}

// `rank`: 0 for the crowd, 2 for elites, 4 for leaders, as it comes in with the colour seed.
vec3 swarm_coat(vec2 uv, float seed, float rank) {
	bool elite = rank >= 2.0;
	vec3 col = texture(colour, uv).rgb;
	vec2 zone = texture(zones, uv).rg;
	vec3 coat = paint.rgb;
	if (mixed_paint) {
		// A scrap army: no two pieces of steel are quite alike.
		coat = seed < 0.30 ? paint.rgb : (seed < 0.52 ? vec3(0.210, 0.052, 0.030) : (seed < 0.68 ? vec3(0.050, 0.100, 0.150) : (seed < 0.84 ? vec3(0.088, 0.115, 0.042) : vec3(0.230, 0.085, 0.022))));
	}
	if (elite) {
		coat = mix(coat, rank >= 4.0 ? vec3(0.185, 0.085, 0.022) : vec3(0.19, 0.06, 0.29), rank >= 4.0 ? 0.9 : 0.75);
	}
	vec3 bare = col;
	col = mix(col, bare / BAKED * (elite ? coat : weathered(coat)), zone.r);
	col = mix(col, bare / BAKED * weathered(accent.rgb), zone.g);
	// A little colder than the sand they walk on. Lamps keep their full light.
	return col * mix(vec3(0.80, 0.83, 0.88), vec3(1.0), step(0.5, texture(mask, uv).b));
}

// What bare metal mirrors: a pale sky, a dark horizon, warm ground. No reflection map needed.
vec3 swarm_sky(vec3 n, vec3 v, mat4 to_world, float gloss, vec3 col) {
	n = comic_way(n);
	vec3 r = (to_world * vec4(reflect(-v, n), 0.0)).xyz;
	float up = r.y + (r.x - r.z) * 0.18;
	vec3 sky = mix(vec3(0.050, 0.040, 0.032), vec3(0.62, 0.70, 0.80), smoothstep(0.18, 0.92, up));
	sky = mix(vec3(0.115, 0.080, 0.052), sky, smoothstep(-0.45, 0.02, up));
	float fresnel = pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 4.0);
	return sky * gloss * gloss * (0.30 * mix(vec3(0.35), col * 1.6, 0.6) + 0.28 * fresnel);
}

// Half tones for the relief, and a highlight on bare metal.
vec3 swarm_light(vec3 n, vec3 l, vec3 v, float atten, vec3 color, float gloss) {
	float d = dot(n, l);
	vec3 lit = color * min(atten, NEAREST) * 0.318;
	float h = max(dot(n, comic_way(l + v)), 0.001);
	return lit * (smoothstep(-0.05, 1.0, d) + (pow(h, 90.0) * 3.2 + pow(h, 18.0) * 0.75) * gloss * gloss * max(d, 0.0));
}
