// How the parts of a swarm machine move, see enemy_swarm_3d.gd.
// 0 legs swing sideways (2, 4 or 6 of them), 1 biped, 2 wings, 4 four jointed legs, 5 rotors
uniform int gait_mode = 0;
uniform vec3 pivots[10];

mat3 rot_x(float a) { float s = sin(a), c = cos(a); return mat3(vec3(1.0, 0.0, 0.0), vec3(0.0, c, s), vec3(0.0, -s, c)); }
mat3 rot_y(float a) { float s = sin(a), c = cos(a); return mat3(vec3(c, 0.0, -s), vec3(0.0, 1.0, 0.0), vec3(s, 0.0, c)); }
mat3 rot_z(float a) { float s = sin(a), c = cos(a); return mat3(vec3(c, s, 0.0), vec3(-s, c, 0.0), vec3(0.0, 0.0, 1.0)); }

// Moves the point and returns the turn of the part. `walk` is the place in the stride, `charge` lifts the arms.
mat3 swarm_walk(int part, float walk, float charge, float now, inout vec3 v) {
	float t = walk * TAU;
	mat3 r = mat3(1.0);
	mat3 bend = mat3(1.0);
	vec3 pivot = vec3(0.0);
	vec3 lift = vec3(0.0);
	if (part > 0) {
		pivot = pivots[part];
		float side = sign(pivot.x);
		if (gait_mode == 0) {
			// Neighbouring legs alternate, so three (or two) always stand.
			int pair = (part - 1) / 2;
			float ph = t + (((pair + (side > 0.0 ? 0 : 1)) % 2 == 0) ? 0.0 : PI);
			r = rot_y(sin(ph) * 0.30 * side) * rot_z(max(cos(ph), 0.0) * 0.26 * side);
		} else if (gait_mode == 1) {
			float ph = t + (side > 0.0 ? 0.0 : PI);
			float swing = sin(ph);
			if (part >= 5) {
				r = rot_x(swing * 0.30 - charge * 0.5);
			} else {
				if (part >= 3) {
					// The shin bends in the knee first, then follows the thigh.
					bend = rot_x(max(cos(ph), 0.0) * 0.55);
					v = pivot + bend * (v - pivot);
					pivot = pivots[part - 2];
				}
				r = rot_x(-swing * 0.46);
			}
		} else if (gait_mode == 4) {
			// Four jointed legs, always two diagonal ones on the ground.
			int leg = (part - 1) % 4;
			float ph = t + ((leg == 0 || leg == 3) ? 0.0 : PI);
			if (part > 4) {
				bend = rot_x(max(cos(ph), 0.0) * 0.55 * (leg < 2 ? 1.0 : -1.0));
				v = pivot + bend * (v - pivot);
				pivot = pivots[part - 4];
			}
			r = rot_x(-sin(ph) * 0.42);
		} else if (gait_mode == 5) {
			r = rot_y(now * 31.0 * side + float(part));
		} else {
			r = rot_z(sin(now * 62.0 + float(part)) * 0.55 * side);
		}
	} else if (gait_mode == 1 || gait_mode == 4) {
		lift.y = abs(sin(t)) * 0.035;
	} else if (gait_mode == 0) {
		lift.y = sin(t * 2.0) * 0.012;
	}
	v = pivot + r * (v - pivot) + lift;
	return r * bend;
}
