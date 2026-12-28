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
## Weapon -> number of its paint, see WeaponMastery.
var paints := {}
var painted := {}
## The mech stands taller in the arena than in the hangar.
var size := 1.0
var sockets: Dictionary = {}
var parts: Node3D
var animation: AnimationPlayer
var clock := 0.0
var model: Node3D
var chassis: Dictionary = {}
const MAX_TORSO_TWIST := deg_to_rad(100.0)

## The legs turn towards the walk within this many radians per second squared.
const BODY_TURN := 9.0
const TORSO_TURN := 15.0
## Beyond this twist the mech walks backwards instead of turning its waist further.
const BACKWARDS_FROM := deg_to_rad(105.0)
const FORWARDS_FROM := deg_to_rad(75.0)
## Steps in radians per metre walked, and the most per second.
const STEP_RATE := 3.92
const STEP_RATE_MAX := 14.0
## Longest way a foot can stand behind and ahead of the hip together, in metres of the model.
const REACH_MAX := 0.80
## The foot rolls: it lands on the heel and leaves on the toes. Metres from the ankle, radians.
const HEEL := -0.13
const TOE := 0.17
const HEEL_FIRST := -0.24
const TOE_OFF := 0.52
## How each body goes down: metres the torso drops, how far it tips forwards and to the side.
const FALLS := {
	"colossus": [0.44, 0.30, 0.13], "vanguard": [0.56, -0.62, 0.20], "assault": [0.46, 0.16, 0.10],
	"bastion_mech": [0.54, 0.52, 0.22], "artillery": [0.52, 0.40, -0.16],
}
## Below this share of its hull the mech starts to limp. At a quarter it is a wreck on legs.
const LIMPS_BELOW := 0.62
## How hard a shot throws the mech back, and how far to the side of the weapon it twists.
const KICK := {
	"minigun": 5.0, "drone": 3.0, "laser": 9.0, "plasma": 13.0, "flamethrower": 2.0, "swarm": 9.0,
	"rocket": 17.0, "turret": 11.0, "autocannon": 19.0, "railgun": 27.0, "mortar": 21.0, "tesla": 4.0, "cryo": 1.5, "disc": 12.0,
}

## How far a weapon swings away from its rest towards the target, and how quickly.
const GUN_TURN := deg_to_rad(42.0)
const GUN_SPEED := 13.0
## Metres a weapon slides back in its mount, and radians it kicks up.
const GUN_KICK := {
	"minigun": [0.05, 0.03], "laser": [0.09, 0.05], "plasma": [0.13, 0.10], "flamethrower": [0.02, 0.0], "rocket": [0.13, 0.16],
	"swarm": [0.08, 0.10], "turret": [0.15, 0.07], "autocannon": [0.19, 0.13], "railgun": [0.24, 0.17], "mortar": [0.05, 0.0],
	"cryo": [0.02, 0.0], "disc": [0.14, 0.08],
}
## Weapons that point at the target. The mortar fires over everything, the drones fly by themselves.
const AIMING := ["minigun", "laser", "flamethrower", "plasma", "rocket", "turret", "swarm", "autocannon", "railgun", "cryo", "disc"]

## What the guns point at, in the world.
var aim_point := Vector3.INF
## Guns that are part of the body: the legendary mechs carry them on the shoulders.
var built_in := {}
var extras: Array[Node3D] = []
## Parts from the kit in the hangar: place -> id, see MechParts.
var kit := MechKit3D.new()
var last_position := Vector3.ZERO
var velocity := Vector3.ZERO
var tilt := Vector3.ZERO
var tilt_speed := Vector3.ZERO
var motion := 0.0
var gait := 0.0
var backwards := false
## Place of each foot in its cycle: below 0.5 it stands, above it swings.
var planted := [0.0, 0.5]
var footfall := 0.0
var sag := 0.0
var sag_vel := 0.0
## 0 healthy, 1 about to fall apart.
var wounded := 0.0
var shown_damage := -1.0
var wreckage: MechDamage
## 0 stands, 1 lies on its knees as a burning wreck.
var fallen := 0.0
var fallen_vel := 0.0
var destroyed := false
var sole := 0.14
var dash_lean := 0.0
## Thrown back by shots: 0 at rest, about 1 after the heaviest gun.
var body_recoil := 0.0
var body_recoil_vel := 0.0
var twist := 0.0
var twist_vel := 0.0
var body_turn := 0.0
var torso_turn := 0.0
var aim_yaw := 0.0
var hips := {}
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
	body_material = ComicLook.shader_material("sculpt_mech")
	scale = Vector3.ONE * size * ChassisCatalog.factor(chassis_id, "size")
	_build_chassis("colossus")
	set_skin(load("res://data/skins/standard.tres"))
	set_robot_layer(self)

## Weapons with a model that is enlarged so it reads from the game camera.
const BIG_WEAPONS := ["minigun", "laser", "flamethrower", "plasma", "rocket", "turret", "swarm", "hive_drone", "autocannon", "railgun", "mortar", "cryo", "disc"]
const PARTS := ["torso", "head", "shoulder_l", "shoulder_r", "upper_arm_l", "upper_arm_r", "forearm_l", "forearm_r", "thigh_l", "thigh_r", "shin_l", "shin_r", "foot_l", "foot_r"]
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
	built_in.clear()
	model = ComicLook.sculpt_scene("mech_" + id)
	ComicLook.sculpt_mech(body_material, "mech_" + id)
	add_child(model)
	for part_name: String in PARTS:
		var node := model.find_child(part_name, true, false) as MeshInstance3D
		node.material_override = body_material
		chassis[part_name] = node
	for point: String in ["right", "left"]:
		var gun := model.find_child("gun_" + point[0], true, false) as MeshInstance3D
		if gun:
			gun.material_override = body_material
			built_in[point] = {"node": gun, "rest": gun.position, "kick": 0.0, "muzzle": Vector3(0, gun.get_aabb().get_center().y, gun.get_aabb().end.z)}
	for entry: Array in SOCKETS:
		sockets[entry[0]] = make_marker(chassis[entry[1]], entry[0], ChassisCatalog.socket(id, entry[0], entry[2]))
	for part_name in ["torso", "thigh_l", "thigh_r", "shin_l", "shin_r", "foot_l", "foot_r"]:
		hips[part_name] = chassis[part_name].position
	sole = -(chassis["foot_l"] as MeshInstance3D).mesh.get_aabb().position.y
	_wear_livery()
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
	_wear_livery()
	gear = ComicLook.gear(skin)
	evolved_gear = ComicLook.gear(skin, true)
	painted.clear()
	signature = ""


func set_paints(wanted: Dictionary) -> void:
	if wanted != paints:
		paints = wanted
		signature = ""


## Materials of a module: the colours of the mech, or the paint the weapon has earned.
func gear_of(id: String) -> Dictionary:
	var evolved := UpgradeState.EVOLUTIONS.has(id)
	var number := int(paints.get(UpgradeState.EVOLUTIONS[id]["weapon"] if evolved else id, 0))
	if number == 0:
		return evolved_gear if evolved else gear
	var key := number * 2 + int(evolved)
	if not painted.has(key):
		painted[key] = WeaponMastery.gear(skin, evolved, number)
	return painted[key]

## Paint and what hangs on it. Mechs from the map keep the paint they were found in.
func _wear_livery() -> void:
	var look: Resource = skin
	if ChassisCatalog.get_def(chassis_id).has("skin"):
		look = load("res://data/skins/%s.tres" % ChassisCatalog.get_def(chassis_id).skin)
	if look:
		ComicLook.apply_skin(body_material, look)
	for node in extras:
		if is_instance_valid(node):
			node.queue_free()
	extras = MechLivery.dress(chassis, chassis_id, look)
	for node in extras:
		set_robot_layer(node)
	kit.build(self)


## Muzzle of a gun that belongs to the body, in the world. It slides back with every call.
func own_weapon(point: String) -> Vector3:
	if not built_in.has(point):
		return global_position + Vector3(0, 1.4, 0)
	built_in[point].kick = 1.0
	return (built_in[point].node as Node3D).global_transform * (built_in[point].muzzle as Vector3)


func _aim_built_in(delta: float) -> void:
	for gun: Dictionary in built_in.values():
		var node: Node3D = gun.node
		var pitch := 0.0
		if aim_point.is_finite():
			var way := (node.get_parent() as Node3D).global_transform.affine_inverse() * aim_point - gun.rest as Vector3
			pitch = clampf(-atan2(way.y, Vector2(way.x, way.z).length()), -0.35, 0.55)
		node.rotation.x = lerpf(node.rotation.x, pitch, 1.0 - exp(-9.0 * delta))
		gun.kick = move_toward(gun.kick, 0.0, delta * 5.0)
		node.position = gun.rest - Vector3(0, 0, 0.09 * gun.kick * gun.kick)


func set_robot_layer(node: Node) -> void:
	if node is GeometryInstance3D:
		node.layers = 2
	for child in node.get_children(): set_robot_layer(child)

func set_chassis(id: String) -> void:
	if not ChassisCatalog.is_mech(id):
		id = "colossus"
	if chassis_id == id:
		return
	chassis_id = id
	scale = Vector3.ONE * size * ChassisCatalog.factor(id, "size")
	_build_chassis(id)
	signature = ""
	refresh()


## Bolts other parts on.
func set_kit(fitted: Dictionary) -> void:
	var next := fitted.duplicate()
	if next.hash() == kit.fitted.hash():
		return
	kit.fitted = next
	kit.build(self)


func refresh() -> void:
	if not state or not is_instance_valid(parts): return
	var next := chassis_id + "|" + str(state.levels)
	if next == signature: return
	signature = next
	heat = 0.0
	shown_damage = -1.0
	for child in parts.get_children():
		parts.remove_child(child)
		child.queue_free()
	for id in definitions:
		var definition: UpgradeDefinition = definitions[id]
		var level := state.level(id)
		if level == 0 or not definition.visual_script or not sockets.has(definition.socket): continue
		var materials := gear_of(id)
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
		if fallen > 0.01 and sock_name in ["left_arm", "right_arm"]:
			# The hand lets go: the gun lies next to the wreck.
			var side := 1.0 if sock_name == "left_arm" else -1.0
			var lying := Transform3D((Basis(Vector3.UP, side * 0.85) * Basis(Vector3.BACK, side * 1.1)).scaled(part.scale), Vector3(side * 0.95, 0.16, 0.62))
			part.transform = part.transform.interpolate_with(lying, minf(fallen, 1.0))
			continue
		_aim_part(part, UpgradeState.base_of(mod_id))


## Each weapon swings in its mount until the barrel points at the target, and slides back when it fires.
func _aim_part(part: Node3D, base_id: String) -> void:
	if base_id in AIMING:
		var ahead := -part.basis.z.normalized()
		var wanted := Quaternion.IDENTITY
		if aim_point.is_finite():
			var way := (aim_point - part.global_position) * global_basis.orthonormalized()
			if way.length_squared() > 0.01 and way.normalized().dot(ahead) > -0.95:
				wanted = Quaternion(ahead, way.normalized())
				var angle := wanted.get_angle()
				if angle > GUN_TURN:
					wanted = Quaternion.IDENTITY.slerp(wanted, GUN_TURN / angle)
		var held: Quaternion = part.get_meta("aim", Quaternion.IDENTITY)
		held = held.slerp(wanted, 1.0 - exp(-GUN_SPEED * get_process_delta_time())).normalized()
		part.set_meta("aim", held)
		part.basis = Basis(held) * part.basis
	if GUN_KICK.has(base_id) and part.fire_recoil > 0.0:
		# Back at once, forward again slowly.
		var push: float = part.fire_recoil * part.fire_recoil
		part.position += part.basis.z.normalized() * float(GUN_KICK[base_id][0]) * push
		part.basis = Basis(part.basis.x.normalized(), float(GUN_KICK[base_id][1]) * push) * part.basis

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
	kick(KICK.get(base_id, 0.0) * strength, _side(base_id))


## Throws the upper body back. `side` is the shoulder it sits on: that one is pushed furthest.
func kick(strength: float, side := 0.0) -> void:
	body_recoil_vel += strength
	twist_vel += strength * side


func _side(base_id: String) -> float:
	for part in parts.get_children():
		if UpgradeState.base_of(str(part.get_meta("module_id"))) == base_id:
			return signf(snappedf(part.position.x, 0.2))
	return 0.0


## Forgets all movement, for a new run.
func rest() -> void:
	rotation.y = 0.0
	aim_yaw = 0.0
	torso_turn = 0.0
	body_turn = 0.0
	velocity = Vector3.ZERO
	tilt = Vector3.ZERO
	tilt_speed = Vector3.ZERO
	body_recoil = 0.0
	body_recoil_vel = 0.0
	twist = 0.0
	twist_vel = 0.0
	backwards = false
	wounded = 0.0
	shown_damage = -1.0
	sag = 0.0
	sag_vel = 0.0
	destroyed = false
	fallen = 0.0
	fallen_vel = 0.0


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
	var game = get_parent().game if get_parent() is ScrapWorld3D else null
	if game and (game.mode != "playing" or destroyed):
		game = null
	var step := global_position - last_position
	last_position = global_position
	if step.length() < 3.0 and delta > 0.0:
		var before := velocity
		velocity = velocity.lerp(step / delta, 1.0 - exp(-18.0 * delta))
		# Leans into the way it speeds up and against the way it brakes.
		var push := (velocity - before) / delta
		var lean := (velocity * 0.012 + push * 0.006).limit_length(0.2)
		var tilted := Springs.damp(tilt, tilt_speed, lean, 11.0, delta)
		tilt = tilted[0]
		tilt_speed = tilted[1]
	var dashing: bool = game != null and game.dash.active()
	dash_lean = lerpf(dash_lean, 1.0 if dashing else 0.0, 1.0 - exp(-(22.0 if dashing else 7.0) * delta))
	var speed := velocity.length()
	motion = lerpf(motion, 0.0 if dashing else clampf(speed / 2.0, 0.0, 1.0), 1.0 - exp(-11.0 * delta))
	aim_point = Vector3.INF
	var hull: float = clampf(game.hp / maxf(game.max_hp(), 1.0), 0.0, 1.0) if game else 1.0
	if destroyed:
		hull = 0.0
	var falling := Springs.bounce(fallen, fallen_vel, 7.5, 0.62, delta, 1.0 if destroyed else 0.0)
	fallen = maxf(falling[0], 0.0)
	fallen_vel = falling[1]
	wounded = lerpf(wounded, clampf((LIMPS_BELOW - hull) / (LIMPS_BELOW - 0.2), 0.0, 1.0), 1.0 - exp(-4.0 * delta))
	if game or wounded > 0.0:
		_show_damage(1.0 - hull, delta)
	if game:
		_turn(game, delta)
	else:
		aim_yaw = lerpf(aim_yaw, 0.0, 1.0 - exp(-10.0 * delta))
	var thrown := Springs.bounce(body_recoil, body_recoil_vel, 17.0, 0.5, delta)
	body_recoil = clampf(thrown[0], -0.5, 1.3)
	body_recoil_vel = thrown[1]
	var twisted := Springs.bounce(twist, twist_vel, 15.0, 0.42, delta)
	twist = clampf(twisted[0], -1.2, 1.2)
	twist_vel = twisted[1]
	if animation.is_playing() or fallen > 0.0005:
		_pose(game, speed, delta)
	_aim_built_in(delta)
	for part in parts.get_children():
		if "move_intensity" in part:
			part.move_intensity = motion
	kit.update(self, get_parent().game.works.turn if get_parent() is ScrapWorld3D else clock * 1.7)
	refresh()
	update_parts()


## Dents, soot and torn paint grow with the damage. Smoke and flames come on top.
func _show_damage(damage: float, delta: float) -> void:
	var next := snappedf(damage, 0.04)
	if next != shown_damage:
		shown_damage = next
		for mesh: MeshInstance3D in chassis.values() + built_in.values().map(func(gun): return gun.node) + extras:
			mesh.set_instance_shader_parameter("damage", next)
		for node in parts.find_children("*", "MeshInstance3D", true, false):
			node.set_instance_shader_parameter("damage", next * 0.8)
	if wreckage == null:
		if damage < MechDamage.SPARKS_FROM or ComicLook.lite():
			return
		wreckage = MechDamage.new()
		add_child(wreckage)
	wreckage.update(damage, chassis, sockets["left_arm"], delta)


## Legs follow the walk, the waist follows the target. Both speed up and brake.
func _turn(game, delta: float) -> void:
	var walking: bool = game.move_dir.length_squared() > 0.01
	var target := EnemyTraits.pick_target(game) if not game.enemies.is_empty() else {}
	var aim := rotation.y
	if not target.is_empty():
		var way: Vector2 = target.pos - game.player
		aim = atan2(way.x, way.y) if way.length_squared() > 1.0 else rotation.y + aim_yaw
		aim_point = Vector3(target.pos.x / 50.0, WeaponLogic.target_height(target), target.pos.y / 50.0)
	elif walking:
		aim = atan2(game.move_dir.x, game.move_dir.y)
	var body := rotation.y
	if walking:
		body = atan2(game.move_dir.x, game.move_dir.y)
		var off := absf(wrapf(aim - body, -PI, PI))
		backwards = off > (FORWARDS_FROM if backwards else BACKWARDS_FROM)
		if backwards:
			body += PI
	elif absf(wrapf(aim - body, -PI, PI)) > deg_to_rad(65.0) or absf(body_turn) > 0.3:
		# Standing, it only shifts its feet when the waist is twisted far.
		body = aim
	var before := rotation.y
	var legs := Springs.damp_angle(rotation.y, body_turn, body, BODY_TURN, delta)
	rotation.y = legs[0]
	body_turn = legs[1]
	# The legs turn below the waist, which stays on the target. It swings through the front, never
	# through the back.
	aim_yaw = clampf(aim_yaw - wrapf(rotation.y - before, -PI, PI), -MAX_TORSO_TWIST, MAX_TORSO_TWIST)
	var goal := clampf(wrapf(aim - rotation.y, -PI, PI), -MAX_TORSO_TWIST, MAX_TORSO_TWIST)
	var waist := Springs.damp(aim_yaw, torso_turn, goal, TORSO_TURN, delta)
	aim_yaw = waist[0]
	torso_turn = waist[1]


## The walk: each foot stands still on the ground for half a cycle while the body moves over it, then
## swings to the next place. Knees and hips follow the feet, so nothing slides, in any direction.
func _pose(game, speed: float, delta: float) -> void:
	if chassis.is_empty():
		return
	var grown := global_basis.get_scale().x
	var ground := velocity * global_basis.orthonormalized() / grown
	ground.y = 0.0
	var rate := minf(speed * STEP_RATE / grown, STEP_RATE_MAX)
	# A turn on the spot needs small steps, too.
	var shuffle := clampf(absf(body_turn) * 0.35 - 0.1, 0.0, 0.5) * (1.0 - motion)
	rate = maxf(rate * motion, shuffle * 14.0)
	gait = fmod(gait + rate * delta, TAU)
	var stride := maxf(motion, shuffle) * (0.3 if not kit.legs.is_empty() or kit.fitted.get("legs", "") == "track" else 1.0)
	# What a foot covers while it stands.
	var reach := ground * (PI / maxf(rate, 0.5)) if motion > 0.02 else Vector3.ZERO
	reach = reach.limit_length(REACH_MAX) * motion
	var limp := wounded * stride

	footfall -= delta
	for i in 2:
		var at := fposmod(gait / TAU + 0.5 * i, 1.0)
		if at < planted[i] and stride > 0.3:
			_step(game, i)
		planted[i] = at

	var hurt := Springs.bounce(sag, sag_vel, 15.0, 0.55, delta)
	sag = hurt[0]
	sag_vel = hurt[1]
	var crouch := sin(squat * PI * 0.75)
	var alive := 1.0 - minf(fallen, 1.0)
	# The body is lowest when a foot takes the weight and rises over the standing leg.
	var beat := cos(gait * 2.0 - 0.7)
	var lowered := 0.065 * stride + beat * 0.028 * stride + crouch * 0.20 + maxf(body_recoil, 0.0) * 0.05 + sag + wounded * 0.045
	var shift := -cos(gait) * 0.045 * stride * signf(hips["thigh_l"].x)
	# The bad leg is the left one: the body drops onto it and jerks up again.
	lowered += limp * 0.075 * maxf(sin(gait), 0.0)
	lowered -= sin(clock * 1.8) * 0.006 * alive
	var fall: Array = FALLS.get(chassis_id, FALLS.colossus)
	lowered += fallen * float(fall[0])

	var local_tilt := tilt * global_basis.orthonormalized()
	var ache := wounded * (0.10 + 0.02 * sin(clock * 2.3))
	var sway := sin(clock * 2.9) * sin(clock * 1.3) * wounded * 0.022 * alive
	var lean := Basis.from_euler(Vector3(
		local_tilt.z + dash_lean * 0.24 + crouch * 0.22 + ache * alive + beat * 0.018 * stride + fallen * fall[1],
		0.0,
		-local_tilt.x + shift * 0.9 + limp * 0.11 * sin(gait) * signf(hips["thigh_l"].x) + sway + fallen * fall[2] * signf(hips["thigh_l"].x)))
	var turn := aim_yaw + twist * 0.13 - sin(gait) * 0.07 * stride
	var waist := lean * Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, -body_recoil * 0.17)
	var back := Basis(Vector3.UP, aim_yaw) * Vector3(0, 0, -body_recoil * 0.09)
	var middle: Vector3 = hips["torso"] + back + Vector3(shift, -lowered, 0)
	var torso: Node3D = chassis["torso"]
	torso.transform = Transform3D(waist, middle)
	var undo := torso.transform.affine_inverse()

	for i in 2:
		var side: String = ["l", "r"][i]
		var thigh: Node3D = chassis["thigh_" + side]
		var shin: Node3D = chassis["shin_" + side]
		var hip: Vector3 = hips["torso"] + hips["thigh_" + side] + Vector3(shift, -lowered, 0) + back * 0.5
		var knee_rest: Vector3 = hips["shin_" + side]
		var ankle_rest: Vector3 = hips["foot_" + side]
		# The spot below the ankle.
		var spot := Vector3(hips["thigh_" + side].x + knee_rest.x + ankle_rest.x, 0.0, knee_rest.z + ankle_rest.z)
		var at: float = planted[i]
		var roll := 0.0
		if at < 0.5:
			var stand := at * 2.0
			spot += reach * (0.5 - stand)
			roll = HEEL_FIRST * (1.0 - smoothstep(0.0, 0.16, stand)) + TOE_OFF * smoothstep(0.62, 1.0, stand)
		else:
			var swing := at * 2.0 - 1.0
			spot += reach * (swing * swing * (3.0 - 2.0 * swing) - 0.5)
			roll = lerpf(TOE_OFF, HEEL_FIRST, smoothstep(0.05, 0.75, swing))
			# A bad leg is dragged more than lifted.
			spot.y = sin(swing * PI) * stride * (0.13 if i else lerpf(0.13, 0.03, wounded))
		# Sideways there is no heel and no toe, backwards the toes land first.
		roll *= clampf(ground.z / maxf(ground.length(), 0.1), -0.7, 1.0) * stride
		if fallen > 0.001:
			spot = spot.lerp(Vector3(spot.x * 1.25, 0.02 if i == 0 else 0.0, -0.42 if i == 0 else 0.26), minf(fallen, 1.0))
			roll = lerpf(roll, 1.05 if i == 0 else 0.0, minf(fallen, 1.0))
		var edge := Vector3(0, -sole, TOE if roll > 0.0 else HEEL)
		var ankle := spot + Vector3(0, sole, 0) + edge - Basis(Vector3.RIGHT, roll) * edge
		_bend_leg(thigh, shin, chassis["foot_" + side], hip, ankle, roll, undo, knee_rest, ankle_rest)

	for side in ["l", "r"]:
		var way := 1.0 if side == "l" else -1.0
		var arm: Node3D = chassis["upper_arm_" + side]
		# Arms swing against the legs. A badly hurt mech lets one hang.
		arm.rotation.x = way * sin(gait) * 0.17 * stride - maxf(body_recoil, 0.0) * 0.16 + (ache * 1.4 if side == "l" else 0.0) - fallen * 0.42
		arm.rotation.z = -way * (0.03 * stride + sag * 0.3)
	# The head keeps its eyes on the target while the body works below it.
	(chassis["head"] as Node3D).rotation = Vector3(body_recoil * 0.12 - (local_tilt.z + beat * 0.018 * stride) * 0.6, 0.0, (local_tilt.x - shift * 0.9) * 0.5)
	(chassis["head"] as Node3D).rotation.x += fallen * 0.34
	model.position = Vector3.ZERO


## A foot meets the ground: the whole machine sinks into it for a moment.
func _step(game, foot: int) -> void:
	sag_vel += 0.32 + (wounded * 0.35 if foot == 0 else 0.0)
	if game == null or footfall > 0.0:
		return
	footfall = 0.16
	var am := get_node_or_null("/root/AudioManager")
	if am: am.play(&"mech_step", game.player)
	var world: ScrapWorld3D = get_parent()
	if is_instance_valid(world.effects_3d):
		var at := global_transform * Vector3(hips["thigh_l"].x * (1.0 if foot == 0 else -1.0), 0.0, 0.1)
		world.effects_3d.step_dust(at + velocity * 0.12)


## Two bones from the hip to the ankle, the knee always points ahead. The foot keeps its own angle
## to the ground. `undo` leads from the model into the torso.
func _bend_leg(thigh: Node3D, shin: Node3D, foot: Node3D, hip: Vector3, ankle: Vector3, roll: float, undo: Transform3D, knee_rest: Vector3, ankle_rest: Vector3) -> void:
	var way := ankle - hip
	var aside := atan2(way.x - knee_rest.x - ankle_rest.x, -way.y)
	var flat := Basis(Vector3.BACK, -aside) * way
	var upper := Vector2(knee_rest.y, knee_rest.z)
	var lower := Vector2(ankle_rest.y, ankle_rest.z)
	var a := upper.length()
	var b := lower.length()
	var to := Vector2(flat.y, flat.z)
	var far := clampf(to.length(), absf(a - b) + 0.02, a + b - 0.002)
	to = to.normalized() * far
	# Angles run from straight down (y < 0) towards the front (z > 0).
	var inner := acos(clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0))
	var knee_at := atan2(to.y, -to.x) + inner
	var knee := Vector2(-cos(knee_at), sin(knee_at)) * a
	var bend := knee_at - atan2(upper.y, -upper.x)
	var rest := to - knee
	var below := atan2(rest.y, -rest.x) - atan2(lower.y, -lower.x)
	var leg := Basis(Vector3.BACK, aside) * Basis(Vector3.RIGHT, -bend)
	thigh.transform = undo * Transform3D(leg, hip)
	shin.rotation = Vector3(-(below - bend), 0.0, 0.0)
	foot.basis = (leg * shin.basis).inverse() * Basis(Vector3.RIGHT, roll)
