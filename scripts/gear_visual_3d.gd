extends Node3D
## Picture of what a pilot or a tank carries, for cards and the display. Shows the real models.

const TANKS := {"tank_twin": "tank_recon", "tank_howitzer": "tank_siege", "tank_plasma": "tank_hover", "coax": "tank_recon", "plating": "tank_siege"}
const MODULE := preload("res://scripts/module_visual_3d.gd")
## Parts of the pilot's clothes, by the bones that move them.
const CLOTHES := {"vest": ["chest"], "boots": ["foot_l", "foot_r"]}

var orbiters: Array[Node3D] = []
var muzzle_marker: Marker3D
var move_intensity := 0.0


func build(id: String, _level: int, materials: Dictionary) -> void:
	if CLOTHES.has(id):
		_part(_cut_out(CLOTHES[id]), ComicLook.sculpt("pilot_m_standard"))
	elif TANKS.has(id):
		var piece := "turret" if id == "coax" else "hull" if id == "plating" else "gun"
		_show(TANKS[id], piece)
		rotation.y = PI
	elif id == "engine":
		_show("tank_gear", "sprocket")
	elif id == "loader":
		var module := MODULE.new()
		add_child(module)
		module.build("cooldown", 1, materials)
	else:
		_show("gun_" + id, "")
		rotation.y = PI


func _show(model: String, piece: String) -> void:
	var from := ComicLook.sculpt_scene(model)
	for node: MeshInstance3D in from.find_children("*", "MeshInstance3D", true, false):
		if piece.is_empty() or str(node.name) == piece:
			_part(node.mesh, ComicLook.sculpt(model))
			break
	from.free()


func _part(mesh: Mesh, material: Material) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	# The picture looks at the origin.
	node.position = -mesh.get_aabb().get_center()
	add_child(node)


## The triangles of the pilot that follow certain bones.
func _cut_out(wanted: Array) -> ArrayMesh:
	var from := ComicLook.sculpt_scene("pilot_m_standard")
	var skeleton: Skeleton3D = from.find_children("*", "Skeleton3D", true, false)[0]
	var body: MeshInstance3D = from.find_child("body", true, false)
	var ids := []
	for i in body.skin.get_bind_count():
		var bone := body.skin.get_bind_bone(i)
		var title := str(body.skin.get_bind_name(i)) if bone < 0 else skeleton.get_bone_name(bone)
		if title in wanted:
			ids.append(i)
	var data := body.mesh.surface_get_arrays(0)
	var bones: PackedInt32Array = data[Mesh.ARRAY_BONES]
	var shares: PackedFloat32Array = data[Mesh.ARRAY_WEIGHTS]
	var count: int = (data[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var each := bones.size() / count
	var inside := PackedByteArray()
	inside.resize(count)
	for v in count:
		var share := 0.0
		for k in each:
			if bones[v * each + k] in ids:
				share += shares[v * each + k]
		inside[v] = 1 if share > 0.5 else 0
	var keep := PackedInt32Array()
	var index: PackedInt32Array = data[Mesh.ARRAY_INDEX]
	for t in range(0, index.size(), 3):
		if inside[index[t]] and inside[index[t + 1]] and inside[index[t + 2]]:
			keep.append_array([index[t], index[t + 1], index[t + 2]])
	data[Mesh.ARRAY_INDEX] = keep
	data[Mesh.ARRAY_BONES] = null
	data[Mesh.ARRAY_WEIGHTS] = null
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	from.free()
	return out
