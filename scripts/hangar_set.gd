class_name HangarSet
extends RefCounted
## The base behind the mech on PC. It grows in three stages: field camp, industrial hangar, fortress.
## Every permanent upgrade has a station that fills up with its level, unlocked mechs stand parked.
## Models: tools/blender/concept/hangar.py and base.py. Mobile keeps its simpler hall in world_3d.gd and only gets the stations.

const DEPTH := -5.6
const FLOOR_Y := -0.14
const ARMS := [
	[Vector3(-2.75, FLOOR_Y, -1.5), 1.05, 1.0],
	[Vector3(2.9, FLOOR_Y, -1.9), -0.95, 1.08],
	[Vector3(5.0, FLOOR_Y, 0.4), -1.7, 0.95],
	[Vector3(-5.4, FLOOR_Y, 0.2), 1.75, 0.95],
]


## Station per upgrade: place, turn, then first unit, step between units and where the sixth would go.
const STATIONS := {
	"hull": [Vector3(-2.15, FLOOR_Y, -2.0), 0.35, Vector3(-0.40, 0.0, 0.0), Vector3(0.20, 0.0, 0.0)],
	"damage": [Vector3(2.15, FLOOR_Y, -2.0), -0.30, Vector3(-0.44, 0.0, 0.02), Vector3(0.22, 0.0, 0.0)],
	"speed": [Vector3(0.0, 3.05, -2.7), 0.0, Vector3(-1.24, 0.0, 0.0), Vector3(0.62, 0.0, 0.0)],
	"scrap": [Vector3(-3.35, FLOOR_Y, -3.0), 0.40, Vector3(-0.38, 0.0, 0.34), Vector3(0.38, 0.0, 0.0)],
	"magnet": [Vector3(3.35, FLOOR_Y, -3.0), 0.0, Vector3(0.0, 0.62, 0.0), Vector3(0.0, 0.20, 0.0)],
}
const PARKED := [Vector3(-1.75, FLOOR_Y, -4.0), Vector3(1.75, FLOOR_Y, -4.0), Vector3(-3.5, FLOOR_Y, -4.4), Vector3(3.5, FLOOR_Y, -4.4)]


## Changes whenever the base has to be put together again.
static func signature(progress: ProgressState) -> String:
	var out := "%d|%s" % [progress.base_stage, progress.selected_chassis]
	for id: String in ProgressState.UPGRADE_IDS:
		out += "|%d" % progress.level(id)
	for id: String in ChassisCatalog.CHASSIS_IDS:
		out += "|" + str(progress.is_chassis_unlocked(id))
	return out


static func build(stage: Node3D, progress: ProgressState, skin: Resource) -> void:
	var steel := ComicLook.shader_material("comic", {"rust": 0.15, "glow": 2.6, "detail": 0.7, "paint": Color("7d7f58"), "accent": Color("8a4a26")})
	if OS.has_feature("mobile"):
		# The phone keeps its plain hall, but the bought upgrades stand there too.
		_stations(stage, steel, progress)
		return
	match progress.base_stage:
		1:
			_camp(stage, steel)
		2:
			_shell(stage, steel)
			_workshop(stage, steel)
			_props(stage)
			_lights(stage)
			_sparks(stage, Vector3(-1.72, 1.46, -0.92))
			_sparks(stage, Vector3(2.05, 1.50, -1.30))
		_:
			_fortress(stage, steel)
	_stations(stage, steel, progress)
	_park(stage, progress, skin)


static func _stations(stage: Node3D, mat: Material, progress: ProgressState) -> void:
	for id: String in STATIONS:
		var level := progress.level(id)
		if level == 0:
			continue
		var plan: Array = STATIONS[id]
		var place := Transform3D(Basis(Vector3.UP, plan[1]), plan[0])
		_batch(stage, "st_" + id, mat, [place], true)
		var units: Array[Transform3D] = []
		for i in level:
			var at: Vector3 = plan[2] + plan[3] * i
			if id == "scrap" and i >= 3:
				at = plan[2] + Vector3(0.19 + 0.38 * (i - 3), 0.32, 0.0)
			units.append(place * Transform3D(Basis(Vector3.UP, 0.25 * i if id == "scrap" else 0.0), at))
		_batch(stage, "st_%s_unit" % id, mat, units, true)


## The other mechs wait in the back.
static func _park(stage: Node3D, progress: ProgressState, skin: Resource) -> void:
	var slot := 0
	for id: String in ChassisCatalog.CHASSIS_IDS:
		if id == progress.selected_chassis or not progress.is_chassis_unlocked(id):
			continue
		var mech := Robot3D.new()
		mech.name = "Parked_" + id
		stage.add_child(mech)
		mech.set_process(false)
		if skin:
			mech.set_skin(skin)
		mech.set_chassis(id)
		mech.position = PARKED[slot]
		mech.rotation.y = -0.16 * signf(mech.position.x)
		slot += 1


static func _ruin_batch(stage: Node3D, model: String, transforms: Array[Transform3D]) -> void:
	_batch(stage, model, ComicLook.shader_material("ruin", {"dust_amount": 0.12}), transforms, true)


static func _spot_at(x: float, z: float, yaw := 0.0, size := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), Vector3(x, FLOOR_Y, z))


static func _camp(stage: Node3D, mat: Material) -> void:
	_ruin_batch(stage, "camp_ground", [_spot_at(0, -1.0)])
	_batch(stage, "deck", mat, [Transform3D(Basis.IDENTITY.scaled(Vector3(0.80, 0.8, 0.80)), Vector3(0, -0.02, 0))])
	_ruin_batch(stage, "camp_shack", [_spot_at(-3.3, -5.0, 0.28), _spot_at(3.7, -5.2, -0.34)])
	_ruin_batch(stage, "camp_tarp", [_spot_at(-6.3, -3.2, 0.5), _spot_at(6.6, -3.4, -0.45)])
	_ruin_batch(stage, "camp_crane", [_spot_at(0.75, -5.6, -0.12, 0.98)])
	_ruin_batch(stage, "camp_light", [_spot_at(-4.9, -3.4, 0.7, 1.05), _spot_at(5.0, -3.5, -0.7, 1.05)])
	_ruin_batch(stage, "base_dish", [_spot_at(5.7, -1.2, -0.5, 1.1)])
	_ruin_batch(stage, "camp_drums", [_spot_at(-4.4, -1.6, 0.3), _spot_at(4.6, -2.2, 2.0)])
	_ruin_batch(stage, "camp_bags", [_spot_at(-5.2, 0.6, 0.9), _spot_at(5.2, 0.7, -0.9), _spot_at(6.4, -0.6, -1.2)])
	_ruin_batch(stage, "generator", [_spot_at(-6.6, -0.9, 0.6, 0.9)])
	_ruin_batch(stage, "crates", [_spot_at(6.9, -2.0, -0.4, 0.8)])
	var fence: Array[Transform3D] = []
	for i in range(-4, 5):
		fence.append(_spot_at(i * 3.0, -7.0))
	for side: float in [-1.0, 1.0]:
		for k in 3:
			fence.append(_spot_at(side * 9.0, -5.5 + k * 3.0, PI * 0.5))
	_ruin_batch(stage, "camp_fence", fence)
	# The ruined city stands dark behind the fence.
	_ruin_batch(stage, "tower_a", [_spot_at(-9.5, -17.0, 0.3, 1.2)])
	_ruin_batch(stage, "tower_b", [_spot_at(8.5, -19.0, -0.2, 1.3)])
	_ruin_batch(stage, "house_c", [_spot_at(-1.5, -16.0, 0.1, 1.2)])
	_spot(stage, Vector3(-3.4, 5.4, 5.6), Vector3(0, 0.9, 0), Color("ffe2bd"), 30.0, 30.0, true, 0.3)
	_spot(stage, Vector3(4.9, 3.2, -3.4), Vector3(0, 0.8, -0.6), Color("ffdca0"), 22.0, 40.0, true, 1.0)
	_spot(stage, Vector3(-4.8, 3.2, -3.3), Vector3(0.2, 0.6, -1.0), Color("ffdca0"), 18.0, 44.0, false, 1.0)
	for x: float in [-3.2, 3.6]:
		_spot(stage, Vector3(x, 2.1, -3.4), Vector3(x, 0.7, -5.4), Color("ffb868"), 7.0, 58.0, false, 0.4)
	_spot(stage, Vector3(0, 9.0, 2.0), Vector3(0, 0, -4.5), Color("8fa9d8"), 9.0, 60.0, false, 0.0)


static func _fortress(stage: Node3D, mat: Material) -> void:
	var tiles: Array[Transform3D] = []
	for x in range(-4, 5):
		for z in range(-2, 4):
			tiles.append(_spot_at(x * 3.0, z * 3.0))
	_batch(stage, "fort_tile", mat, tiles)
	var walls: Array[Transform3D] = []
	for i in range(-3, 4):
		walls.append(_spot_at(i * 3.0, DEPTH))
	for side: float in [-1.0, 1.0]:
		for k in range(4):
			walls.append(_spot_at(side * 9.0, DEPTH + 1.5 + k * 3.0, -side * PI * 0.5))
	_batch(stage, "fort_wall", mat, walls)
	_batch(stage, "deck", mat, [Transform3D(Basis.IDENTITY.scaled(Vector3(0.86, 1.0, 0.86)), Vector3.ZERO)])
	_batch(stage, "fort_console", mat, [_spot_at(-4.9, -2.0, 0.75), _spot_at(4.9, -2.0, -0.75), _spot_at(6.2, -3.8, -0.5)], true)
	_batch(stage, "fort_core", mat, [_spot_at(-5.8, -4.2, 0.5, 1.15)], true)
	_batch(stage, "fort_turret", mat, [_spot_at(-6.6, -1.4, 0.4), _spot_at(6.7, -1.4, -0.4)], true)
	_ruin_batch(stage, "base_dish", [Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.2), Vector3(5.4, 4.7, DEPTH + 0.1))])
	var arms: Array[Transform3D] = []
	for arm: Array in ARMS.slice(0, 2):
		arms.append(Transform3D(Basis(Vector3.UP, arm[1]).scaled(Vector3.ONE * arm[2]), arm[0]))
	_batch(stage, "arm", mat, arms, true)
	var beams: Array[Transform3D] = []
	for x: float in [-6.0, 0.0, 6.0]:
		beams.append(Transform3D(Basis.IDENTITY, Vector3(x, 4.25, -1.6)))
	_batch(stage, "truss", mat, beams)
	# Ring of light round the turntable.
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.62
	torus.outer_radius = 1.68
	ring.mesh = torus
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(0.35, 1.5, 1.8)
	ring.material_override = glow
	ring.position.y = FLOOR_Y + 0.03
	stage.add_child(ring)
	_spot(stage, Vector3(-3.4, 5.4, 5.6), Vector3(0, 0.9, 0), Color("f4f6ff"), 34.0, 27.0, true, 0.3)
	_spot(stage, Vector3(3.4, 4.8, -3.6), Vector3(0, 1.0, 0), Color("7fe4ff"), 26.0, 32.0, true, 1.4)
	_spot(stage, Vector3(4.6, 2.6, 4.4), Vector3(0, 1.0, 0), Color("ffb070"), 5.0, 26.0, false, 0.2)
	for x: float in [-6.0, -2.0, 2.0, 6.0]:
		_spot(stage, Vector3(x, 4.5, DEPTH + 2.8), Vector3(x, 1.0, DEPTH + 0.4), Color("a9ecff"), 7.0, 50.0, false, 1.0)
	_sparks(stage, Vector3(-1.72, 1.46, -0.92), Color(0.75, 1.0, 1.0), Color(0.2, 0.75, 1.0))
	_sparks(stage, Vector3(2.05, 1.50, -1.30), Color(0.75, 1.0, 1.0), Color(0.2, 0.75, 1.0))


static func _batch(stage: Node3D, model: String, mat: Material, transforms: Array[Transform3D], shadow := false) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = ComicLook.mesh("hangar_" + model if ResourceLoader.exists("res://assets/comic/hangar_%s.glb" % model) else model)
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
static func _sparks(stage: Node3D, at: Vector3, hot := Color(1.0, 0.85, 0.5), cold := Color(1.0, 0.45, 0.1)) -> void:
	var proc := ParticleProcessMaterial.new()
	proc.direction = Vector3(0.4, 0.8, 0.5)
	proc.spread = 55.0
	proc.initial_velocity_min = 0.8
	proc.initial_velocity_max = 2.6
	proc.gravity = Vector3(0, -5.0, 0)
	proc.scale_min = 0.5
	proc.scale_max = 1.0
	proc.color_ramp = CombatEffects3D.fade_ramp(hot, cold)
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
	arc.light_color = cold.lerp(hot, 0.5)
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
