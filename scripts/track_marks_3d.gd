class_name TrackMarks3D
extends MultiMeshInstance3D
## Prints of tank tracks in the dust: one stamp every few centimetres and side, the oldest fade first.

const CAPACITY := 640
const EVERY := 0.27
const LASTS := 26.0
const CODE := """shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
varying float age;
varying float seed;
uniform float now = 0.0;
void vertex() {
	age = (now - INSTANCE_CUSTOM.x) / 26.0;
	seed = INSTANCE_CUSTOM.y;
}
void fragment() {
	// Three cleats per stamp, pressed deeper on the outside.
	float along = fract(UV.y * 3.0);
	float side = abs(UV.x - 0.5) * 2.0;
	float cleat = smoothstep(0.10, 0.22, along) * (1.0 - smoothstep(0.55, 0.68, along));
	float gap = smoothstep(0.05, 0.12, abs(side - 0.34));
	float worn = 0.72 + 0.28 * fract(sin(dot(floor(UV * vec2(7.0, 9.0)), vec2(12.9, 78.2)) + seed) * 43758.5);
	float edge = 1.0 - smoothstep(0.86, 1.0, side);
	float a = (0.34 + 0.52 * cleat * gap) * worn * edge;
	ALBEDO = mix(vec3(0.045, 0.034, 0.026), vec3(0.115, 0.085, 0.058), 1.0 - cleat);
	ALPHA = a * (1.0 - smoothstep(0.55, 1.0, age)) * step(0.0, age);
}
"""

var slot := 0
var clock := 0.0
var shades: ShaderMaterial
var last := [0.0, 0.0]


func _ready() -> void:
	var shader := Shader.new()
	shader.code = CODE
	shades = ShaderMaterial.new()
	shades.shader = shader
	material_override = shades
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.orientation = PlaneMesh.FACE_Y
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = CAPACITY
	custom_aabb = AABB(Vector3(-60, -1, -60), Vector3(120, 2, 120))
	clear()


func clear() -> void:
	for i in CAPACITY:
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -5, 0)))
		multimesh.set_instance_custom_data(i, Color(-1000.0, 0, 0, 0))
	last = [0.0, 0.0]


## `tracks` are the metres both tracks have run so far, `half` their distance from the middle.
func roll(at: Vector3, heading: float, tracks: Vector2, half: float, width: float, stretch: float, delta: float) -> void:
	clock += delta
	shades.set_shader_parameter("now", clock)
	var basis := Basis(Vector3.UP, heading)
	for side in 2:
		if absf(tracks[side] - last[side]) < EVERY:
			continue
		last[side] = tracks[side]
		var place := at + basis * Vector3(half * (1.0 if side == 0 else -1.0), 0, -stretch)
		# Every stamp a hair higher than the one before, so that two never fight for a pixel.
		place.y = 0.022 + 0.00002 * slot
		multimesh.set_instance_transform(slot, Transform3D(basis.scaled_local(Vector3(width, 1, EVERY * 1.04)), place))
		multimesh.set_instance_custom_data(slot, Color(clock, randf() * 50.0, 0, 0))
		slot = (slot + 1) % CAPACITY


func idle(delta: float) -> void:
	clock += delta
	shades.set_shader_parameter("now", clock)


## True if a print lies near this spot, for tests.
func count() -> int:
	var out := 0
	for i in CAPACITY:
		if multimesh.get_instance_custom_data(i).r > -999.0:
			out += 1
	return out
