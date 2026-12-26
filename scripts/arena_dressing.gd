class_name ArenaDressing
extends RefCounted
## PC-only set dressing of the open playfield: flush floor lamps on the lane grid,
## low scrap and drifting dust. Decoration only, nothing here collides or blocks the view.

const LANE := Vector2(12.0, 8.0) # Must match lane_size in arena_floor.gdshader.
const LAMP_COLOR := Color("ffc58a")
const LAMP_COLOR_YARD := Color("bcd6ff")
const DEBRIS_COUNT := 46
const DEBRIS := ["old_tyre", "rusted_wheel_rim", "pipe_bent"]
const SEED := 90210


static func build(parent: Node3D) -> Node3D:
	var root := Node3D.new()
	root.name = "ArenaDressing"
	parent.add_child(root)
	_build_lamps(root)
	_build_debris(root)
	_build_dust(root)
	return root


static func lamp_positions() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for x in range(-2, 3):
		for z in range(-2, 3):
			# Every second crossing, offset per row, so the light forms islands.
			if (x + z) % 2 == 0:
				out.append(Vector3(x * LANE.x + LANE.x * 0.5, 0.0, z * LANE.y + LANE.y * 0.5))
	return out.filter(func(p: Vector3) -> bool: return absf(p.x) < 35.0 and absf(p.z) < 23.0)


static func set_arena(root: Node3D, is_yard: bool) -> void:
	if not is_instance_valid(root):
		return
	var color := LAMP_COLOR_YARD if is_yard else LAMP_COLOR
	(root.get_meta("lens") as StandardMaterial3D).albedo_color = color
	(root.get_meta("lens") as StandardMaterial3D).emission = color
	for lamp in root.get_node("Lights").get_children():
		(lamp as OmniLight3D).light_color = color
	(root.get_node("Dust") as GPUParticles3D).visible = not is_yard


static func _build_lamps(root: Node3D) -> void:
	var lens := StandardMaterial3D.new()
	lens.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lens.albedo_color = LAMP_COLOR
	lens.emission_enabled = true
	lens.emission = LAMP_COLOR
	lens.emission_energy_multiplier = 1.6
	root.set_meta("lens", lens)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("3c4046")
	steel.metallic = 0.8
	steel.roughness = 0.42
	var positions := lamp_positions()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _lamp_mesh(steel, lens)
	mm.instance_count = positions.size()
	var lights := Node3D.new()
	lights.name = "Lights"
	root.add_child(lights)
	for i in range(positions.size()):
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, positions[i]))
		var light := OmniLight3D.new()
		light.position = positions[i] + Vector3(0, 1.1, 0)
		light.light_color = LAMP_COLOR
		light.light_energy = 2.6
		light.omni_range = 6.5
		light.omni_attenuation = 1.4
		light.light_specular = 0.7
		light.shadow_enabled = false
		light.distance_fade_enabled = true
		light.distance_fade_begin = 32.0
		light.distance_fade_length = 6.0
		lights.add_child(light)
	var node := MultiMeshInstance3D.new()
	node.name = "Lamps"
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)


# Bevelled octagonal bezel (surface 0) around a recessed lens slot pair (surface 1).
static func _lamp_mesh(steel: Material, lens: Material) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [[0.62, 0.0], [0.54, 0.055], [0.40, 0.055], [0.36, 0.02], [0.0, 0.02]]
	for k in range(rings.size() - 1):
		for i in range(8):
			var a := TAU * (float(i) + 0.5) / 8.0
			var b := TAU * (float(i) + 1.5) / 8.0
			var p := func(ang: float, ring: Array) -> Vector3: return Vector3(cos(ang) * ring[0], ring[1], sin(ang) * ring[0])
			var q := [p.call(a, rings[k]), p.call(b, rings[k]), p.call(b, rings[k + 1]), p.call(a, rings[k + 1])]
			for v: Vector3 in [q[0], q[2], q[1], q[0], q[3], q[2]]:
				st.add_vertex(v)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, steel)
	var ls := SurfaceTool.new()
	ls.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x: float in [-0.17, 0.0, 0.17]:
		var q := [Vector3(x - 0.05, 0.03, -0.2), Vector3(x + 0.05, 0.03, -0.2), Vector3(x + 0.05, 0.03, 0.2), Vector3(x - 0.05, 0.03, 0.2)]
		for v: Vector3 in [q[0], q[1], q[2], q[0], q[2], q[3]]:
			ls.set_normal(Vector3.UP)
			ls.add_vertex(v)
	ls.commit(mesh)
	mesh.surface_set_material(1, lens)
	return mesh


static func _build_debris(root: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	var buckets := {}
	for id in DEBRIS:
		var list: Array[Transform3D] = []
		buckets[id] = list
	# Scrap collects in small heaps, not evenly.
	var heap := Vector3.ZERO
	for i in range(DEBRIS_COUNT):
		if i % 4 == 0:
			heap = Vector3(rng.randf_range(-32, 32), 0, rng.randf_range(-20, 20))
			if heap.length() < 5.0:
				heap = heap.normalized() * 6.0 if heap.length() > 0.1 else Vector3(6, 0, 3)
		var id: String = DEBRIS[rng.randi() % DEBRIS.size()]
		var s := rng.randf_range(0.45, 0.75)
		var basis := Basis.from_euler(Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(0, TAU), rng.randf_range(-0.12, 0.12))).scaled(Vector3.ONE * s)
		buckets[id].append(Transform3D(basis, heap + Vector3(rng.randf_range(-1.6, 1.6), 0.0, rng.randf_range(-1.4, 1.4))))
	for id in DEBRIS:
		ArenaProps.create_multimesh(root, "Debris_" + id, ArenaProps.scene(id), buckets[id])


static func _build_dust(root: Node3D) -> void:
	var dust := GPUParticles3D.new()
	dust.name = "Dust"
	dust.amount = 70
	dust.lifetime = 7.0
	dust.preprocess = 7.0
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(15, 2.0, 11)
	process.direction = Vector3(1, 0.3, 0.2)
	process.spread = 40.0
	process.initial_velocity_min = 0.1
	process.initial_velocity_max = 0.45
	process.gravity = Vector3(0, 0.02, 0)
	process.scale_min = 0.03
	process.scale_max = 0.075
	process.color_ramp = CombatEffects3D.fade_ramp(Color(1.0, 0.8, 0.6, 0.0), Color(1.0, 0.8, 0.6, 0.4))
	dust.process_material = process
	var quad := QuadMesh.new()
	quad.material = CombatEffects3D.soft_material(true)
	dust.draw_pass_1 = quad
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(dust)
