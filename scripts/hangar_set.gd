class_name HangarSet
extends RefCounted
## PC hangar: a workshop bay built from the arena's own wall modules and props,
## lit like a stage. Mobile keeps its simpler set in world_3d.gd.

const DEPTH := -5.4


static func build(stage: Node3D) -> void:
	_floor(stage)
	_walls(stage)
	_props(stage)
	_turntable(stage)
	_lights(stage)


static func _floor(stage: Node3D) -> void:
	var node := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(44, 30)
	node.mesh = mesh
	node.position = Vector3(0, -0.14, 0)
	var mat := ArenaFloor.pc_material()
	mat.set_shader_parameter("lane_size", Vector2(400, 400))
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(node)


static func _walls(stage: Node3D) -> void:
	var panels: Array[Transform3D] = []
	var bays: Array[Transform3D] = []
	var piers: Array[Transform3D] = []
	var pipes: Array[Transform3D] = []
	var tall := Basis.from_scale(Vector3(1, 1.75, 1))
	for i in range(-5, 6):
		var x := i * 3.0
		piers.append(Transform3D(tall, Vector3(x - 1.5, -0.14, DEPTH)))
		panels.append(Transform3D(tall, Vector3(x, -0.14, DEPTH)))
	for side: float in [-1.0, 1.0]:
		var turn := Basis(Vector3.UP, -side * PI * 0.5) * tall
		for k in range(4):
			panels.append(Transform3D(turn, Vector3(side * 9.0, -0.14, DEPTH + 1.5 + k * 3.0)))
			piers.append(Transform3D(turn, Vector3(side * 9.0, -0.14, DEPTH + k * 3.0)))
	for i in range(-3, 4):
		for y: float in [3.15, 3.5]:
			pipes.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(i * 3.4, y, DEPTH + 0.35)))
	ArenaProps.create_multimesh(stage, "HangarPanels", ArenaBoundary.scene("wall_panel"), panels)
	ArenaProps.create_multimesh(stage, "HangarPiers", ArenaBoundary.scene("wall_pier"), piers)
	ArenaProps.create_multimesh(stage, "HangarPipes", ArenaBoundary.scene("wall_pipe"), pipes)


static func _props(stage: Node3D) -> void:
	for entry in [
		["crate_cargo", Vector3(-4.3, -0.14, -3.6), 0.25, 0.8], ["crate_v2", Vector3(-4.2, 1.40, -3.6), -0.2, 0.7],
		["barrel", Vector3(-2.7, -0.14, -4.0), 0.4, 0.8], ["barrel", Vector3(-3.0, -0.14, -3.1), 1.9, 0.8],
		["old_compressor", Vector3(3.3, -0.14, -3.7), -0.5, 0.8], ["crate_scifi", Vector3(5.3, -0.14, -3.5), 0.3, 0.8],
		["crate_basic", Vector3(-6.2, -0.14, -2.3), 0.7, 0.9], ["old_tyre", Vector3(2.2, -0.14, -4.2), 0.3, 0.9],
		["old_tyre", Vector3(2.25, 0.08, -4.15), 1.1, 0.9], ["container", Vector3(-7.6, -0.14, -3.7), 0.1, 0.8]]:
		var prop := ArenaProps.scene(entry[0]).instantiate() as Node3D
		prop.position = entry[1]
		prop.rotation.y = entry[2]
		prop.scale = Vector3.ONE * entry[3]
		stage.add_child(prop)


static func _turntable(stage: Node3D) -> void:
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("a3a9b0")
	steel.metallic = 0.5
	steel.roughness = 0.5
	steel.albedo_texture = load("res://assets/third_party/ambientcg/MetalPlates001/MetalPlates001_1K-JPG_Color.jpg")
	steel.normal_enabled = true
	steel.normal_scale = 0.6
	steel.normal_texture = load("res://assets/third_party/ambientcg/MetalPlates001/MetalPlates001_1K-JPG_NormalGL.jpg")
	steel.roughness_texture = load("res://assets/third_party/ambientcg/MetalPlates001/MetalPlates001_1K-JPG_Roughness.jpg")
	steel.uv1_triplanar = true
	steel.uv1_scale = Vector3.ONE * 0.3
	var strip := StandardMaterial3D.new()
	strip.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	strip.albedo_color = Color("ff7a1a")
	strip.emission_enabled = true
	strip.emission = Color("ff5a0a")
	strip.emission_energy_multiplier = 0.55
	# Turned profile: skirt, bevel, groove with the light strip, inner deck.
	var profile := [[1.42, -0.14], [1.38, -0.05], [1.30, -0.015], [1.21, -0.015], [1.205, -0.008], [1.165, -0.008], [1.145, 0.0], [0.0, 0.0]]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ls := SurfaceTool.new()
	ls.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(96):
		var a := TAU * i / 96.0
		var b := TAU * (i + 1) / 96.0
		for k in range(profile.size() - 1):
			var target := st
			if k == 4 and i % 12 < 11:
				target = ls
			var p: Array = profile[k]
			var q: Array = profile[k + 1]
			var v0 := Vector3(cos(a) * p[0], p[1], sin(a) * p[0])
			var v1 := Vector3(cos(b) * p[0], p[1], sin(b) * p[0])
			var v2 := Vector3(cos(b) * q[0], q[1], sin(b) * q[0])
			var v3 := Vector3(cos(a) * q[0], q[1], sin(a) * q[0])
			for v: Vector3 in [v0, v1, v2, v0, v2, v3]:
				target.set_smooth_group(-1)
				target.add_vertex(v)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, steel)
	ls.generate_normals()
	ls.commit(mesh)
	strip.cull_mode = BaseMaterial3D.CULL_DISABLED
	steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_set_material(1, strip)
	var table := MeshInstance3D.new()
	table.name = "Turntable"
	table.mesh = mesh
	stage.add_child(table)
	var glow := OmniLight3D.new()
	glow.position = Vector3(0, 0.12, 0)
	glow.light_color = Color("ff7a1a")
	glow.light_energy = 0.7
	glow.omni_range = 2.6
	glow.light_specular = 0.0
	stage.add_child(glow)


static func _spot(stage: Node3D, from: Vector3, to: Vector3, color: Color, energy: float, angle: float, shadow: bool, haze: float) -> void:
	var spot := SpotLight3D.new()
	stage.add_child(spot)
	spot.position = from
	spot.basis = Basis.looking_at(to - from)
	spot.light_color = color
	spot.light_energy = energy
	spot.spot_range = 14.0
	spot.spot_angle = angle
	spot.spot_angle_attenuation = 1.4
	spot.shadow_enabled = shadow
	spot.shadow_blur = 1.6
	spot.light_volumetric_fog_energy = haze


static func _lights(stage: Node3D) -> void:
	# Warm key from the front left, cool edge from behind, orange kick from the right.
	_spot(stage, Vector3(-3.0, 5.4, 5.2), Vector3(0, 0.9, 0), Color("ffe9d2"), 8.5, 26.0, true, 0.6)
	_spot(stage, Vector3(3.4, 4.6, -3.6), Vector3(0, 1.0, 0), Color("8fc4ff"), 13.0, 30.0, true, 5.0)
	_spot(stage, Vector3(-3.8, 4.2, -3.4), Vector3(0, 1.0, 0), Color("ff8a3a"), 7.0, 30.0, false, 4.0)
	# Wall washers under visible luminaires.
	for x: float in [-6.0, 0.0, 6.0]:
		var fixture := Node3D.new()
		stage.add_child(fixture)
		fixture.position = Vector3(x, 5.0, DEPTH + 0.35)
		fixture.rotation.x = 0.5
		ArenaAtmosphere._add_fixture(fixture, "Hall", Color("ffd3a1"))
		_spot(stage, Vector3(x, 4.8, DEPTH + 0.9), Vector3(x, 0.0, DEPTH + 0.5), Color("ffc48a"), 5.0, 48.0, false, 2.0)
