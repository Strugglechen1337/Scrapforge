class_name MechLivery
extends RefCounted
## What a livery adds to the paint: cloth around the arms, rags, spikes and floodlights.

const PIECES := {
	"wraps": [
		["wrap", "upper_arm_r", Vector3(-0.012, -0.17, 0.012), Vector3(0, 40, 0), Vector3(1.22, 1.1, 1.22)],
		["wrap", "shin_r", Vector3(0, -0.16, 0.0), Vector3(0, 120, 0), Vector3(1.35, 1.2, 1.35)],
	],
	"rags": [
		["rag", "torso", Vector3(0.17, -0.02, 0.22), Vector3(4, 8, 0), Vector3(1, 1, 1)],
		["rag", "torso", Vector3(-0.19, -0.02, 0.21), Vector3(4, -10, 0), Vector3(0.9, 0.8, 1)],
		["rag", "shoulder_l", Vector3(0.16, -0.10, 0.20), Vector3(0, 16, 0), Vector3(0.9, 0.75, 1)],
	],
	"lamps": [
		["floodlight", "shoulder_l", Vector3(0.02, 0.0, 0.08), Vector3.ZERO, Vector3.ONE],
		["floodlight", "shoulder_r", Vector3(-0.02, 0.0, 0.08), Vector3.ZERO, Vector3.ONE],
	],
	"spikes": [
		["spikes", "shoulder_l", Vector3(0.10, 0.0, 0.0), Vector3(0, 0, -28), Vector3.ONE],
		["spikes", "shoulder_r", Vector3(-0.10, 0.0, 0.0), Vector3(0, 0, 28), Vector3.ONE],
	],
}
## Pieces that stand on top of the part they belong to.
const ON_TOP := ["floodlight", "spikes"]

static var _material: ShaderMaterial
static var _pieces := {}


static func _mesh(piece: String) -> Mesh:
	if _pieces.is_empty():
		var from := ComicLook.sculpt_scene("livery_gear")
		for node: MeshInstance3D in from.find_children("*", "MeshInstance3D", true, false):
			_pieces[str(node.name)] = node.mesh
		from.free()
	return _pieces[piece]


static func dress(chassis: Dictionary, _id: String, skin: Resource) -> Array[Node3D]:
	var out: Array[Node3D] = []
	if skin == null or chassis.is_empty():
		return out
	if _material == null:
		_material = ComicLook.sculpt("livery_gear")
	for extra: String in skin.extras:
		for entry: Array in PIECES.get(extra, []):
			var parent: MeshInstance3D = chassis[entry[1]]
			var node := MeshInstance3D.new()
			node.mesh = _mesh(entry[0])
			node.material_override = _material
			var at: Vector3 = entry[2]
			if entry[0] in ON_TOP:
				at.y = _top(parent.mesh, at) - 0.02
			node.transform = Transform3D(Basis.from_euler(entry[3] * PI / 180.0).scaled_local(entry[4]), at)
			parent.add_child(node)
			out.append(node)
	return out


## Height of the surface above a spot of a part.
static func _top(mesh: Mesh, at: Vector3) -> float:
	var best := -INF
	for v: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if absf(v.x - at.x) < 0.035 and absf(v.z - at.z) < 0.035:
			best = maxf(best, v.y)
	return best if best > -INF else mesh.get_aabb().end.y
