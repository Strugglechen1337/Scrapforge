extends Node3D
class_name Robot3D

var state: UpgradeState
var definitions: Dictionary = {}
var signature := ""
var chassis_id := "colossus"
var skin: Resource
var body_material: ShaderMaterial
## Weapon materials in the colours of the skin, plain and evolved.
var gear := {}
var evolved_gear := {}
## The mech stands taller in the arena than in the hangar.
var size := 1.0
var sockets: Dictionary = {}
var parts: Node3D
var animation: AnimationPlayer
var clock := 0.0
var model: Node3D
var chassis: Dictionary = {}
const MAX_TORSO_TWIST := deg_to_rad(100.0)

var last_position := Vector3.ZERO
var motion := 0.0
var recoil := 0.0
var body_recoil := 0.0
var dash_lean := 0.0
var body_recoil_vel := 0.0
var last_facing_y := 0.0
var aim_yaw := 0.0
var previous_fire_clock := 0.0
var last_step_half := -1
var squat := 0.0
var heat := 0.0

func _ready() -> void:
	animation = AnimationPlayer.new()
	var library := AnimationLibrary.new()
	var walk := Animation.new()
	walk.length = 1.0
	walk.loop_mode = Animation.LOOP_LINEAR
	library.add_animation("Walk", walk)
	animation.add_animation_library("", library)
	add_child(animation)
	animation.play("Walk")
	parts = Node3D.new()
	add_child(parts)
	body_material = ComicLook.shader_material("comic", {"rust": 0.16, "glow": 2.4})
	scale = Vector3.ONE * size * ChassisCatalog.factor(chassis_id, "size")
	_build_chassis("colossus")
	set_skin(load("res://data/skins/standard.tres"))
	set_robot_layer(self)

## Weapons with a model that is enlarged so it reads from the game camera.
const BIG_WEAPONS := ["minigun", "laser", "flamethrower", "plasma", "rocket", "turret", "swarm", "hive_drone", "autocannon", "railgun", "mortar"]
const PARTS := ["torso", "head", "shoulder_l", "shoulder_r", "upper_arm_l", "upper_arm_r", "forearm_l", "forearm_r", "thigh_l", "thigh_r", "shin_l", "shin_r"]
const SOCKETS := [
	["left_arm", "forearm_l", Vector3(0, -0.03, 0.42)],
	["right_arm", "forearm_r", Vector3(0, -0.03, 0.42)],
	["left_shoulder", "shoulder_l", Vector3(0.04, 0.50, -0.04)],
	["right_shoulder", "shoulder_r", Vector3(-0.04, 0.50, -0.04)],
	["head", "torso", Vector3(0, 1.06, -0.02)],
	["back", "torso", Vector3(0, 0.52, -0.52)],
	["legs", "torso", Vector3(0, -0.06, -0.16)],
	["core", "torso", Vector3(0, 0.27, 0.40)],
]

func _build_chassis(id: String) -> void:
	if is_instance_valid(model):
		remove_child(model)
		model.queue_free()
	chassis.clear()
	sockets.clear()
	model = ComicLook.scene("mech_" + id)
	add_child(model)
	for part_name: String in PARTS:
		var node := model.find_child(part_name, true, false) as MeshInstance3D
		node.material_override = body_material
		chassis[part_name] = node
	for entry: Array in SOCKETS:
		sockets[entry[0]] = make_marker(chassis[entry[1]], entry[0], ChassisCatalog.socket(id, entry[0], entry[2]))
	set_robot_layer(model)

func make_marker(parent: Node3D, marker_name: String, offset: Vector3) -> Marker3D:
	var marker := Marker3D.new()
	marker.name = marker_name
	marker.position = offset
	marker.set_meta("rest_basis", Basis.IDENTITY)
	parent.add_child(marker)
	return marker

func set_skin(value: Resource) -> void:
	skin = value
	if not skin: return
	ComicLook.apply_skin(body_material, skin)
	gear = ComicLook.gear(skin)
	evolved_gear = ComicLook.gear(skin, true)
	signature = ""

func set_robot_layer(node: Node) -> void:
	if node is GeometryInstance3D:
		node.layers = 2
	for child in node.get_children(): set_robot_layer(child)

func set_chassis(id: String) -> void:
	if id not in ChassisCatalog.CHASSIS_IDS:
		id = "colossus"
	if chassis_id == id:
		return
	chassis_id = id
	scale = Vector3.ONE * size * ChassisCatalog.factor(id, "size")
	_build_chassis(id)
	signature = ""
	refresh()


func refresh() -> void:
	if not state or not is_instance_valid(parts): return
	var next := chassis_id + "|" + str(state.levels)
	if next == signature: return
	signature = next
	heat = 0.0
	for child in parts.get_children():
		parts.remove_child(child)
		child.queue_free()
	for id in definitions:
		var definition: UpgradeDefinition = definitions[id]
		var level := state.level(id)
		if level == 0 or not definition.visual_script or not sockets.has(definition.socket): continue
		var materials := evolved_gear if UpgradeState.EVOLUTIONS.has(id) else gear
		var module: Node3D = definition.visual_script.new()
		parts.add_child(module)
		var socket_name: String = state.arm_socket(id) if (id in state.ARM_WEAPONS or id in state.EVOLVED_ARM_WEAPONS) else definition.socket
		module.set_meta("socket", socket_name)
		module.set_meta("module_id", id)
		module.set_meta("level", level)
		module.build(id, level, materials)
		set_robot_layer(module)
		if id == "swarm":
			var other: Node3D = definition.visual_script.new()
			parts.add_child(other)
			other.set_meta("socket", "left_shoulder")
			other.set_meta("module_id", id)
			other.set_meta("level", level)
			other.build(id, level, materials)
			set_robot_layer(other)
	update_parts()

func update_parts() -> void:
	for part in parts.get_children():
		var mod_id: String = part.get_meta("module_id")
		var sock_name: String = "left_arm" if mod_id in ["saw", "shredder"] else str(part.get_meta("socket"))
		var socket: Marker3D = sockets[sock_name]
		follow_bone(part, socket, true)
		if mod_id in ["saw", "shredder"]:
			part.position += part.basis.orthonormalized() * Vector3(-0.18, -0.08, 0.02)
		if mod_id in BIG_WEAPONS or UpgradeState.base_of(mod_id) in BIG_WEAPONS:
			part.scale *= 1.4 * (1.0 + 0.03 * (int(part.get_meta("level")) - 1))

func follow_bone(part: Node3D, marker: Marker3D, weapon: bool) -> void:
	var local_transform := global_transform.affine_inverse() * marker.global_transform
	var rest_basis: Basis = marker.get_meta("rest_basis")
	var delta_basis := local_transform.basis.orthonormalized() * rest_basis.inverse()
	part.transform = Transform3D((delta_basis * Basis(Vector3.UP, PI if weapon else 0.0)).scaled(Vector3.ONE * (0.8 if weapon else 1.0)), local_transform.origin)

func weapon_muzzle_world(weapon_id: String, fallback_pos: Vector2, fallback_dir: Vector2) -> Vector3:
	var base_id: String = UpgradeState.base_of(weapon_id)
	for part in parts.get_children():
		var mid: String = str(part.get_meta("module_id"))
		var m_base: String = UpgradeState.base_of(mid)
		if (mid == weapon_id or m_base == base_id) and "muzzle_marker" in part and is_instance_valid(part.muzzle_marker):
			if part.muzzle_marker.is_inside_tree():
				return part.muzzle_marker.global_position
	return Vector3(fallback_pos.x / 50.0 + fallback_dir.x * 0.40, 0.85, fallback_pos.y / 50.0 + fallback_dir.y * 0.40)

func trigger_weapon_fire(weapon_id: String, strength := 1.0) -> void:
	var base_id: String = UpgradeState.base_of(weapon_id)
	for part in parts.get_children():
		var mid: String = str(part.get_meta("module_id"))
		var m_base: String = UpgradeState.base_of(mid)
		if (mid == weapon_id or m_base == base_id) and part.has_method("trigger_fire"):
			part.trigger_fire(strength)
	if base_id in ["rocket", "turret", "plasma", "laser", "minigun", "autocannon", "railgun", "mortar"]:
		var body_impulse := 0.55 if base_id in ["rocket", "turret", "autocannon", "railgun", "mortar"] else (0.35 if base_id in ["plasma", "laser"] else 0.16)
		body_recoil = clampf(body_recoil + body_impulse * strength, 0.0, 1.0)

## The landing after a dash: down into the knees, then up again.
func land() -> void:
	squat = 1.0


## 0 to 1: the barrels glow while the weapons run hot.
func set_heat(value: float) -> void:
	value = snappedf(value, 0.05)
	if value == heat:
		return
	heat = value
	for node in parts.find_children("*", "MeshInstance3D", true, false):
		node.set_instance_shader_parameter("heat", heat)


func _process(delta: float) -> void:
	clock += delta
	squat = move_toward(squat, 0.0, delta * 3.6)
	var speed := global_position.distance_to(last_position) / maxf(delta, 0.001)
	last_position = global_position
	motion = move_toward(motion, clampf(speed / 1.5, 0.0, 1.0), delta * 5.0)
	if get_parent() is ScrapWorld3D:
		var game = get_parent().game
		if game and game.mode == "playing":
			if game.fire_clock > previous_fire_clock + 0.04 and state and not state.levels.is_empty():
				recoil = 1.0
			previous_fire_clock = game.fire_clock
	var dashing := false
	if get_parent() is ScrapWorld3D and get_parent().game:
		dashing = get_parent().game.mode == "playing" and get_parent().game.dash.active()
	dash_lean = move_toward(dash_lean, 1.0 if dashing else 0.0, delta * (14.0 if dashing else 5.0))
	recoil = move_toward(recoil, 0.0, delta * 6.0)
	var desired_aim := 0.0
	if get_parent() is ScrapWorld3D:
		var game = get_parent().game
		if game and game.mode == "playing":
			var move_dir: Vector2 = game.move_dir if "move_dir" in game else Vector2.ZERO
			var has_move := move_dir.length_squared() > 0.01
			var has_target: bool = not game.enemies.is_empty()
			var target_yaw := rotation.y
			if has_target:
				var nearest: Dictionary = game.enemies[0]
				for enemy in game.enemies:
					if game.player.distance_squared_to(enemy.pos) < game.player.distance_squared_to(nearest.pos):
						nearest = enemy
				var to_target: Vector2 = nearest.pos - game.player
				if to_target.length_squared() > 0.0001:
					target_yaw = atan2(to_target.x, to_target.y)
				else:
					has_target = false
			var desired_body_yaw := rotation.y
			if has_move:
				var move_yaw := atan2(move_dir.x, move_dir.y)
				if has_target:
					var diff := wrapf(target_yaw - move_yaw, -PI, PI)
					desired_body_yaw = move_yaw if absf(diff) <= MAX_TORSO_TWIST else wrapf(target_yaw - signf(diff) * MAX_TORSO_TWIST, -PI, PI)
				else:
					desired_body_yaw = move_yaw
			elif has_target:
				var diff := wrapf(target_yaw - rotation.y, -PI, PI)
				if absf(diff) > MAX_TORSO_TWIST:
					desired_body_yaw = wrapf(target_yaw - signf(diff) * MAX_TORSO_TWIST, -PI, PI)
			rotation.y = lerp_angle(rotation.y, desired_body_yaw, minf(1.0, delta * 8.0))
			if has_target:
				desired_aim = clampf(wrapf(target_yaw - rotation.y, -PI, PI), -MAX_TORSO_TWIST, MAX_TORSO_TWIST)
	last_facing_y = rotation.y
	aim_yaw = lerpf(aim_yaw, desired_aim, minf(1.0, delta * 10.0))
	body_recoil_vel += (-body_recoil * 90.0 - body_recoil_vel * 14.0) * delta
	body_recoil = clampf(body_recoil + body_recoil_vel * delta, -0.2, 1.0)
	if animation.is_playing():
		var stride := sin(clock * 7.0) * motion
		var crouch := sin(squat * PI * 0.75)
		var lean := motion * 0.05 - body_recoil * 0.09 + dash_lean * 0.30 + crouch * 0.22
		var sway := sin(clock * 3.5) * motion * 0.035
		if get_parent() is ScrapWorld3D and motion > 0.25:
			var game = get_parent().game
			if game and game.mode == "playing":
				var step_half := int(floor(clock * 7.0 / PI))
				if step_half != last_step_half:
					last_step_half = step_half
					var am := get_node_or_null("/root/AudioManager")
					if am: am.play(&"mech_step", game.player)
		if not chassis.is_empty():
			(chassis["thigh_l"] as Node3D).basis = Basis(Vector3.UP, -aim_yaw) * Basis(Vector3.RIGHT, stride * 0.32 - crouch * 0.5)
			(chassis["thigh_r"] as Node3D).basis = Basis(Vector3.UP, -aim_yaw) * Basis(Vector3.RIGHT, -stride * 0.32 - crouch * 0.5)
			(chassis["shin_l"] as Node3D).rotation.x = maxf(0.0, -stride) * 0.25 + crouch * 0.85
			(chassis["shin_r"] as Node3D).rotation.x = maxf(0.0, stride) * 0.25 + crouch * 0.85
			(chassis["upper_arm_l"] as Node3D).rotation.x = -stride * 0.12 - recoil * 0.13
			(chassis["upper_arm_r"] as Node3D).rotation.x = stride * 0.12 - recoil * 0.13
			(chassis["torso"] as Node3D).rotation = Vector3(lean, aim_yaw, sway)
		model.position.x = sin(clock * 3.5) * motion * 0.03
		model.position.y = absf(sin(clock * 7.0)) * motion * 0.025 + sin(clock * 1.8) * 0.006 - absf(body_recoil) * 0.032 - crouch * 0.17
		model.position.z = -body_recoil * 0.05
	for part in parts.get_children():
		if "move_intensity" in part:
			part.move_intensity = motion
	refresh()
	update_parts()
