extends Node3D

const SAW_SPIN_SPEED := 9.0
## Hub at the end of the saw arm, see tools/blender/concept/parts.py.
const SAW_HUB := Vector3(0, 0.02, -0.50)

var animated: Array[Node3D] = []
var orbiters: Array[Node3D] = []
## Things that turn round an axis of their own: node, axis, speed.
var spinners: Array = []
var time := 0.0
var mat_map: Dictionary = {}
## Weapons grow a little with every level.
var grown := 1.0
var module_id := ""
var primary_part: Node3D
var muzzle_marker: Marker3D
var barrel_parts: Array[Node3D] = []
var exhaust_nodes: Array[Node3D] = []
var fire_recoil := 0.0
var spin_rate := 0.0
var glow_level := 0.0
var move_intensity := 0.0
var saw_active_t := 0.0

## Part in the comic style from tools/blender/concept.
func add_comic(asset: String, node_name: String, size := 1.0, offset := Vector3.ZERO) -> Node3D:
	var model := MeshInstance3D.new()
	model.name = "asset_" + node_name
	model.mesh = ComicLook.mesh(asset)
	model.material_override = mat_map["comic"]
	model.position = offset
	model.scale = Vector3.ONE * size
	add_child(model)
	return model

## A scout drone with its two spinning rotors.
func add_drone(node_name: String, size: float) -> Node3D:
	var body := add_comic("scout_drone", node_name, size, Vector3(0.7, 0.5, 0))
	for side in [-1.0, 1.0]:
		var rotor := add_comic("scout_rotor", "rotor", 1.0, Vector3(0.45 * side, 0.13, 0))
		remove_child(rotor)
		body.add_child(rotor)
		spinners.append([rotor, Vector3.UP, 26.0 * side])
	return body

func exhaust(pos: Vector3, is_cyan: bool) -> void:
	var flame: Variant = CPUParticles3D.new() if OS.has_feature("mobile") else GPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.14, 0.14)
	var mat := CombatEffects3D.soft_material(true)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color(0.25, 0.92, 1.0, 0.85) if is_cyan else Color(1.0, 0.52, 0.12, 0.85)
	quad.material = mat
	if flame is GPUParticles3D:
		var process := ParticleProcessMaterial.new()
		process.direction = Vector3.DOWN
		process.spread = 15
		process.initial_velocity_min = 0.4
		process.initial_velocity_max = 1.0
		process.gravity = Vector3.ZERO
		flame.process_material = process
		flame.draw_pass_1 = quad
	else:
		flame.mesh = quad
		flame.direction = Vector3.DOWN
		flame.spread = 15
		flame.initial_velocity_min = 0.4
		flame.initial_velocity_max = 1.0
		flame.gravity = Vector3.ZERO
	flame.amount = 3 if OS.has_feature("mobile") else 6
	flame.lifetime = 0.35
	flame.position = pos
	add_child(flame)
	exhaust_nodes.append(flame)

## `gear` is a material set from ComicLook.gear().
func build(id: String, level: int, gear: Dictionary) -> void:
	module_id = id
	animated.clear()
	spinners.clear()
	orbiters.clear()
	barrel_parts.clear()
	exhaust_nodes.clear()
	primary_part = null
	muzzle_marker = null
	mat_map = gear
	grown = 0.94 + 0.05 * (level - 1)
	if UpgradeState.base_of(id) not in [id, "saw"]:
		id = UpgradeState.base_of(id)
		level = 5
		grown = 1.18
	match id:
		"laser":
			primary_part = add_comic("laser", id, grown)
			if level >= 3:
				add_comic("laser", "aux", 0.6, Vector3(0.13, -0.10, 0.03))
			if level >= 5:
				add_comic("laser", "aux_2", 0.6, Vector3(-0.13, -0.10, 0.03))
		"minigun":
			primary_part = add_comic("gatling_body", id, grown)
			barrel_parts.append(add_comic("gatling_barrels", "barrels", grown))
			if level >= 3:
				add_comic("gatling_body", "body_2", 0.72, Vector3(0.18, 0.05, 0.03))
				barrel_parts.append(add_comic("gatling_barrels", "barrels_2", 0.72, Vector3(0.18, 0.05, 0.03)))
			if level >= 5:
				add_comic("gatling_body", "body_3", 0.72, Vector3(-0.18, 0.05, 0.03))
				barrel_parts.append(add_comic("gatling_barrels", "barrels_3", 0.72, Vector3(-0.18, 0.05, 0.03)))
		"rocket":
			primary_part = add_comic("missile_pod", id, grown)
		"swarm":
			primary_part = add_comic("missile_pod", id, 1.12)
		"flamethrower":
			primary_part = add_comic("flamer", id, grown)
			if level >= 3:
				add_comic("flamer", "aux", 0.66, Vector3(0.15, -0.06, 0.03))
			if level >= 5:
				add_comic("flamer", "aux_2", 0.66, Vector3(-0.15, -0.06, 0.03))
			exhaust(Vector3(0, 0.02, -0.56), false)
		"plasma":
			primary_part = add_comic("tesla", id, grown)
		"turret":
			primary_part = add_comic("flak", id, grown)
			if level >= 4:
				add_comic("flak", "aux", 0.6, Vector3(0.0, 0.20, 0.06))
		"autocannon":
			primary_part = add_comic("autocannon", id, grown)
			if level >= 3:
				add_comic("autocannon", "aux", 0.62, Vector3(0.17, 0.06, 0.03))
			if level >= 5:
				add_comic("autocannon", "aux_2", 0.62, Vector3(-0.17, 0.06, 0.03))
		"railgun":
			primary_part = add_comic("railgun", id, grown)
		"mortar":
			# Stands on the back plate and fires over the head.
			primary_part = add_comic("siege_mortar", id, grown * 0.82, Vector3(0, 0.16, 0.02))
			if level >= 5:
				primary_part.position.x = 0.17
				add_comic("siege_mortar", "aux", 0.82, Vector3(-0.25, 0.16, 0.02))
		"cryo":
			primary_part = add_comic("cryo", id, grown)
			if level >= 4:
				add_comic("cryo", "aux", 0.6, Vector3(0.17, -0.05, 0.03))
		"disc":
			primary_part = add_comic("disc_launcher", id, grown * 0.92)
			if level >= 5:
				add_comic("disc_launcher", "aux", 0.6, Vector3(0.0, 0.19, 0.04))
		"tesla":
			primary_part = add_comic("tesla_coil", id, grown * 0.95, Vector3(0.30, 0.24, 0.02))
			if level >= 4:
				add_comic("tesla_coil", "aux", 0.62, Vector3(-0.34, 0.26, 0.02))
		"mines":
			primary_part = add_comic("mine_rack", id, grown * 0.95, Vector3(0, 0.02, 0.36))
		"battery":
			primary_part = add_comic("battery", id, 0.95 * grown, Vector3(0, -0.20, 0.14))
			primary_part.rotation.y = PI
			if level >= 4:
				var second := add_comic("battery", "aux", 0.6, Vector3(0, -0.42, 0.12))
				second.rotation.y = PI
		"repair":
			primary_part = add_comic("repair_unit", id, 0.85 * grown, Vector3(-0.36, 0.20, 0.10))
			primary_part.rotation.y = PI
		"breaker":
			primary_part = add_comic("breaker", id, 0.85 * grown, Vector3(0.36, -0.10, 0.10))
			primary_part.rotation.y = PI
		"spikes":
			primary_part = add_comic("spikes", id, 1.05 * grown, Vector3(0, 0.20, -0.02))
			if level >= 3:
				add_comic("spikes", "aux", 0.7, Vector3(0, -0.12, -0.02))
		# Sensors and the radar share the head: one sits a little to the right, one to the left.
		"sensor":
			primary_part = add_comic("sensor", id, 0.88 * grown, Vector3(-0.10, 0.06, -0.02))
			if level >= 3:
				add_comic("sensor", "aux", 0.5, Vector3(-0.32, 0.02, 0.03))
			if level >= 5:
				add_comic("sensor", "aux_2", 0.5, Vector3(-0.10, 0.36, 0.05))
		"radar":
			var foot := Vector3(0.17, 0.08, 0.06)
			add_comic("radar_base", "base", 0.8 * grown, foot)
			primary_part = add_comic("radar_dish", id, 0.8 * grown, foot)
			animated.append(primary_part)
			if level >= 4:
				animated.append(add_comic("radar_dish", "aux", 0.45, Vector3(-0.22, 0.05, 0.10)))
			for i in range(int(level / 2)):
				orbiters.append(add_drone("scout_%d" % i, 0.42))
		"drone":
			# The dock on the back, the drones fly around the mech.
			primary_part = add_comic("radar_base", id, 0.9 * grown, Vector3(0, 0.10, 0.06))
			for i in range(1 + int(level / 2)):
				orbiters.append(add_drone("scout_%d" % i, 0.50 + level * 0.025))
		"armor":
			primary_part = add_comic("armor", id, 1.0 * grown, Vector3(0, 0.02, -0.02))
			for i in range(mini(level - 1, 4)):
				var side := -1.0 if i % 2 == 0 else 1.0
				var plate := add_comic("armor_plate", "plate_%d" % i, 1.0, Vector3(side * 0.31, 0.04 - 0.20 * int(i / 2), -0.04))
				plate.rotation.y = side * -0.5
		"magnet":
			# Lies across the belly below the breast plate.
			primary_part = add_comic("magnet", id, 0.80 * grown, Vector3(0, -0.36, -0.02))
			if level >= 3:
				add_comic("magnet", "aux", 0.45, Vector3(0, -0.52, 0.0))
			if level >= 5:
				add_comic("magnet", "aux_2", 0.45, Vector3(0, -0.20, -0.16))
		"cooldown":
			# Core socket is on the chest, the radiator belongs on the left of the back.
			primary_part = add_comic("cooler", id, 0.78 * grown, Vector3(-0.27, 0.10, 0.98))
			if level >= 3:
				add_comic("cooler", "aux", 0.45, Vector3(-0.27, 0.37, 0.96))
			if level >= 5:
				add_comic("cooler", "aux_2", 0.45, Vector3(-0.27, -0.16, 0.96))
		"thruster":
			primary_part = add_comic("thruster", id, 0.92 * grown, Vector3(0, 0.02, 0.16))
			if level >= 4:
				add_comic("thruster", "aux", 0.55, Vector3(0, -0.02, 0.30))
			for side in [-1, 1]:
				exhaust(Vector3(side * 0.27, -0.32, 0.20), false)
		"saw", "shredder":
			var blade_size := 1.35 if id == "shredder" else 0.9 * grown
			add_comic("saw_arm", "arm", 1.0)
			var blade := add_comic("saw_blade", "saw", blade_size, SAW_HUB)
			spinners.append([blade, Vector3.RIGHT, SAW_SPIN_SPEED])
			if level >= 4:
				spinners.append([add_comic("saw_blade", "aux", blade_size * 0.7, SAW_HUB + Vector3(0.09, 0, 0)), Vector3.RIGHT, -SAW_SPIN_SPEED])
		"shield":
			primary_part = add_comic("shield_gen", id, 0.82 * grown, Vector3(0.27, 0.02, 0.10))
			if level >= 3:
				add_comic("shield_gen", "aux", 0.45, Vector3(0.27, 0.29, 0.10))
			if level >= 5:
				add_comic("shield_gen", "aux_2", 0.45, Vector3(0.27, -0.25, 0.10))
	var muzzle_offsets := {
		"minigun": Vector3(0.0, 0.0, -0.58),
		"rocket": Vector3(0.0, 0.03, -0.30),
		"swarm": Vector3(0.0, 0.03, -0.30),
		"turret": Vector3(0.0, 0.10, -0.48),
		"flamethrower": Vector3(0.0, 0.02, -0.55),
		"laser": Vector3(0.0, -0.02, -0.60),
		"plasma": Vector3(0.0, 0.0, -0.55),
		"drone": Vector3(0.0, 0.14, -0.25),
		"autocannon": Vector3(0.0, 0.0, -0.74),
		"railgun": Vector3(0.0, 0.0, -0.74),
		"mortar": Vector3(0.0, 0.46, -0.20),
		"tesla": Vector3(0.0, 0.66, 0.0),
		"cryo": Vector3(0.0, 0.0, -0.60),
		"disc": Vector3(0.0, 0.0, -0.46),
	}
	if muzzle_offsets.has(id):
		muzzle_marker = Marker3D.new()
		muzzle_marker.name = "muzzle"
		muzzle_marker.position = muzzle_offsets[id]
		var parent_node: Node3D = primary_part if is_instance_valid(primary_part) else self
		parent_node.add_child(muzzle_marker)

func trigger_fire(strength := 1.0) -> void:
	fire_recoil = maxf(fire_recoil, strength)
	spin_rate = minf(1.0, spin_rate + 0.55 * strength)
	glow_level = maxf(glow_level, strength)
	if module_id in ["saw", "shredder"]:
		saw_active_t = 0.45

func _process(delta: float) -> void:
	time += delta
	fire_recoil = move_toward(fire_recoil, 0.0, delta * 5.2)
	spin_rate = move_toward(spin_rate, 0.0, delta * 1.8)
	glow_level = move_toward(glow_level, 0.0, delta * 2.8)
	saw_active_t = maxf(0.0, saw_active_t - delta)
	for n in animated:
		n.rotate_y(delta * 1.4)
	for bp in barrel_parts:
		if is_instance_valid(bp):
			bp.rotate_z(delta * (2.0 + spin_rate * 22.0))
	if is_instance_valid(primary_part):
		match module_id:
			"minigun", "vulcan":
				primary_part.position.z = fire_recoil * 0.06
			"rocket", "swarm":
				primary_part.position.z = fire_recoil * 0.11
				primary_part.rotation.x = fire_recoil * 0.18
			"turret", "bastion":
				primary_part.position.z = fire_recoil * 0.16
				primary_part.rotation.x = fire_recoil * 0.12
			"flamethrower", "inferno":
				primary_part.position.x = sin(time * 48.0) * fire_recoil * 0.018
				primary_part.position.z = fire_recoil * 0.04
			"laser", "prism_laser":
				primary_part.position.z = fire_recoil * 0.09
				var pulse := 1.0 + glow_level * 0.06
				primary_part.scale = Vector3.ONE * pulse * grown
			"disc", "buzzstorm":
				primary_part.position.z = fire_recoil * 0.12
			"autocannon", "titan_cannon":
				primary_part.position.z = fire_recoil * 0.14
			"railgun", "gauss":
				primary_part.position.z = fire_recoil * 0.18
				primary_part.rotation.x = fire_recoil * 0.10
			"mortar", "barrage":
				primary_part.position.y = 0.16 - fire_recoil * 0.06
			"plasma", "singularity":
				primary_part.position.z = fire_recoil * 0.10
	for ex in exhaust_nodes:
		if is_instance_valid(ex):
			if module_id in ["flamethrower", "inferno"]:
				var s := 0.45 + fire_recoil * 0.95 + sin(time * 36.0) * 0.08 * fire_recoil
				ex.scale = Vector3(1.0, 1.0, maxf(0.2, s))
				ex.visible = fire_recoil > 0.05
			elif module_id == "thruster":
				var s_t := 0.45 + move_intensity * 0.85 + sin(time * 24.0) * 0.06 * move_intensity
				ex.scale = Vector3(1.0, maxf(0.3, s_t), 1.0)
	for spin: Array in spinners:
		var boost := 2.8 if saw_active_t > 0.0 else 1.0
		spin[0].rotate_object_local(spin[1], delta * spin[2] * boost)
	for i in range(orbiters.size()):
		var angle := time * 1.1 + TAU * i / orbiters.size()
		orbiters[i].position = Vector3(cos(angle) * 1.05, 0.62 + sin(time * 2.1 + i) * 0.06, sin(angle) * 0.85)
		orbiters[i].rotation.z = sin(time * 1.7 + i) * 0.10
