extends Node3D
class_name Pilot3D
## The pilot on foot: a skinned figure that runs with planted feet, keeps the gun on the target with
## both hands and somersaults out of the burning mech. All bones are placed by hand, see _pose().

const BODY_TURN := 13.0
const TORSO_TURN := 18.0
const MAX_TWIST := deg_to_rad(80.0)
const BACKWARDS_FROM := deg_to_rad(110.0)
const FORWARDS_FROM := deg_to_rad(80.0)
const HIPS := 0.935
## Metres a foot covers on the ground at a full run, and the share of a cycle it stands.
const STRIDE := 1.02
const LEAP_HEIGHT := 2.6
## Below this share of health the pilot bends and drags a leg.
const HURTS_BELOW := 0.62
## The way the feet point when it is over: to the front left, so the camera sees the whole figure.
const FALLEN_YAW := -0.95
## Where the helmet sits under the left arm, seen from the hips, and the way it looks.
const CARRIED := Vector3(0.305, 0.165, 0.085)
const CARRIED_TURN := Vector3(-0.10, 0.55, -0.12)
## The place on the helmet where the hand holds it.
const HOLD := Vector3(0.045, -0.150, 0.085)
## Dressings: bone, place along it, radius, width, health from which the pilot wears them.
const DRESSINGS := [["upper_arm_r", 0.52, 0.072, 0.115, 0.52], ["thigh_l", 0.42, 0.102, 0.135, 0.40], ["forearm_l", 0.45, 0.054, 0.090, 0.28]]

## Grip in front of the chest in metres (x to the left), foregrip and muzzle seen from the grip.
const GUNS := {
	"carbine": {"grip": Vector3(-0.120, 1.255, 0.285), "fore": Vector3(0.0, 0.075, 0.300), "muzzle": Vector3(0, 0.135, 0.66), "back": 0.05},
	"smg": {"grip": Vector3(-0.100, 1.265, 0.330), "fore": Vector3(0.0, 0.030, 0.190), "muzzle": Vector3(0, 0.120, 0.39), "back": 0.03},
	"sniper": {"grip": Vector3(-0.120, 1.270, 0.265), "fore": Vector3(0.0, 0.080, 0.310), "muzzle": Vector3(0, 0.140, 0.97), "back": 0.10},
	"shotgun": {"grip": Vector3(-0.110, 1.235, 0.260), "fore": Vector3(0.0, 0.050, 0.330), "muzzle": Vector3(0, 0.110, 0.68), "back": 0.09},
	"arc_pistol": {"grip": Vector3(-0.045, 1.330, 0.450), "fore": Vector3(0.015, -0.020, 0.020), "muzzle": Vector3(0, 0.095, 0.33), "back": 0.05},
	"launcher": {"grip": Vector3(-0.205, 1.330, 0.235), "fore": Vector3(0.0, 0.010, 0.230), "muzzle": Vector3(0, 0.215, 0.67), "back": 0.12},
}

var state: UpgradeState
var definitions := {}
var size := 1.0
var look := ""
var model: Node3D
var skeleton: Skeleton3D
var body_mesh: MeshInstance3D
var face: MeshInstance3D
## The helmet in use: worn, or taken off. Her ponytail comes out of the worn one and stays behind.
var helmet: MeshInstance3D
var worn: MeshInstance3D
var bare: MeshInstance3D
var guns := {}
var held := ""
var material: ShaderMaterial
## Bone index and rest place by name.
var bones := {}
var rest_at := {}
var posed := {}
## The hangar shows the face, the arena the helmet.
var helmeted := true
## Seconds the figure stands still for the camera instead of following the game.
var showing := false
var veiled := false
const VEIL := """shader_type spatial;
render_mode unshaded, blend_mix, shadows_disabled;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.4);
	float wave = 0.5 + 0.5 * sin(FRAGCOORD.y * 0.35 - TIME * 14.0);
	ALBEDO = mix(vec3(0.05, 0.30, 0.36), vec3(0.25, 0.95, 1.0), rim * 0.8 + wave * 0.2);
	ALPHA = 0.72 + 0.2 * rim;
}
"""

var clock := 0.0
var velocity := Vector3.ZERO
var last_position := Vector3.ZERO
var tilt := Vector3.ZERO
var tilt_speed := Vector3.ZERO
var gait := 0.0
var run := 0.0
var body_turn := 0.0
var aim_yaw := 0.0
var torso_turn := 0.0
var aim_point := Vector3.INF
var aim_pitch := 0.0
var backwards := false
var recoil := 0.0
var recoil_vel := 0.0
var squat := 0.0
var cut := 0.0
var throw := 0.0
var swap := 0.0
var dive := 0.0
var step_side := 0
var gun_at := Transform3D.IDENTITY
## 1 unhurt, 0 out of strength.
var health := 1.0
var hurt := 0.0
var shown_damage := -1.0
var dressings: Array[MeshInstance3D] = []
## 0 stands, 1 leans against the rubble, helmet off.
var down := 0.0
var down_vel := 0.0
var rubble: Node3D
static var gauze: StandardMaterial3D
var blaze: Blaze3D


func dress(who: String, outfit: String) -> void:
	var next := who + "_" + outfit
	if next == look:
		return
	look = next
	held = ""
	if is_instance_valid(model):
		remove_child(model)
		model.queue_free()
	guns.clear()
	shown_damage = -1.0
	material = ComicLook.sculpt("pilot_" + next, {"stuff": 1})
	model = ComicLook.sculpt_scene("pilot_" + next, material)
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	bones.clear()
	for i in skeleton.get_bone_count():
		# The importer renames the bone that shares its name with the mesh of the head.
		var title := skeleton.get_bone_name(i).trim_suffix("_2")
		bones[title] = i
		rest_at[title] = skeleton.get_bone_global_rest(i).origin
	body_mesh = model.find_child("body", true, false)
	face = model.find_child("head", true, false)
	face.material_override = ComicLook.sculpt("pilot_" + next, {"stuff": 0})
	dressings.clear()
	for entry: Array in DRESSINGS:
		dressings.append(_dressing(entry[2], entry[3]))
	worn = _hat(who, outfit)
	bare = worn if who == "m" else _hat("m", outfit)
	helmet = worn
	for id: String in PilotCatalog.GUNS + ["knife", "grenade"]:
		guns[id] = _hang("gun_" + id, ComicLook.sculpt("gun_" + id))
		guns[id].visible = false
	scale = Vector3.ONE * size
	set_helmet(helmeted)
	_layers(self)
	_pose(0.0)


func _hat(who: String, outfit: String) -> MeshInstance3D:
	var hat := "helmet_%s_%s" % [who, outfit]
	return _hang(hat, ComicLook.sculpt(hat, {"stuff": 2, "lights": PilotCatalog.VISORS.get(outfit, Color(0, 0, 0, 0))}))


func _hang(asset: String, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var from := ComicLook.sculpt_scene(asset)
	node.mesh = (from.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	from.free()
	node.material_override = mat
	node.top_level = false
	model.add_child(node)
	return node


func _layers(node: Node) -> void:
	if node is GeometryInstance3D:
		node.layers = 2
	for child in node.get_children():
		_layers(child)


func set_helmet(on: bool) -> void:
	helmeted = on
	_swap_helmet(on)


## What is seen, without forgetting how the figure is dressed: rest() puts the helmet back on.
func _swap_helmet(on: bool) -> void:
	if is_instance_valid(helmet):
		helmet = worn if on else bare
		worn.visible = false
		bare.visible = false
		# In the hangar it is under the arm.
		helmet.visible = on or showing
		face.visible = not on


# -- what the weapons ask for -----------------------------------------------------------------------

func draw_gun(id: String) -> void:
	if held == id or not GUNS.has(id):
		return
	held = id
	swap = 1.0


func weapon_muzzle_world(id: String, fallback_pos: Vector2, fallback_dir: Vector2) -> Vector3:
	if GUNS.has(id):
		draw_gun(id)
		var tip := global_transform * (gun_at * (GUNS[id].muzzle as Vector3))
		if tip.distance_to(global_position) < 3.0:
			return tip
	return Vector3(fallback_pos.x / 50.0 + fallback_dir.x * 0.3, 0.8, fallback_pos.y / 50.0 + fallback_dir.y * 0.3)


func trigger_weapon_fire(id: String, strength := 1.0) -> void:
	kick({"carbine": 7.0, "smg": 4.5, "sniper": 24.0, "shotgun": 21.0, "arc_pistol": 9.0, "launcher": 19.0}.get(id, 0.0) * strength)


func kick(strength: float, _side := 0.0) -> void:
	recoil_vel += strength


func slash() -> void:
	cut = 1.0


func throw_something() -> void:
	throw = 1.0


func land() -> void:
	squat = 1.0


func set_heat(_value: float) -> void:
	pass


func show_damage(value: float) -> void:
	value = snappedf(value, 0.05)
	if value == shown_damage:
		return
	shown_damage = value
	for node: MeshInstance3D in [body_mesh, face]:
		node.set_instance_shader_parameter("damage", value)
	for hat: MeshInstance3D in [worn, bare]:
		hat.set_instance_shader_parameter("damage", value * 0.8)
	for i in dressings.size():
		dressings[i].visible = 1.0 - value < float(DRESSINGS[i][4])


## A strip of gauze around an arm or a leg.
func _dressing(radius: float, width: float) -> MeshInstance3D:
	if gauze == null:
		var image := Image.create_empty(32, 32, false, Image.FORMAT_RGB8)
		for y in 32:
			for x in 32:
				var turn := fposmod(y + x * 0.25, 8.0)
				var tone := 0.62 if turn < 1.0 else 0.86 + 0.08 * sin(x * 1.7 + y * 0.9)
				var stain := smoothstep(6.5, 3.5, Vector2(x - 13, (y - 17) * 1.3).length() + sin(x * 1.3) * 0.8)
				image.set_pixel(x, y, Color(tone, tone * 0.93, tone * 0.80).lerp(Color(0.44, 0.17, 0.12), stain * 0.85))
		gauze = StandardMaterial3D.new()
		gauze.albedo_texture = ImageTexture.create_from_image(image)
		gauze.uv1_scale = Vector3(2, 1, 1)
		gauze.roughness = 1.0
		gauze.metallic_specular = 0.1
	var tube := CylinderMesh.new()
	tube.top_radius = radius
	tube.bottom_radius = radius * 0.93
	tube.height = width
	tube.radial_segments = 14
	tube.rings = 1
	tube.cap_top = false
	tube.cap_bottom = false
	tube.material = gauze
	var node := MeshInstance3D.new()
	node.mesh = tube
	node.visible = false
	model.add_child(node)
	return node


func rest() -> void:
	velocity = Vector3.ZERO
	tilt = Vector3.ZERO
	tilt_speed = Vector3.ZERO
	recoil = 0.0
	recoil_vel = 0.0
	aim_yaw = 0.0
	torso_turn = 0.0
	body_turn = 0.0
	run = 0.0
	cut = 0.0
	throw = 0.0
	dive = 0.0
	health = 1.0
	hurt = 0.0
	down = 0.0
	down_vel = 0.0
	if is_instance_valid(rubble):
		rubble.visible = false
	set_helmet(helmeted)
	last_position = global_position


# -- movement ---------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if not is_instance_valid(model) or not visible:
		return
	clock += delta
	squat = move_toward(squat, 0.0, delta * 3.2)
	cut = move_toward(cut, 0.0, delta * 3.4)
	throw = move_toward(throw, 0.0, delta * 2.3)
	swap = move_toward(swap, 0.0, delta * 5.0)
	var game = get_parent().game if get_parent() is ScrapWorld3D else null
	var dying: bool = game != null and game.world_3d.pilot_fell()
	if game and (game.mode != "playing" or not game.pilot.on_foot()):
		game = null
	if game:
		health = clampf(game.hp / maxf(game.max_hp(), 1.0), 0.0, 1.0)
	elif dying:
		health = 0.0
	if not showing:
		hurt = lerpf(hurt, clampf((HURTS_BELOW - health) / (HURTS_BELOW - 0.15), 0.0, 1.0), 1.0 - exp(-4.0 * delta))
		show_damage(1.0 - health)
	if dying:
		var sinking := Springs.damp(down, down_vel, 1.0, 5.0, delta)
		down = sinking[0]
		down_vel = sinking[1]
		rotation.y = lerp_angle(rotation.y, FALLEN_YAW, 1.0 - exp(-5.0 * delta))
		aim_yaw = lerpf(aim_yaw, 0.0, 1.0 - exp(-6.0 * delta))
	var step := global_position - last_position
	last_position = global_position
	if step.length() < 3.0 and delta > 0.0:
		var before := velocity
		velocity = velocity.lerp(step / delta, 1.0 - exp(-20.0 * delta))
		var push := (velocity - before) / delta
		var swung := Springs.damp(tilt, tilt_speed, (velocity * 0.022 + push * 0.006).limit_length(0.24), 13.0, delta)
		tilt = swung[0]
		tilt_speed = swung[1]
	run = lerpf(run, clampf(velocity.length() / 3.0, 0.0, 1.0), 1.0 - exp(-14.0 * delta))
	if game and game.dash.active():
		dive = 1.0
	dive = move_toward(dive, 0.0, delta * 4.0)
	var thrown := Springs.bounce(recoil, recoil_vel, 19.0, 0.55, delta)
	recoil = clampf(thrown[0], -0.4, 1.4)
	recoil_vel = thrown[1]
	if game:
		_turn(game, delta)
	_pose(delta)


func _turn(game, delta: float) -> void:
	var walking: bool = game.move_dir.length_squared() > 0.01
	var target := EnemyTraits.pick_target(game) if not game.enemies.is_empty() else {}
	var aim := rotation.y + aim_yaw
	aim_point = Vector3.INF
	if game.pilot.leap > 0.0:
		var out: Vector2 = game.pilot.leap_to - game.pilot.leap_from
		rotation.y = atan2(out.x, out.y)
		aim_yaw = 0.0
		return
	if not target.is_empty():
		var way: Vector2 = target.pos - game.player
		if way.length_squared() > 1.0:
			aim = atan2(way.x, way.y)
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
	elif absf(wrapf(aim - body, -PI, PI)) > deg_to_rad(50.0) or absf(body_turn) > 0.4:
		body = aim
	var before := rotation.y
	var legs := Springs.damp_angle(rotation.y, body_turn, body, BODY_TURN, delta)
	rotation.y = legs[0]
	body_turn = legs[1]
	aim_yaw = clampf(aim_yaw - wrapf(rotation.y - before, -PI, PI), -MAX_TWIST, MAX_TWIST)
	var goal := clampf(wrapf(aim - rotation.y, -PI, PI), -MAX_TWIST, MAX_TWIST)
	var waist := Springs.damp(aim_yaw, torso_turn, goal, TORSO_TURN, delta)
	aim_yaw = waist[0]
	torso_turn = waist[1]
	var pitch := 0.0
	if aim_point.is_finite():
		var way := aim_point - global_position - Vector3(0, 1.35 * size, 0)
		pitch = clampf(atan2(way.y, Vector2(way.x, way.z).length()), -0.5, 0.35)
	aim_pitch = lerpf(aim_pitch, pitch, 1.0 - exp(-10.0 * delta))


# -- pose -------------------------------------------------------------------------------------------

func _off(child: String, parent: String) -> Vector3:
	return rest_at[child] - rest_at[parent]


func _put(bone: String, basis: Basis, at: Vector3) -> Transform3D:
	var pose := Transform3D(basis, at)
	posed[bone] = pose
	skeleton.set_bone_global_pose(bones[bone], pose)
	return pose


static func _frame(along: Vector3, side: Vector3) -> Basis:
	var x := along.normalized()
	var y := (side - x * side.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


## Two bones from `root` to `goal`; the joint between them points towards `pole`.
func _limb(upper: String, lower: String, tip: String, root_at: Vector3, goal: Vector3, pole: Vector3, rest_pole: Vector3) -> Vector3:
	var a := _off(lower, upper)
	var b := _off(tip, lower)
	var la := a.length()
	var lb := b.length()
	var way := goal - root_at
	var far := clampf(way.length(), absf(la - lb) + 0.02, la + lb - 0.003)
	way = way.normalized()
	var out := (pole - way * pole.dot(way)).normalized()
	var angle := acos(clampf((la * la + far * far - lb * lb) / (2.0 * la * far), -1.0, 1.0))
	var joint := root_at + (way * cos(angle) + out * sin(angle)) * la
	var end := root_at + way * far
	_put(upper, _frame(joint - root_at, out) * _frame(a, rest_pole).transposed(), root_at)
	_put(lower, _frame(end - joint, out) * _frame(b, rest_pole).transposed(), joint)
	return end


func _pose(delta: float) -> void:
	var game = get_parent().game if get_parent() is ScrapWorld3D else null
	var ground := velocity * global_basis.orthonormalized() / maxf(size, 0.01)
	ground.y = 0.0
	var speed := ground.length()
	var stands := lerpf(0.60, 0.36, run)
	var reach := STRIDE * lerpf(0.45, 1.0, run) * minf(speed / 1.2, 1.0)
	var shuffle := clampf(absf(body_turn) * 0.3 - 0.1, 0.0, 0.5) * (1.0 - run)
	var rate := speed * stands / maxf(reach, 0.2) if speed > 0.1 else 0.0
	rate = minf(maxf(rate, shuffle * 3.0), 3.1)
	var before := gait
	gait = fposmod(gait + rate * delta, 1.0)
	var stride := maxf(run, shuffle)
	if game and game.mode == "playing" and stride > 0.4 and int(before * 2.0) != int(gait * 2.0):
		_step(game)
	var way := ground.normalized() if speed > 0.1 else Vector3.BACK
	var leap: float = game.pilot.leap if game and game.pilot.on_foot() else 0.0
	var air := 1.0 - leap if leap > 0.0 else 0.0
	var tuck := sin(clampf(air * 1.25, 0.0, 1.0) * PI) if leap > 0.0 else 0.0

	# Hips: lowest while a foot stands, up while both fly.
	var beat := cos(gait * TAU * 2.0)
	var crouch := sin(squat * PI * 0.75)
	var breath := sin(clock * 1.9)
	var ready := 0.0 if showing else 1.0
	var low := 0.045 * ready + stride * 0.045 + beat * 0.032 * run + crouch * 0.30 + dive * 0.16 + breath * (0.004 + hurt * 0.010) + maxf(recoil, 0.0) * 0.02
	# Hurt: bent over, one leg gives way at every step.
	low += hurt * (0.045 + 0.055 * maxf(sin(gait * TAU + 0.6), 0.0) * stride)
	var swing := sin(gait * TAU)
	var local := tilt * global_basis.orthonormalized()
	var sway := Vector3(cos(gait * TAU) * 0.022 * stride, 0, 0)
	# In the hangar the weight rests on one leg, now and then on the other.
	var rests := 0.0
	if showing:
		rests = clampf(sin(clock * 0.31 + 0.9) * 2.6, -1.0, 1.0)
		sway = Vector3(0.034 * rests + 0.004 * sin(clock * 0.7), -0.006 * (1.0 - absf(rests)), 0.004 * sin(clock * 0.53))
	var hips: Vector3 = Vector3(0, rest_at["pelvis"].y - low, 0) + sway
	var turn := Basis(Vector3.UP, aim_yaw * 0.35 + swing * 0.16 * stride)
	var lean := Basis.from_euler(Vector3(local.z * 0.7 + dive * 0.55 + crouch * 0.25, 0, -local.x * 0.8))
	var pelvis := _put("pelvis", lean * turn * Basis(Vector3.BACK, 0.055 * rests), hips)
	var waist := lean * Basis.from_euler(Vector3(local.z * 0.5 + 0.05 * ready + crouch * 0.25 + dive * 0.2 - recoil * 0.10 + tuck * 0.5 + hurt * 0.24, 0, hurt * (0.07 + 0.06 * sin(gait * TAU) * stride))) * Basis(Vector3.UP, aim_yaw - swing * 0.06 * stride)
	if throw > 0.0:
		waist *= Basis(Vector3.UP, sin(throw * PI) * 0.35)
	if showing:
		waist *= Basis(Vector3.BACK, -0.040 * rests) * Basis(Vector3.UP, 0.05 * rests) * Basis(Vector3.RIGHT, -0.025)
	var chest := _put("chest", waist * Basis(Vector3.RIGHT, breath * 0.008), pelvis * _off("chest", "pelvis"))
	var gaze := Basis(Vector3.UP, aim_yaw) * Basis(Vector3.RIGHT, -aim_pitch * 0.6 + (0.06 if not showing else 0.02 * sin(clock * 0.6)) + tuck * 0.4)
	if showing:
		gaze = Basis(Vector3.UP, 0.16 * clampf(sin(clock * 0.37) * 2.0, -1.0, 1.0)) * Basis(Vector3.BACK, 0.03 * rests) * gaze
	var head := _put("head", gaze, chest * _off("head", "chest"))
	if showing and not helmeted:
		helmet.transform = pelvis * Transform3D(Basis.from_euler(CARRIED_TURN), CARRIED)
	elif down < 0.5:
		helmet.transform = head * Transform3D(Basis.IDENTITY, _head_middle())

	for i in 2:
		var s: String = ["l", "r"][i]
		var at := fposmod(gait + 0.5 * i, 1.0)
		var hip := pelvis * _off("thigh_" + s, "pelvis")
		var foot_rest: Vector3 = rest_at["foot_" + s]
		var spot := Vector3(foot_rest.x * (0.75 + 0.25 * (1.0 - run)), foot_rest.y, foot_rest.z)
		var roll := 0.0
		if at < stands:
			var t := at / stands
			spot += way * reach * (0.5 - t)
			roll = -0.20 * (1.0 - smoothstep(0.0, 0.2, t)) + 0.75 * smoothstep(0.55, 1.0, t)
			spot.y += 0.10 * smoothstep(0.6, 1.0, t) * stride
		else:
			var t := (at - stands) / (1.0 - stands)
			spot += way * reach * (t * t * (3.0 - 2.0 * t) - 0.5)
			# The heel comes up behind, then the knee drives the foot forward.
			spot.y += (0.10 * (1.0 - t) + sin(t * PI) * lerpf(0.10, 0.34, run)) * stride * (1.0 - (hurt * 0.75 if i == 0 else 0.0))
			spot -= way * sin(t * PI) * 0.12 * run
			roll = lerpf(1.15, -0.20, smoothstep(0.1, 0.85, t)) * lerpf(0.4, 1.0, run)
		roll *= clampf(way.z, -0.5, 1.0) * stride
		if showing:
			spot = foot_rest + Vector3(0.03 if i == 0 else -0.05, 0, -0.03 if i == 0 else 0.08)
		elif stride < 0.99:
			# A stance to shoot from.
			spot += Vector3(0.05 if i == 0 else -0.05, 0, 0.13 if i == 0 else -0.13) * (1.0 - stride)
		if tuck > 0.0:
			spot = spot.lerp(hip + Vector3(0, -0.42, 0.26 - 0.10 * i), tuck)
			roll = lerpf(roll, 0.7, tuck)
		var knee := Vector3(0.10 if i == 0 else -0.10, 0, 1.0)
		var end := _limb("thigh_" + s, "shin_" + s, "foot_" + s, hip, spot, turn * knee, Vector3.BACK)
		var toe := Basis(Vector3.UP, (0.34 if i == 0 else -0.22) if showing else 0.12 if i == 0 else -0.12)
		_put("foot_" + s, toe * Basis(Vector3.RIGHT, roll), end)

	if showing:
		_idle_arms(chest)
	else:
		_armed(chest, delta)
	if down > 0.001:
		_lie(minf(down, 1.0))
	for i in dressings.size():
		if dressings[i].visible:
			_wrap(dressings[i], DRESSINGS[i])
	# The somersault turns the whole figure about its middle.
	if leap > 0.0:
		var spin := Basis(Vector3.RIGHT, smoothstep(0.05, 0.92, air) * TAU)
		var mid := Vector3(0, 0.95, 0)
		model.transform = Transform3D(spin, mid - spin * mid + Vector3(0, LEAP_HEIGHT / size * 4.0 * air * (1.0 - air) + 1.1 / size * (1.0 - air), 0))
	else:
		model.transform = Transform3D.IDENTITY


## Puts a dressing around the middle of its bone.
func _wrap(node: MeshInstance3D, entry: Array) -> void:
	var bone: String = entry[0]
	var pose: Transform3D = posed[bone]
	var along := _off({"upper_arm_r": "forearm_r", "thigh_l": "shin_l", "forearm_l": "hand_l"}[bone], bone)
	var up := -along.normalized()
	var side := up.cross(Vector3.BACK).normalized()
	node.transform = pose * Transform3D(Basis(side, up, side.cross(up)), along * float(entry[1]))


## Out of strength: the figure sinks back against a heap of rubble. One knee stays up, one hand lies on
## the belly, the helmet rolls away.
func _lie(t: float) -> void:
	var slow := smoothstep(0.0, 1.0, t)
	var from_hips: Transform3D = posed["pelvis"]
	var from_chest: Transform3D = posed["chest"]
	var from_head: Transform3D = posed["head"]
	var breath := sin(clock * 1.3) * 0.010
	var hips := Transform3D(from_hips.basis.slerp(Basis(Vector3.RIGHT, -0.95), slow), from_hips.origin.lerp(Vector3(0, 0.155, 0), slow))
	var pelvis := _put("pelvis", hips.basis, hips.origin)
	var chest := _put("chest", from_chest.basis.slerp(Basis(Vector3.UP, 0.10) * Basis(Vector3.RIGHT, -0.74 + breath), slow), pelvis * _off("chest", "pelvis"))
	var head := _put("head", from_head.basis.slerp(Basis(Vector3.UP, 0.42) * Basis(Vector3.RIGHT, -0.36 + breath) * Basis(Vector3.BACK, -0.16), slow), chest * _off("head", "chest"))
	for i in 2:
		var s: String = ["l", "r"][i]
		var foot: Transform3D = posed["foot_" + s]
		var hip := pelvis * _off("thigh_" + s, "pelvis")
		var goal := Vector3(0.24, 0.085, 0.84) if i == 0 else Vector3(-0.15, 0.095, 0.56)
		var pole := Vector3(0.35, 1.0, 0.0) if i == 0 else Vector3(-0.12, 1.0, 0.35)
		var end := _limb("thigh_" + s, "shin_" + s, "foot_" + s, hip, foot.origin.lerp(goal, slow), Vector3(0, 0, 1).lerp(pole, slow), Vector3.BACK)
		var toes := Basis(Vector3.UP, 0.45) * Basis(Vector3.RIGHT, -1.05) if i == 0 else Basis(Vector3.UP, -0.15) * Basis(Vector3.RIGHT, -0.10)
		_put("foot_" + s, foot.basis.slerp(toes, slow), end)
		var hand: Transform3D = posed["hand_" + s]
		var root_at := chest * _off("upper_arm_" + s, "chest")
		var rest := chest * Vector3(-0.02, -0.03, 0.21) if i == 1 else Vector3(0.52, 0.055, -0.04)
		var elbow := Vector3(-1.0, -0.1, 0.1) if i == 1 else Vector3(0.6, 0.5, -0.7)
		var wrist := _limb("upper_arm_" + s, "forearm_" + s, "hand_" + s, root_at, hand.origin.lerp(rest, slow), elbow, Vector3(0, 0, -1))
		_put("hand_" + s, hand.basis.slerp((posed["forearm_" + s] as Transform3D).basis, slow), wrist)
	if t > 0.5:
		_swap_helmet(false)
		helmet.visible = true
		var roll := smoothstep(0.5, 1.0, t)
		helmet.transform = head.interpolate_with(Transform3D(Basis(Vector3.UP, 1.42) * Basis(Vector3.RIGHT, 0.10), Vector3(0.66, 0.135, 0.24)), roll)
	for id: String in guns:
		var gun: MeshInstance3D = guns[id]
		if gun.visible and id == held:
			gun.transform = gun.transform.interpolate_with(Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 1.5), Vector3(-0.55, 0.045, 0.20)), slow)
		elif gun.visible:
			gun.visible = t < 0.35
	_heap(slow)
	if blaze:
		blaze.fume(global_transform * (chest * Vector3(0.12, 0.10, 0.12)), 0.62 * size * slow, 3.0, 0.0, 3.4)


func _heap(grown: float) -> void:
	if rubble == null:
		rubble = ComicLook.scene("wreckage")
		add_child(rubble)
		var stone := ComicLook.shader_material("ruin", {"dust": Color(0.30, 0.28, 0.25), "dust_amount": 0.35})
		for piece: MeshInstance3D in rubble.find_children("*", "MeshInstance3D", true, false):
			piece.material_override = stone
	rubble.visible = grown > 0.02
	# It rises out of the ground while the pilot sinks down.
	rubble.position.y = -1.1 * (1.0 - grown)


func _head_middle() -> Vector3:
	# The helmet is built around the middle of the head.
	return Vector3(0, 0.167, 0.026) if look.begins_with("m") else Vector3(0, 0.160, 0.024)


## Hanging arms with a little life, for the hangar.
func _idle_arms(chest: Transform3D) -> void:
	for id: String in guns:
		guns[id].visible = false
	if not helmeted:
		_carry(chest)
	for i in 2:
		var s: String = ["l", "r"][i]
		if i == 0 and not helmeted:
			continue
		var out := 1.0 if i == 0 else -1.0
		var root_at := chest * _off("upper_arm_" + s, "chest")
		var goal := root_at + Vector3(out * 0.075, -0.500 + 0.004 * sin(clock * 1.9), 0.090)
		var end := _limb("upper_arm_" + s, "forearm_" + s, "hand_" + s, root_at, goal, Vector3(out * 0.5, 0, -1), Vector3(0, 0, -1))
		var fall := _off("hand_" + s, "forearm_" + s)
		var turned := (posed["forearm_" + s] as Transform3D).basis
		_put("hand_" + s, turned * Basis(fall.normalized(), -out * 0.25), end)


## The left arm around the helmet: the elbow behind it, the hand below its chin.
func _carry(chest: Transform3D) -> void:
	var fingers := Vector3(0.38, -0.85, 0.26).normalized()
	var thumb := (Vector3.BACK - fingers * fingers.z).normalized()
	var palm := -Vector3(1, 0, 0)
	palm = (palm - fingers * palm.dot(fingers) - thumb * palm.dot(thumb)).normalized()
	var way := helmet.transform.basis.orthonormalized()
	var tip := (way * Vector3(-0.62, 0.02, 0.62)).normalized()
	var up := way * Vector3(-0.35, 0.90, -0.15)
	up = (up - tip * up.dot(tip)).normalized()
	var hand := Basis(tip, up, tip.cross(up)) * Basis(fingers, palm, fingers.cross(palm)).transposed()
	var wrist := helmet.transform * HOLD - hand * (fingers * 0.085 + palm * 0.030)
	var root_at := chest * _off("upper_arm_l", "chest")
	var end := _limb("upper_arm_l", "forearm_l", "hand_l", root_at, wrist, chest.basis * Vector3(0.75, -0.25, -1.0), Vector3(0, 0, -1))
	_put("hand_l", hand, end)


func _armed(chest: Transform3D, delta: float) -> void:
	var id := held if GUNS.has(held) else ""
	if id.is_empty() and state:
		for gun: String in PilotCatalog.GUNS:
			if state.level(gun) > 0:
				id = gun
				held = gun
				break
	if id.is_empty():
		id = "carbine"
		held = id
	var spec: Dictionary = GUNS[id]
	var others := 0
	for gun: String in PilotCatalog.GUNS:
		var node: MeshInstance3D = guns[gun]
		var owned: bool = state != null and state.level(gun) > 0
		node.visible = gun == id or owned
		if gun != id and owned:
			# Slung across the back.
			var slant := Basis.from_euler(Vector3(0, 0, 0.55 - 1.1 * others)) * Basis(Vector3.RIGHT, PI / 2.0) * Basis(Vector3.BACK, PI / 2.0)
			node.transform = chest * Transform3D(slant, Vector3(0.10 - 0.20 * others, 0.16, -0.27 - 0.03 * others))
			others += 1
	# The gun points where the figure looks; it dips while it is swapped.
	var yaw := Basis(Vector3.UP, aim_yaw)
	var aim := yaw * Basis(Vector3.RIGHT, -aim_pitch - maxf(recoil, 0.0) * 0.13 + sin(swap * PI) * 0.7 + dive * 0.5)
	var bob := Vector3(cos(gait * TAU) * 0.012, sin(gait * TAU * 2.0) * 0.014, 0) * run
	var from_neck: Vector3 = spec.grip - rest_at["chest"]
	var grip := chest.origin + chest.basis * Vector3(0, from_neck.y, 0) + aim * (Vector3(from_neck.x, 0, from_neck.z) + bob - Vector3(0, 0.05 * dive, recoil * float(spec.back)))
	gun_at = Transform3D(aim, grip)
	(guns[id] as MeshInstance3D).transform = gun_at
	_grip("r", chest, gun_at, Vector3.ZERO)
	var knife: MeshInstance3D = guns["knife"]
	var bomb: MeshInstance3D = guns["grenade"]
	knife.visible = cut > 0.0
	bomb.visible = throw > 0.45
	if cut > 0.0:
		# The free hand draws the blade from the left to the right.
		var t := smoothstep(0.0, 1.0, 1.0 - cut)
		var arc := yaw * Basis(Vector3.UP, lerpf(1.35, -1.05, t))
		var hand := chest.origin + Vector3(0, 0.24 - 0.10 * t, 0) + arc * Vector3(0, 0, 0.52)
		var blade := Transform3D(arc * Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 1.2), hand)
		knife.transform = blade
		_grip("l", chest, blade, Vector3.ZERO)
	elif throw > 0.0:
		var t := 1.0 - throw
		var over := yaw * Basis(Vector3.RIGHT, lerpf(-2.3, 0.35, smoothstep(0.25, 0.75, t)))
		var hand := chest * _off("upper_arm_l", "chest") + over * Vector3(0.06, 0, 0.47)
		bomb.transform = Transform3D(yaw, hand)
		_grip("l", chest, Transform3D(yaw * Basis(Vector3.RIGHT, -0.6), hand), Vector3.ZERO)
	else:
		_support(chest, gun_at, spec.fore)


## The hand closes around the grip of whatever `at` holds: thumb up, fingers ahead.
func _grip(s: String, chest: Transform3D, at: Transform3D, shift: Vector3) -> void:
	var out := 1.0 if s == "l" else -1.0
	var hand_rest: Vector3 = Vector3(0.38, -0.85, 0.26) * Vector3(out, 1, 1)
	var fingers := hand_rest.normalized()
	var thumb := (Vector3.BACK - fingers * fingers.z).normalized()
	var outward := thumb.cross(fingers) if s == "r" else fingers.cross(thumb)
	if outward.x * out < 0.0:
		outward = -outward
	var tip := (at.basis * Vector3(0, -0.28, 1.0)).normalized()
	var up := (at.basis * Vector3(0, 1.0, 0.28)).normalized()
	var hand := Basis(tip, up, tip.cross(up)) * Basis(fingers, thumb, fingers.cross(thumb)).transposed()
	var wrist := at * shift - hand * (fingers * 0.098 - outward * 0.020)
	var root_at := chest * _off("upper_arm_" + s, "chest")
	var pole := chest.basis * Vector3(out * 0.75, -1.0, -0.25)
	var end := _limb("upper_arm_" + s, "forearm_" + s, "hand_" + s, root_at, wrist, pole, Vector3(0, 0, -1))
	_put("hand_" + s, hand, end)


## The left hand carries the barrel from below.
func _support(chest: Transform3D, at: Transform3D, fore: Vector3) -> void:
	var fingers := (Vector3(0.38, -0.85, 0.26)).normalized()
	var thumb := (Vector3.BACK - fingers * fingers.z).normalized()
	var palm := -Vector3(1, 0, 0)
	palm = (palm - fingers * palm.dot(fingers) - thumb * palm.dot(thumb)).normalized()
	var tip := (at.basis * Vector3(-0.42, 0.22, 0.80)).normalized()
	var up := at.basis * Vector3(-0.42, 0.90, 0.0)
	up = (up - tip * up.dot(tip)).normalized()
	var hand := Basis(tip, up, tip.cross(up)) * Basis(fingers, palm, fingers.cross(palm)).transposed()
	var wrist := at * fore - hand * (fingers * 0.072 + palm * 0.034)
	var root_at := chest * _off("upper_arm_l", "chest")
	var end := _limb("upper_arm_l", "forearm_l", "hand_l", root_at, wrist, chest.basis * Vector3(0.55, -1.0, -0.1), Vector3(0, 0, -1))
	_put("hand_l", hand, end)


func _step(game) -> void:
	step_side = 1 - step_side
	game.play_sfx(&"mech_step", game.player, 1.9)
	if step_side == 0 and is_instance_valid(get_parent().effects_3d) and velocity.length() > 2.5:
		get_parent().effects_3d.step_dust(global_position)


## The cloak: only a shimmer runs over the figure.
func veil(on: bool) -> void:
	if on == veiled:
		return
	veiled = on
	var film: ShaderMaterial = null
	if on:
		film = ShaderMaterial.new()
		film.shader = Shader.new()
		film.shader.code = VEIL
	for mesh: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		mesh.material_overlay = film
