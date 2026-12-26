// Where the machine or the pilot of the player is, in metres. Fire and smoke open up in front of it,
// so nobody loses sight of themselves in their own explosions.
global uniform vec3 hero;

// 0 right in front of the player, 1 further away. `at` is a place in view space.
float hero_gap(vec3 at, mat4 view) {
	vec3 middle = (view * vec4(hero, 1.0)).xyz;
	vec2 off = at.xy / at.z * middle.z - middle.xy;
	return smoothstep(0.75, 1.85, length(off * vec2(1.0, 0.85)));
}
