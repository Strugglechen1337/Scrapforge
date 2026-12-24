extends Node3D

const SAW_RADIUS := 1.18
const SAW_HEIGHT := 1.02
const SAW_ORBIT_SPEED := 1.8
const SAW_SPIN_SPEED := 14.0

var animated: Array[Node3D] = []
var blades: Array[Node3D] = []
var orbiters: Array[Node3D] = []
var time := 0.0
var mat_map: Dictionary = {}
## Weapons grow a little with every level.
var grown := 1.0
var blade_radius := SAW_RADIUS
var blade_orbit_speed := SAW_ORBIT_SPEED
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

func add_model(id: String, size := 1.0, offset := Vector3.ZERO, rot_deg := Vector3.ZERO, node_name := "") -> Node3D:
	var packed := load("res://assets/models/modules/" + id + ".glb") as PackedScene
	var model := packed.instantiate() as Node3D
	model.name = node_name if not node_name.is_empty() else "asset_" + id
	model.position = offset
	model.rotation_degrees = rot_deg
	model.scale = Vector3.ONE * size
	add_child(model)
	_apply_materials(model)
	return model

func _apply_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		for surface in range(mesh_node.mesh.get_surface_count()):
			var original := mesh_node.get_active_material(surface)
			if original and mat_map.has(original.resource_name):
				mesh_node.set_surface_override_material(surface, mat_map[original.resource_name])
		mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_apply_materials(child)

func drone(parent: Node3D) -> Node3D:
	var body := add_sketchfab("drone", 0.34)
	if parent != self:
		body.reparent(parent)
	return body

func add_sketchfab(id: String, size: float, offset := Vector3.ZERO) -> Node3D:
	var packed := load("res://assets/third_party/sketchfab/modules/" + id + ".glb") as PackedScene
	var model := packed.instantiate() as Node3D
	model.name = "asset_" + id
	model.position = offset
	model.scale = Vector3.ONE * size
	add_child(model)
	tint_asset(model)
	return model

func tint_asset(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		mesh_node.material_override = mat_map["mat_metal" if module_id in ["drone", "hive_drone"] else "steel"]
		mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		tint_asset(child)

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
	blades.clear()
	orbiters.clear()
	barrel_parts.clear()
	exhaust_nodes.clear()
	primary_part = null
	muzzle_marker = null
	mat_map = gear
	grown = 0.94 + 0.05 * (level - 1)
	var evo_base := {
		"vulcan": "minigun",
		"prism_laser": "laser",
		"inferno": "flamethrower",
		"singularity": "plasma",
		"bastion": "turret",
		"hive_drone": "drone",
	}
	if id in evo_base:
		id = evo_base[id]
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
		"sensor":
			add_sketchfab("sensor", 1.0)
			if level >= 2:
				add_model("sensor_pod", 0.9, Vector3(-0.20, 0.14, 0.02), Vector3.ZERO, "pod_l")
			if level >= 3:
				add_model("radar_array", 0.75, Vector3(0, -0.06, 0.02), Vector3.ZERO, "sweep")
			if level >= 4:
				add_model("sensor_pod", 0.9, Vector3(0.20, 0.14, 0.02), Vector3.ZERO, "pod_r")
			if level >= 5:
				add_model("armor_plate", 0.7, Vector3(0, 0.24, 0.04), Vector3(75, 0, 0), "brow")
		"drone":
			add_model("drone_dock", 1.0, Vector3.ZERO, Vector3.ZERO, "dock")
			if level >= 3:
				add_model("magnet_coil", 0.7, Vector3(-0.20, 0.08, 0.06), Vector3.ZERO, "relay_l")
			if level >= 5:
				add_model("magnet_coil", 0.7, Vector3(0.20, 0.08, 0.06), Vector3.ZERO, "relay_r")
			for i in range(1 + int(level / 2)):
				var d := add_sketchfab("drone", 0.42 + level * 0.03)
				d.position = Vector3((i * 2 - 1) * 0.7, 0.5, 0)
				orbiters.append(d)
		"armor":
			add_model("armor", 1.0)
			var offsets := [
				Vector3(-0.22, 0.08, 0.10),
				Vector3(0.22, 0.08, 0.10),
				Vector3(-0.20, -0.10, 0.08),
				Vector3(0.20, -0.10, 0.08),
			]
			for i in range(mini(level - 1, offsets.size())):
				add_model("armor_plate", 0.95, offsets[i], Vector3(0, -18 if i % 2 == 0 else 18, 0), "plate_" + str(i))
		"magnet":
			add_model("magnet", 1.0)
			var coil_pos := [
				Vector3(-0.24, 0.0, 0.08),
				Vector3(0.24, 0.0, 0.08),
				Vector3(-0.24, 0.14, 0.06),
				Vector3(0.24, 0.14, 0.06),
			]
			var count := 0 if level < 2 else (2 if level < 4 else 4)
			for i in range(count):
				add_model("magnet_coil", 0.9, coil_pos[i], Vector3.ZERO, "mcoil_" + str(i))
		"cooldown":
			add_model("cooldown", 1.0)
			if level >= 2:
				add_model("cooldown_tank", 0.95, Vector3(-0.25, 0.0, 0.0), Vector3.ZERO, "ctank_l")
			if level >= 4:
				add_model("cooldown_tank", 0.95, Vector3(0.25, 0.0, 0.0), Vector3.ZERO, "ctank_r")
		"radar":
			var dish := add_sketchfab("radar", 0.95 + level * 0.05)
			animated.append(dish)
			if level >= 3:
				var arr := add_model("radar_array", 1.0, Vector3.ZERO, Vector3.ZERO, "array")
				animated.append(arr)
			for i in range(int(level / 2)):
				var d := drone(self)
				d.position = Vector3((i * 2 - 1) * 0.7, 0.5, 0)
				orbiters.append(d)
		"thruster":
			add_sketchfab("thruster", 0.95 + level * 0.05)
			if level >= 3:
				add_model("thruster_fin", 0.95 + level * 0.03, Vector3.ZERO, Vector3.ZERO, "fins")
			for side in [-1, 1]:
				exhaust(Vector3(side * 0.29, -0.35, 0.03), true)
		"saw", "shredder":
			add_model("mount_bracket", 0.85, Vector3(0, 0, 0.08))
			var blade := add_sketchfab("saw", 1.15 if id == "shredder" else 0.95, Vector3(0, 0, -0.32))
			blade.name = "asset_saw"
			animated.append(blade)
		"shield":
			add_sketchfab("shield", 0.42 + 0.025 * level, Vector3(0, 0, 0.1))
			add_model("shield_emitter", 1.05, Vector3(0, 0, -0.32), Vector3.ZERO, "emitter")
			for i in range(level):
				var a := TAU * i / maxf(level, 1)
				var pylon := add_model("shield_pylon", 0.9, Vector3(cos(a) * 0.36, sin(a) * 0.36, -0.30), Vector3(0, 0, rad_to_deg(a) - 90), "pylon_" + str(i))
				pylon.name = "pylon_" + str(i)
	var muzzle_offsets := {
		"minigun": Vector3(0.0, 0.0, -0.58),
		"rocket": Vector3(0.0, 0.03, -0.30),
		"swarm": Vector3(0.0, 0.03, -0.30),
		"turret": Vector3(0.0, 0.10, -0.48),
		"flamethrower": Vector3(0.0, 0.02, -0.55),
		"laser": Vector3(0.0, -0.02, -0.60),
		"plasma": Vector3(0.0, 0.0, -0.55),
		"drone": Vector3(0.0, 0.14, -0.25),
	}
	var base_key: String = evo_base.get(id, id)
	if muzzle_offsets.has(base_key):
		muzzle_marker = Marker3D.new()
		muzzle_marker.name = "muzzle"
		muzzle_marker.position = muzzle_offsets[base_key]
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
		var mult := 2.6 if (module_id in ["saw", "shredder"] and saw_active_t > 0.0) else 1.0
		n.rotate_y(delta * 4.5 * mult)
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
	for i in range(blades.size()):
		var angle := time * blade_orbit_speed + TAU * i / blades.size()
		blades[i].position = Vector3(cos(angle) * blade_radius, SAW_HEIGHT, sin(angle) * blade_radius)
		if blades[i].get_child_count() > 0:
			blades[i].get_child(0).rotate_y(delta * SAW_SPIN_SPEED)
	for i in range(orbiters.size()):
		var angle := time * 1.1 + TAU * i / orbiters.size()
		orbiters[i].position = Vector3(cos(angle) * 0.55, 0.45, sin(angle) * 0.40)
