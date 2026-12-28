shader_type spatial;
// Grounds of the later arenas, see SiteLayouts.SITES: 0 power plant, 1 ice waste, 2 army base, 3 underground factory, 4 mech graveyard.
render_mode specular_disabled;
#include "res://scripts/ground.gdshaderinc"

uniform int style = 0;
uniform vec2 grid = vec2(22.0, 23.0); // Distance of the roads, SITES.step.
uniform float road = 2.1;             // Half road width.

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Warning sign of the power plant: three blades and a dot.
float trefoil(vec2 d) {
	float r = length(d);
	float a = fract(atan(d.x, d.y) / 6.28318 * 3.0 + 0.5) - 0.5;
	return max(step(r, 0.30), step(0.46, r) * step(r, 1.45) * step(abs(a), 0.25));
}

void fragment() {
	vec2 p = world.xz;
	vec4 big = texture(grunge, p * 0.021);
	vec4 mid = texture(grunge, p * 0.083 + 0.31);
	vec4 fine = texture(grunge, p * 0.37);
	vec2 local = (fract(p / grid + 0.5) - 0.5) * grid;
	vec2 cell = abs(local);
	vec2 plot = (fract(p / grid) - 0.5) * grid; // from the middle of a lot
	vec2 lot = floor(p / grid);
	float axis = min(cell.x, cell.y);
	float far = max(cell.x, cell.y);
	float side = cell.x < cell.y ? local.x : local.y;
	float run = cell.x < cell.y ? p.y : p.x;
	float on_road = 1.0 - smoothstep(road - 0.03, road + 0.03, axis + (style == 1 || style == 4 ? (mid.r - 0.5) * 1.1 : 0.0));
	float worn = smoothstep(0.32, 0.50, fine.r);
	vec3 col;
	vec3 glow = vec3(0.0);
	vec3 dirt = vec3(0.115, 0.104, 0.090);
	if (style == 0) {
		vec2 slab = floor(p / 2.2);
		col = mix(vec3(0.118, 0.124, 0.118), vec3(0.158, 0.162, 0.150), smoothstep(0.38, 0.62, mid.r)) * (0.88 + 0.20 * hash22(slab).x);
		vec2 s = abs(fract(p / 2.2) - 0.5);
		col *= 1.0 - 0.6 * smoothstep(0.480, 0.490, max(s.x, s.y));
		col = mix(col, vec3(0.46, 0.33, 0.04), trefoil(plot) * worn * 0.85 * step(0.4, hash22(lot + 2.0).x));
		vec3 street = mix(vec3(0.056, 0.060, 0.060), vec3(0.078, 0.080, 0.078), smoothstep(0.44, 0.54, mid.r));
		float line = step(abs(abs(side) - road + 0.24), 0.05) * step(road + 0.6, far);
		street = mix(street, vec3(0.42, 0.30, 0.04), line * worn * 0.8);
		col = mix(col, street, on_road);
		// Cooling channels with a leak in them, one on each side of the long roads.
		float c = abs(cell.x - road - 1.05);
		if (c < 0.46 && cell.y > road) {
			float flow = texture(grunge, vec2(p.x * 0.4, p.y * 0.16 - TIME * 0.07)).r;
			col = vec3(0.09, 0.10, 0.095);
			if (c < 0.36) {
				col = vec3(0.012, 0.030, 0.014);
				glow = mix(vec3(0.02, 0.16, 0.03), vec3(0.22, 0.85, 0.12), smoothstep(0.38, 0.72, flow));
				float bar = step(0.40, fract(p.y * 1.7));
				glow *= bar;
				col = mix(vec3(0.10, 0.105, 0.10), col, bar);
			}
		}
		dirt = vec3(0.13, 0.135, 0.12);
	} else if (style == 1) {
		col = mix(vec3(0.44, 0.51, 0.60), vec3(0.62, 0.68, 0.75), smoothstep(0.34, 0.60, mid.r));
		float drift = texture(grunge, vec2(p.x * 0.05 + p.y * 0.02, p.y * 0.22)).r;
		col = mix(col, vec3(0.36, 0.44, 0.55), smoothstep(0.56, 0.60, drift) * 0.55);
		col = mix(col, vec3(0.70, 0.75, 0.80), smoothstep(0.70, 0.73, drift));
		// Bare ice.
		float lake = big.r * 0.7 + mid.g * 0.3;
		float bare = smoothstep(0.545, 0.555, lake);
		float k = cracks(p * 0.34 + (mid.rg - 0.5) * 0.6);
		vec3 ice = mix(vec3(0.10, 0.22, 0.32), vec3(0.20, 0.37, 0.48), smoothstep(0.35, 0.65, fine.g * 0.5 + mid.b * 0.5));
		ice = mix(ice, vec3(0.52, 0.66, 0.74), (1.0 - smoothstep(0.010, 0.030, k)) * 0.85);
		ice = mix(ice, vec3(0.42, 0.57, 0.67), smoothstep(0.74, 0.78, texture(grunge, p * vec2(0.09, 0.32)).g) * 0.6);
		col = mix(col, ice, bare);
		col = mix(col, vec3(0.74, 0.79, 0.84), smoothstep(0.525, 0.54, lake) * (1.0 - bare));
		// Packed tracks on the roads.
		float rut = min(abs(abs(side) - 0.75), abs(abs(side) - 1.25));
		float tread = step(0.35, fract(run * 2.6 + abs(side)));
		col *= 1.0 - on_road * (0.10 + smoothstep(0.20, 0.14, rut) * (0.18 + 0.16 * tread)) * (1.0 - bare * 0.8);
		col *= vec3(0.60, 0.62, 0.66);
		dirt = vec3(0.30, 0.35, 0.42);
	} else if (style == 2) {
		vec3 grass = mix(vec3(0.088, 0.098, 0.050), vec3(0.135, 0.135, 0.070), smoothstep(0.38, 0.52, mid.r));
		grass = mix(grass, vec3(0.200, 0.165, 0.110), smoothstep(0.52, 0.58, big.r * 0.5 + mid.g * 0.5));
		vec3 tar = mix(vec3(0.072, 0.074, 0.076), vec3(0.100, 0.100, 0.098), smoothstep(0.42, 0.56, mid.r));
		vec2 plate = abs(fract(p / 3.0) - 0.5);
		tar *= 1.0 - 0.45 * smoothstep(0.486, 0.492, max(plate.x, plate.y));
		float field = step(box_edge(plot, grid * 0.5 - road - 2.0), 0.0) * step(0.35, hash22(lot + 5.0).x);
		col = mix(grass, tar, field * smoothstep(0.27, 0.34, fine.r * 0.5 + mid.r * 0.5));
		// Landing pad in the middle of some lots.
		float r = length(plot);
		float pad = step(0.55, hash22(lot + 9.0).y) * field;
		float h = step(abs(abs(plot.x) - 0.95), 0.22) * step(abs(plot.y), 1.5) + step(abs(plot.y), 0.22) * step(abs(plot.x), 0.95);
		col = mix(col, vec3(0.40, 0.39, 0.35), pad * worn * 0.85 * min(step(abs(r - 3.0), 0.14) + h, 1.0));
		float zone = field * (1.0 - pad) * step(abs(box_edge(plot, vec2(4.0, 3.0))), 0.09);
		col = mix(col, vec3(0.42, 0.29, 0.04), zone * worn * 0.8);
		// Runway: broad stripes in front of every crossing, a broken centre line, lamps along the edge.
		vec3 way = tar * 0.86;
		way = mix(way, vec3(0.40, 0.39, 0.36), worn * 0.8 * max(step(abs(side), 0.09) * step(0.5, fract(run * 0.22)) * step(road + 3.0, far), step(road + 0.7, far) * step(far, road + 2.6) * step(0.45, fract(abs(side) * 1.45)) * step(abs(side), road - 0.2)));
		col = mix(col, way, on_road);
		vec2 lamp = vec2(abs(side) - road + 0.2, (fract(run / 3.0) - 0.5) * 3.0);
		if (far > road + 0.5) glow = vec3(0.9, 0.62, 0.22) * smoothstep(0.10, 0.05, length(lamp)) + vec3(0.05, 0.034, 0.012) * smoothstep(0.7, 0.0, length(lamp));
		dirt = vec3(0.150, 0.128, 0.090);
	} else if (style == 3) {
		vec2 plate = floor(p / 1.6);
		col = mix(vec3(0.066, 0.066, 0.070), vec3(0.092, 0.090, 0.090), smoothstep(0.36, 0.62, mid.r)) * (0.82 + 0.30 * hash22(plate).x);
		vec2 s = abs(fract(p / 1.6) - 0.5);
		col *= 1.0 - 0.65 * smoothstep(0.478, 0.488, max(s.x, s.y));
		col = mix(col, vec3(0.13), smoothstep(0.024, 0.016, length(s - 0.43)));
		// Some plates are gratings, with the furnaces below them.
		if (hash22(plate + 31.0).y > 0.90 && max(s.x, s.y) < 0.44) {
			float bar = step(0.40, fract(p.x * 5.0)) * step(0.16, fract(p.y * 1.9));
			col = mix(vec3(0.10, 0.095, 0.09), vec3(0.01), bar);
			glow = vec3(1.15, 0.36, 0.05) * bar * (0.35 + 0.65 * smoothstep(0.35, 0.65, texture(grunge, p * 0.2 + TIME * 0.02).r));
		}
		// Conveyor lanes: the belt runs, chevrons show where to.
		if (on_road > 0.5) {
			float way = cell.x < cell.y ? 1.0 : -1.0;
			float roll = run + TIME * 1.1 * way;
			col = vec3(0.034, 0.034, 0.036) * (0.8 + 0.5 * step(0.12, fract(roll * 1.4)));
			float arrow = fract((roll + abs(side) * way) * 0.28);
			col = mix(col, vec3(0.36, 0.22, 0.03), step(arrow, 0.13) * step(abs(side), 1.0) * worn * 0.8);
			if (far < road) col = vec3(0.075, 0.074, 0.078) * (0.8 + 0.4 * mid.r);
		}
		float edge = abs(axis - road);
		if (far > road) col = mix(col, mix(vec3(0.02), vec3(0.44, 0.28, 0.035), hatch(p, 1.4)), step(edge, 0.16) * worn * 0.9);
		col = mix(col, vec3(0.075, 0.045, 0.030), smoothstep(0.66, 0.74, big.r * 0.5 + mid.r * 0.5) * 0.45);
	} else {
		col = mix(vec3(0.092, 0.078, 0.062), vec3(0.138, 0.114, 0.088), smoothstep(0.38, 0.48, mid.r));
		col = mix(col, vec3(0.150, 0.084, 0.050), smoothstep(0.56, 0.62, big.g * 0.5 + mid.g * 0.5) * 0.7);
		// Oil that never dries.
		float oil = big.r * 0.62 + mid.b * 0.38;
		vec3 slick = mix(vec3(0.022, 0.020, 0.024), vec3(0.085, 0.075, 0.105), smoothstep(0.58, 0.66, texture(grunge, p * vec2(0.06, 0.3)).g) * 0.7);
		// Scrap trodden into the mud.
		vec2 q = p * 1.35;
		vec2 id = floor(q);
		vec2 h = hash22(id);
		float turn = h.x * 6.28;
		vec2 d = fract(q) - 0.5 - (h - 0.5) * 0.4;
		d = vec2(d.x * cos(turn) - d.y * sin(turn), d.x * sin(turn) + d.y * cos(turn));
		vec2 size = vec2(0.10 + 0.22 * h.y, 0.05 + 0.08 * h.x);
		float bit = step(0.55, hash22(id + 7.0).x) * step(box_edge(d, size), 0.0);
		float under = step(0.55, hash22(id + 7.0).x) * step(box_edge(d + vec2(0.02, -0.03), size + 0.02), 0.0);
		col *= 1.0 - under * 0.6;
		col = mix(col, mix(vec3(0.20, 0.098, 0.050), vec3(0.24, 0.235, 0.22), step(0.6, h.y)) * (0.7 + 0.5 * fine.r), bit);
		// Broad footprints and tracks of those who came here to die.
		float rut = abs(abs(side) - 1.05);
		float tread = step(0.42, fract(run * 1.5));
		col *= 1.0 - on_road * smoothstep(0.42, 0.34, rut) * (0.28 + 0.26 * tread);
		col = mix(col, slick, smoothstep(0.600, 0.612, oil));
		dirt = vec3(0.150, 0.105, 0.070);
	}
	float c2 = cracks(p * 0.42 + (mid.rg - 0.5) * 0.7);
	float where = smoothstep(0.52, 0.60, texture(grunge, p * 0.033 + 0.7).r) * (style == 1 ? 0.0 : 1.0);
	col *= 1.0 - (1.0 - smoothstep(0.009, 0.022, c2)) * where * 0.65;
	col *= 1.0 - (style == 1 ? 0.14 : 0.36) * smoothstep(0.55, 0.8, fine.b);
	col = blast(col, p, dirt, mid.r, fine.r);
	ALBEDO = col;
	EMISSION = glow;
	ROUGHNESS = 1.0;
}

void light() {
	DIFFUSE_LIGHT += comic_diffuse(NORMAL, LIGHT, ATTENUATION, LIGHT_COLOR);
}
