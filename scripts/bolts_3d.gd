class_name Bolts3D
extends Node3D
## Lightning that jumps between enemies, and the bright arc a blade leaves in the air.

const CODE := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color = vec3(0.3, 0.85, 1.0);
uniform float left = 1.0;
uniform bool blade = false;
void fragment() {
	float a;
	if (blade) {
		// UV.x runs along the sweep, UV.y from the hand to the tip.
		float front = 1.0 - smoothstep(0.0, 0.85, 1.0 - UV.x + (1.0 - left) * 0.9);
		a = front * smoothstep(0.35, 0.95, UV.y) * (1.0 - smoothstep(0.96, 1.0, UV.y)) * left;
	} else {
		float d = abs(UV.y - 0.5) * 2.0;
		a = (1.0 - smoothstep(0.0, 0.30, d)) * 1.4 + (1.0 - d) * 0.45;
		a *= left * left;
	}
	ALBEDO = mix(tint, vec3(1.0), clamp(a - 0.55, 0.0, 1.0)) * 2.2;
	ALPHA = clamp(a, 0.0, 1.0);
}
"""
const BOLT_TIME := 0.20
const SWEEP_TIME := 0.24
const MOST := 24

static var _shader: Shader
var live: Array[Dictionary] = []


func _material(tint: Color, blade: bool) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	var out := ShaderMaterial.new()
	out.shader = _shader
	out.set_shader_parameter("tint", tint)
	out.set_shader_parameter("blade", blade)
	return out


func _show(mesh: Mesh, tint: Color, blade: bool, time: float) -> MeshInstance3D:
	if live.size() >= MOST:
		(live.pop_front().node as Node).queue_free()
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _material(tint, blade)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	live.append({"node": node, "left": time, "time": time})
	return node


## A forked bolt from one point to another.
func strike(from: Vector3, to: Vector3, tint := Color(0.3, 0.85, 1.0)) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	_path(tool, from, to, 0.17, 0.24)
	for i in 2:
		var root_at := from.lerp(to, randf_range(0.25, 0.75))
		_path(tool, root_at, root_at + (to - from) * 0.28 + Vector3(randf_range(-0.7, 0.7), randf_range(-0.3, 0.5), randf_range(-0.7, 0.7)), 0.08, 0.16)
	_show(tool.commit(), tint, false, BOLT_TIME)


func _path(tool: SurfaceTool, from: Vector3, to: Vector3, width: float, wild: float) -> void:
	var way := to - from
	var steps := maxi(3, int(way.length() / 0.35))
	var side := way.cross(Vector3(0, 1, 0.35)).normalized()
	if side == Vector3.ZERO:
		side = Vector3.RIGHT
	var up := side.cross(way).normalized()
	var points: Array[Vector3] = []
	for i in steps + 1:
		var loose := wild if i > 0 and i < steps else 0.0
		points.append(from + way * i / steps + side * randf_range(-loose, loose) + up * randf_range(-loose, loose))
	for i in steps:
		var a := points[i]
		var b := points[i + 1]
		var out := (b - a).cross(Vector3(0.35, 0.8, 0.5)).normalized() * width
		var corners := [[a - out, Vector2(0, 0)], [b - out, Vector2(1, 0)], [b + out, Vector2(1, 1)], [a - out, Vector2(0, 0)], [b + out, Vector2(1, 1)], [a + out, Vector2(0, 1)]]
		for corner: Array in corners:
			tool.set_uv(corner[1])
			tool.add_vertex(corner[0])


## The arc of a blade in front of the player.
func sweep(at: Vector2, dir: Vector2, reach: float, tint := Color(1.0, 0.42, 0.10)) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var far := reach / 50.0 * 1.05
	var parts := 18
	for i in parts:
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			var t := (i + corner.x) / parts
			var turn := lerpf(-1.25, 1.25, t)
			var r := lerpf(far * 0.45, far, corner.y)
			tool.set_uv(Vector2(1.0 - t, corner.y))
			tool.add_vertex(Vector3(sin(turn) * r, 0.10 * sin(turn), cos(turn) * r))
	var node := _show(tool.commit(), tint, true, SWEEP_TIME)
	node.position = Vector3(at.x / 50.0, 0.85, at.y / 50.0)
	node.rotation.y = atan2(dir.x, dir.y)


func _process(delta: float) -> void:
	for i in range(live.size() - 1, -1, -1):
		var bolt := live[i]
		bolt.left -= delta
		if bolt.left <= 0.0:
			(bolt.node as Node).queue_free()
			live.remove_at(i)
			continue
		((bolt.node as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("left", bolt.left / bolt.time)
