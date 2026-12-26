// What battle leaves on plates and on cloth. Include after comic.gdshaderinc.

// Holes through metal: `uv` in metres, `skin` 1 where paint covers it.
void battle_holes(inout vec3 col, inout vec3 emit, inout float shine, vec2 uv, float skin, float damage) {
	float worst = smoothstep(0.55, 0.9, damage);
	// Bullet holes: black core, torn bright rim, scorched ring.
	for (int k = 0; k < 2; k++) {
		vec2 grid = uv * (k == 0 ? 6.2 : 2.3) + float(k) * 7.3;
		vec2 cell = floor(grid);
		vec3 h = fract(sin(vec3(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)), dot(cell, vec2(419.2, 371.9)))) * 43758.5453);
		// The big holes only come late.
		if (h.z > (k == 0 ? damage * 0.55 - 0.06 : worst * 0.34)) {
			continue;
		}
		vec2 d = fract(grid) - 0.32 - h.xy * 0.36;
		float w = atan(d.y, d.x);
		float jag = sin(w * 6.0 + h.x * 40.0) * 0.45 + sin(w * 11.0 + h.y * 40.0) * 0.35;
		float r = length(d) / (k == 0 ? 0.15 : 0.25) - jag * 0.22;
		col *= mix(0.30, 1.0, smoothstep(0.9, 1.9, r));
		// Only the side away from the light shows its bent edge.
		col = mix(col, vec3(0.20, 0.17, 0.14), step(r, 0.98) * step(d.x * 0.4, d.y) * mix(0.3, 0.9, skin));
		col = mix(col, vec3(0.012, 0.010, 0.010), step(r, 0.80));
		// Something burns inside the big ones.
		if (k == 1) {
			float glut = texture(grunge, uv * 2.6 + TIME * 0.03).r;
			float fire = (1.0 - smoothstep(0.25, 0.70, r)) * smoothstep(0.46, 0.66, glut);
			emit += mix(vec3(0.55, 0.045, 0.004), vec3(1.5, 0.30, 0.03), smoothstep(0.66, 0.80, glut)) * fire * worst;
		}
		if (r < 0.78) {
			shine = 0.0;
		}
	}
}

// Soot and torn paint, then the holes.
void battle_plate(inout vec3 col, inout vec3 emit, inout float shine, vec2 uv, float skin, float open, float damage) {
	col = mix(col, comic_rust(col, uv * 1.3 + 0.61, open, damage * 0.36), skin);
	col = mix(col, vec3(dot(col, vec3(0.35))) * vec3(1.0, 0.82, 0.70), damage * 0.45);
	col *= mix(1.0, 0.45, damage * smoothstep(0.42, 0.62, texture(grunge, uv * 0.23 + 0.3).r));
	battle_holes(col, emit, shine, uv, skin, damage);
}

// Lamps and the visor turn to a weak orange, go up and down and die with the machine.
void battle_lamp(inout vec3 col, inout vec3 emit, float damage) {
	float weak = smoothstep(0.55, 0.72, damage);
	emit = mix(emit, vec3(1.0, 0.36, 0.05) * dot(emit, vec3(0.5)), weak);
	emit *= mix(1.0, 0.62 + 0.38 * sin(TIME * 2.6), weak);
	emit *= 1.0 - smoothstep(0.95, 1.0, damage);
	col = mix(col, vec3(0.02), smoothstep(0.95, 1.0, damage));
}

// A torn suit: dust and soot first, then rips with a charred edge that show the skin.
void battle_cloth(inout vec3 col, vec2 uv, float hard, float damage) {
	float dirt = texture(grunge, uv * 1.7 + 0.2).r;
	col = mix(col, vec3(0.085, 0.066, 0.048), damage * 0.75 * smoothstep(0.80 - damage * 0.42, 0.95 - damage * 0.36, dirt));
	float rip = texture(grunge, uv * vec2(1.7, 1.2) + 0.47).r + (texture(grunge, uv * 11.0).r - 0.5) * 0.10;
	// Few and long: a suit with a hundred little holes looks like a pattern.
	float from = mix(0.97, 0.80, smoothstep(0.10, 0.85, damage));
	float soft = 1.0 - smoothstep(0.25, 0.45, hard);
	col = mix(col, vec3(0.020, 0.016, 0.014), smoothstep(from - 0.030, from - 0.012, rip) * mix(0.55, 1.0, soft));
	vec3 flesh = mix(vec3(0.235, 0.135, 0.090), vec3(0.150, 0.045, 0.032), smoothstep(0.58, 0.64, texture(grunge, uv * vec2(17.0, 5.0)).r));
	col = mix(col, flesh, smoothstep(from + 0.028, from + 0.040, rip) * soft * 0.8);
}

// Scratches and dirt on a face.
void battle_face(inout vec3 col, vec2 uv, float damage) {
	float dirt = texture(grunge, uv * 1.3 + 0.7).r;
	col = mix(col, col * vec3(0.36, 0.30, 0.27), damage * smoothstep(0.62 - damage * 0.12, 0.74, dirt));
	float cut = abs(texture(grunge, uv * vec2(2.2, 6.0) + 0.11).r - 0.5);
	float where = smoothstep(0.60, 0.68, texture(grunge, uv * 2.1 + 0.33).r);
	col = mix(col, vec3(0.20, 0.042, 0.030), (1.0 - smoothstep(0.008, 0.020, cut)) * where * damage);
}
