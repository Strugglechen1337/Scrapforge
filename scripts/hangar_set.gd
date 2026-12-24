class_name HangarSet
extends RefCounted
## PC hangar: a steel workshop bay with assembly arms around the turntable, lit like a stage.
## The parts come from tools/blender/concept/hangar.py. Mobile keeps its simpler set in world_3d.gd.

const DEPTH := -5.6
const FLOOR_Y := -0.14
const ARMS := [
	[Vector3(-2.75, FLOOR_Y, -1.5), 1.05, 1.0],
	[Vector3(2.9, FLOOR_Y, -1.9), -0.95, 1.08],
	[Vector3(5.0, FLOOR_Y, 0.4), -1.7, 0.95],
	[Vector3(-5.4, FLOOR_Y, 0.2), 1.75, 0.95],
]


static func build(stage: Node3D) -> void:
	var steel := ComicLook.shader_material("comic", {"rust": 0.15, "glow": 2.6, "detail": 0.7, "paint": Color("7d7f58"), "accent": Color("8a4a26")})
	_shell(stage, steel)
	_workshop(stage, steel)
	_props(stage)
	_lights(stage)
	_sparks(stage, Vector3(-1.72, 1.46, -0.92))
	_sparks(stage, Vector3(2.05, 1.50, -1.30))


static func _batch(stage: Node3D, model: String, mat: Material, transforms: Array[Transform3D], shadow := false) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ComicLook.mesh("hangar_" + model)
	mm.instance_count = transforms.size()
	for i in transforms.size():
		mm.set_instance_transform(i, transforms[i])
	var node := MultiMeshInstance3D.new()
	node.name = model.to_pascal_case()
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(node)


static func _shell(stage: Node3D, mat: Material) -> void:
	var tiles: Array[Transform3D] = []
	var grates: Array[Transform3D] = []
	for x in range(-5, 6):
		for z in range(-2, 4):
			var spot := Transform3D(Basis(Vector3.UP, PI * 0.5 * ((x * 3 + z) % 4)), Vector3(x * 3.0, FLOOR_Y, z * 3.0))
			if absi(x) <= 1 and z in [0, 1]:
				grates.append(spot)
			else:
				tiles.append(spot)
	_batch(stage, "tile", mat, tiles)
	_batch(stage, "grate", mat, grates)
	var walls: Array[Transform3D] = []
	for i in range(-4, 5):
		walls.append(Transform3D(Basis.IDENTITY, Vector3(i * 3.0, FLOOR_Y, DEPTH)))
	for side: float in [-1.0, 1.0]:
		for k in range(4):
			walls.append(Transform3D(Basis(Vector3.UP, -side * PI * 0.5), Vector3(side * 9.0, FLOOR_Y, DEPTH + 1.5 + k * 3.0)))
	_batch(stage, "wall", mat, walls)


static func _workshop(stage: Node3D, mat: Material) -> void:
	_batch(stage, "deck", mat, [Transform3D(Basis.IDENTITY.scaled(Vector3(0.86, 1.0, 0.86)), Vector3.ZERO)])
	_batch(stage, "catwalk", mat, [
		Transform3D(Basis.IDENTITY, Vector3(-2.6, FLOOR_Y, DEPTH + 1.0)), Transform3D(Basis.IDENTITY, Vector3(0.4, FLOOR_Y, DEPTH + 1.0)),
		Transform3D(Basis.IDENTITY, Vector3(3.4, FLOOR_Y, DEPTH + 1.0)),
		Transform3D(Basis(Vector3.UP, -0.9), Vector3(5.6, FLOOR_Y, DEPTH + 2.7))], true)
	_batch(stage, "bench", mat, [Transform3D(Basis(Vector3.UP, 0.1), Vector3(-1.75, FLOOR_Y, DEPTH + 1.3))])
	var beams: Array[Transform3D] = []
	for x: float in [-6.0, 0.0, 6.0]:
		beams.append(Transform3D(Basis.IDENTITY, Vector3(x, 3.55, DEPTH + 2.2)))
		beams.append(Transform3D(Basis(Vector3.RIGHT, 0.0), Vector3(x, 4.15, -0.8)))
	for x: float in [-4.6, -1.4, 2.0, 5.0]:
		beams.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, 3.75, -2.6)))
	_batch(stage, "truss", mat, beams)
	_batch(stage, "chain", mat, [
		Transform3D(Basis.IDENTITY, Vector3(2.75, 4.3, -1.2)), Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3(1, 0.8, 1)), Vector3(3.05, 4.3, -1.5)),
		Transform3D(Basis.IDENTITY, Vector3(-1.55, 3.9, -2.4)), Transform3D(Basis(Vector3.UP, 0.4), Vector3(-3.6, 4.0, -2.0))])
	var arms: Array[Transform3D] = []
	for arm: Array in ARMS:
		arms.append(Transform3D(Basis(Vector3.UP, arm[1]).scaled(Vector3.ONE * arm[2]), arm[0]))
	_batch(stage, "arm", mat, arms, true)
	var rails: Array[Transform3D] = []
	for x: float in [-5.0, -3.0, 3.0, 5.0]:
		rails.append(Transform3D(Basis.IDENTITY, Vector3(x, FLOOR_Y, -3.3)))
	for side: float in [-1.0, 1.0]:
		for z: float in [-2.3, 1.9]:
			rails.append(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(side * 6.4, FLOOR_Y, z)))
	_batch(stage, "rail", mat, rails, true)
	_batch(stage, "cabinet", mat, [
		Transform3D(Basis(Vector3.UP, 0.12), Vector3(0.9, FLOOR_Y, DEPTH + 0.95)),
		Transform3D(Basis(Vector3.UP, -0.2), Vector3(5.4, FLOOR_Y, DEPTH + 0.8)),
		Transform3D(Basis(Vector3.UP, 0.3), Vector3(-6.6, FLOOR_Y, DEPTH + 0.9))])
	_batch(stage, "gantry", mat, [Transform3D(Basis.IDENTITY, Vector3(2.0, 3.35, DEPTH + 2.9))])


static func _props(stage: Node3D) -> void:
	var mat := ComicLook.shader_material("ruin", {"dust_amount": 0.1})
	for entry in [
		["cases_a", Vector3(3.2, FLOOR_Y, -4.3), 0.15, 1.0], ["cases_b", Vector3(-4.0, FLOOR_Y, -4.2), -0.3, 1.0],
		["crates", Vector3(7.0, FLOOR_Y, -3.0), 0.7, 0.9], ["generator", Vector3(-7.2, FLOOR_Y, -1.4), 0.2, 0.9]]:
		var prop := MeshInstance3D.new()
		prop.mesh = ComicLook.mesh(entry[0])
		prop.material_override = mat
		prop.position = entry[1]
		prop.rotation.y = entry[2]
		prop.scale = Vector3.ONE * entry[3]
		stage.add_child(prop)


## Welding at the left arm.
static func _sparks(stage: Node3D, at: Vector3) -> void:
	var proc := ParticleProcessMaterial.new()
	proc.direction = Vector3(0.4, 0.8, 0.5)
	proc.spread = 55.0
	proc.initial_velocity_min = 0.8
	proc.initial_velocity_max = 2.6
	proc.gravity = Vector3(0, -5.0, 0)
	proc.scale_min = 0.5
	proc.scale_max = 1.0
	proc.color_ramp = CombatEffects3D.fade_ramp(Color(1.0, 0.85, 0.5), Color(1.0, 0.45, 0.1))
	var quad := QuadMesh.new()
	quad.size = Vector2(0.035, 0.035)
	quad.material = CombatEffects3D.soft_material(true)
	var sparks := GPUParticles3D.new()
	sparks.name = "Sparks"
	sparks.process_material = proc
	sparks.draw_pass_1 = quad
	sparks.amount = 40
	sparks.lifetime = 0.8
	sparks.explosiveness = 0.35
	sparks.position = at
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stage.add_child(sparks)
	var arc := OmniLight3D.new()
	arc.position = at + Vector3(0.1, 0.1, 0.1)
	arc.light_color = Color("ffb060")
	arc.light_energy = 1.6
	arc.omni_range = 1.8
	stage.add_child(arc)


static func _spot(stage: Node3D, from: Vector3, to: Vector3, color: Color, energy: float, angle: float, shadow: bool, haze: float) -> void:
	var spot := SpotLight3D.new()
	stage.add_child(spot)
	spot.position = from
	spot.basis = Basis.looking_at(to - from)
	spot.light_color = color
	spot.light_energy = energy
	spot.spot_range = 16.0
	spot.spot_angle = angle
	spot.spot_angle_attenuation = 1.0
	spot.shadow_enabled = shadow
	spot.shadow_blur = 1.2
	spot.light_volumetric_fog_energy = haze


static func _lights(stage: Node3D) -> void:
	# Warm key from the front left, cool edge from behind, warm kick from the right.
	_spot(stage, Vector3(-3.4, 5.4, 5.6), Vector3(0, 0.9, 0), Color("fff0dc"), 34.0, 27.0, true, 0.3)
	_spot(stage, Vector3(3.4, 4.8, -3.6), Vector3(0, 1.0, 0), Color("ffc48c"), 24.0, 30.0, true, 1.6)
	_spot(stage, Vector3(4.6, 2.6, 4.4), Vector3(0, 1.0, 0), Color("ff9a4a"), 5.0, 26.0, false, 0.2)
	# Amber light below the lamp strips on the wall, one lamp over the bench.
	for x: float in [-6.0, 0.0, 6.0]:
		_spot(stage, Vector3(x, 4.4, DEPTH + 2.6), Vector3(x, 1.2, DEPTH), Color("ffbf85"), 6.0, 52.0, false, 1.4)
	_spot(stage, Vector3(-1.7, 2.2, DEPTH + 2.1), Vector3(-1.7, 0.8, DEPTH + 1.0), Color("ffd08a"), 5.0, 48.0, false, 0.6)
