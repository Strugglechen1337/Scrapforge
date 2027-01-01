extends Node3D
class_name EnemySwarm3D
## Draws the swarm: one MultiMesh per machine, legs move in comic_swarm.gdshader.
## Bosses are node rigs and animated here.

const CAPACITY := 600
const SIZES := [0.68, 1.22, 1.02, 1.0, 0.96, 1.0, 1.24, 0.75, 1.22, 1.20, 1.0, 1.0, 1.0]
const BOSSES := CameraFeedback.BOSS_KINDS
## Every third small runner is a hopper instead of a crawler. Same rules, livelier swarm.
const HOPPER_SHARE := 0.28
const HOPPER_SIZE := 0.86
const MODEL := ["crawler", "scorcher", "quadcannon", "", "drone", "", "beast", "crawler", "bearer", "hauler", "", "", ""]
const ELITE_SIZE := 1.4
const BOSS_SIZE := 1.6

const GREY := Color("77756c")
## model: paint, gait (0 legs, 1 biped, 2 wings, 4 jointed quadruped), steps per second, joints
## of the left parts (1, 3, 5, 7)
const LOOKS := {
	"crawler": [GREY, 0, 2.3, [Vector3(0.27, 0.44, 0.30), Vector3(0.30, 0.44, 0.0), Vector3(0.27, 0.44, -0.32)]],
	"hopper": [Color("8a6a4c"), 1, 1.7, [Vector3(0.17, 0.74, 0.0), Vector3(0.21, 0.45, 0.14), Vector3(0.33, 1.18, 0.0)]],
	"bearer": [Color("6f6a60"), 1, 1.1, [Vector3(0.17, 0.74, 0.0), Vector3(0.21, 0.45, 0.14), Vector3(0.33, 1.18, 0.0)]],
	"scorcher": [Color("7c7a69"), 1, 1.0, [Vector3(0.24, 0.62, 0.0), Vector3(0.29, 0.37, 0.12), Vector3(0.45, 1.12, 0.0)]],
	"quadcannon": [Color("74745f"), 0, 1.5, [Vector3(0.2, 0.46, 0.24), Vector3(0.2, 0.46, -0.24), Vector3.ZERO]],
	"mortar": [Color("6b6c58"), 0, 2.0, [Vector3(0.28, 0.44, 0.28), Vector3(0.32, 0.44, -0.02), Vector3(0.28, 0.44, -0.32)]],
	"hauler": [Color("7b756c"), 4, 1.7, [Vector3(0.27, 0.84, 0.30), Vector3(0.27, 0.84, -0.40), Vector3(0.33, 0.46, 0.20), Vector3(0.33, 0.48, -0.26)]],
	"beast": [Color("7b6a59"), 0, 1.9, [Vector3(0.28, 0.38, 0.30), Vector3(0.28, 0.38, -0.40), Vector3.ZERO]],
	"drone": [Color("a9acad"), 2, 1.0, [Vector3(0.16, 0.74, 0.05), Vector3(0.16, 0.70, -0.1), Vector3.ZERO]],
}

## These have a sculpted skin, see tools/blender/sculpt/build_swarm.py. Model: paint, and where it moves
## unlike the plain one: gait (5 rotors) and joints.
const SCULPTED := {
	"crawler": [Color("5d6064")],
	"hopper": [Color("7e3a2a")],
	"bearer": [Color("48617a"), 1, [Vector3(0.22, 0.66, 0.0), Vector3(0.26, 0.38, 0.05), Vector3(0.48, 1.16, -0.02)]],
	"scorcher": [Color("8a3b28"), 1, [Vector3(0.22, 0.66, 0.0), Vector3(0.26, 0.38, 0.05), Vector3(0.48, 1.16, -0.02)]],
	"quadcannon": [Color("626e3e")],
	"hauler": [Color("6b6a64")],
	"beast": [Color("88491f"), 4, [Vector3(0.33, 0.70, 0.26), Vector3(0.31, 0.66, -0.46), Vector3(0.38, 0.38, 0.16), Vector3(0.36, 0.38, -0.34)]],
	"drone": [Color("5f7f90"), 5, [Vector3(0.43, 0.62, 0.27), Vector3(0.43, 0.64, -0.29), Vector3.ZERO]],
}

## model, paint, accent, rust, glow
const BOSS_LOOKS := {
	BossAttacks.APOCALYPSE: ["apocalypse", Color("8f4327"), Color("8c2c1b"), 0.30, 2.6],
	BossAttacks.GOLIATH: ["goliath", Color("85796a"), Color("6e4a35"), 0.40, 2.6],
	BossAttacks.REAPER: ["void_reaper", Color("666d76"), Color("8c2c26"), 0.14, 2.6],
	BossAttacks.HELLBRINGER: ["hellbringer", Color("544e49"), Color("7a2f20"), 0.34, 2.6],
	BossAttacks.IRON_SWARM: ["iron_swarm", Color("6b7250"), Color("8a6a2c"), 0.24, 2.2],
}
## Paint and second paint of the sculpted ones, see tools/blender/sculpt/build_bosses.py.
const BOSS_STEEL := {
	BossAttacks.APOCALYPSE: [Color("84392a"), Color("55585c")],
	BossAttacks.GOLIATH: [Color("6a6258"), Color("8a3b26")],
	BossAttacks.REAPER: [Color("4d6078"), Color("8a3428")],
	BossAttacks.HELLBRINGER: [Color("5e5650"), Color("96441f")],
	BossAttacks.IRON_SWARM: [Color("5f6a42"), Color("94702a")],
}
## These walk on four legs, the others on two.
const CRAWLERS := [BossAttacks.APOCALYPSE, BossAttacks.IRON_SWARM]

var batches := {}
var bomb_core: MultiMeshInstance3D
## Node: what casts its shadow, see ComicLook.shadow_twin.
var twins := {}
var contact_shadows: MultiMeshInstance3D
var elite_lights: Array[OmniLight3D] = []

## The rig of the boss on the field; rigs holds all of them, keyed by enemy kind.
var boss_rig: Node3D
var rigs := {}
var boss_leg_pivots: Array[Node3D] = []
var boss_armor_l: Node3D
var boss_armor_r: Node3D
var boss_smoke_l: Node3D
var boss_smoke_r: Node3D
var boss_sparks_l: Node3D
var boss_sparks_r: Node3D

## The beaten boss as a wreck or under the control of the player, see WreckRide.machine().
var machine := {}
## What besieging enemies look at, see RunAllies.
var camp := Vector2.INF

var time := 0.0
var prewarm_boss_frames := 2
var gait_counter := 0.0
## How quickly the picture of an enemy catches up with its place and direction (per second).
const FOLLOW := 20.0
const TURN := 9.0


static func enemy_scale(kind: int) -> float:
	return SIZES[clampi(kind, 0, SIZES.size() - 1)]


static func ranged_charge(e: Dictionary) -> float:
	if int(e.get("kind", 0)) != 2:
		return 0.0
	var atk := float(e.get("attack", 2.0))
	return clampf(1.0 - atk / 0.75, 0.0, 1.0) if atk <= 0.75 else 0.0


## Which machine an enemy is. Depends only on the enemy, so nobody changes shape mid-run.
static func model_of(kind: int, gait: float) -> String:
	return "hopper" if kind == 0 and fmod(gait * 7.13, 1.0) < HOPPER_SHARE else MODEL[kind]


static func sculpted_mesh(model: String) -> Mesh:
	var root := ComicLook.sculpt_scene("foe_" + model)
	var mesh := (root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	root.free()
	return mesh


static func sculpted_look(model: String, shader: String, params := {}) -> ShaderMaterial:
	var mat := ComicLook.shader_material(shader, params)
	mat.set_shader_parameter("paint", SCULPTED[model][0])
	mat.set_shader_parameter("mixed_paint", model in ["crawler", "hopper"])
	ComicLook.sculpt_mech(mat, "foe_" + model)
	return mat


func _ready() -> void:
	if not OS.has_feature("mobile"):
		for _i in range(4):
			var el := OmniLight3D.new()
			el.light_color = Color("c65cff")
			el.light_energy = 2.2
			el.omni_range = 3.6
			el.visible = false
			add_child(el)
			elite_lights.append(el)
	for model: String in LOOKS:
		var look: Array = LOOKS[model]
		var clay: bool = model in SCULPTED and not ComicLook.lite()
		if clay and SCULPTED[model].size() > 1:
			look = [look[0], SCULPTED[model][1], look[2], SCULPTED[model][2]]
		var joints := PackedVector3Array([Vector3.ZERO])
		for joint: Vector3 in look[3]:
			joints.append(joint)
			joints.append(joint * Vector3(-1, 1, 1))
		joints.resize(10)
		if clay:
			batches[model] = batch(sculpted_mesh(model), sculpted_look(model, "sculpt_swarm", {"gait_mode": look[1], "pivots": joints}), CAPACITY)
			_give_shadow(batches[model], "sculpt_swarm")
			continue
		batches[model] = batch(ComicLook.mesh(model), ComicLook.shader_material("comic_swarm", {
			"paint": look[0], "gait_mode": look[1], "pivots": joints, "mixed_paint": model in ["crawler", "hopper"],
		}), CAPACITY)
	bomb_core = batch(ComicLook.mesh("bomb"), ComicLook.shader_material("comic_swarm", {"glow": 2.4, "gait_mode": 3}), CAPACITY)
	for kind: int in BOSSES:
		rigs[kind] = _build_rig(kind)
	_use_rig(3)
	if not OS.has_feature("mobile"):
		contact_shadows = batch(contact_shadow_mesh(), null, CAPACITY)
		set_shadow_detail(true)


# Soft dark patch under every enemy; grounds the swarm at any quality level.
func contact_shadow_mesh() -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.3, 2.3)
	quad.orientation = PlaneMesh.FACE_Y
	var mat := CombatEffects3D.soft_material(false)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	mat.proximity_fade_enabled = false
	mat.albedo_color = Color(0.0, 0.0, 0.0, 0.62)
	mat.render_priority = -10
	quad.material = mat
	return quad


func set_shadow_detail(enabled: bool) -> void:
	var mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if enabled else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for model: String in batches:
		if twins.has(batches[model]):
			twins[batches[model]].visible = enabled
		else:
			batches[model].cast_shadow = mode
	for kind: int in rigs:
		for node: MeshInstance3D in rigs[kind].parts.values():
			if twins.has(node):
				twins[node].visible = enabled
			else:
				node.cast_shadow = mode


func batch(mesh: Mesh, material: Material, count: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = material != null
	mm.instance_count = count
	mm.visible_instance_count = 0
	mm.mesh = mesh
	mm.custom_aabb = AABB(Vector3(-120, -10, -120), Vector3(240, 50, 240))
	var instance := MultiMeshInstance3D.new()
	instance.multimesh = mm
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	return instance


func _give_shadow(node: GeometryInstance3D, shader: String) -> void:
	var twin := ComicLook.shadow_twin(node, shader)
	if twin:
		twin.visible = false
		twins[node] = twin


func visible_count(model: String) -> int:
	return batches[model].multimesh.visible_instance_count


# -- bosses -------------------------------------------------------------------------------------
func _build_rig(kind: int) -> Dictionary:
	var look: Array = BOSS_LOOKS[kind]
	var clay := not ComicLook.lite()
	var root := ComicLook.sculpt_scene("boss_" + look[0]) if clay else ComicLook.scene(look[0])
	root.visible = false
	add_child(root)
	var mat: ShaderMaterial
	if clay:
		mat = ComicLook.shader_material("sculpt_boss", {"paint": BOSS_STEEL[kind][0], "accent": BOSS_STEEL[kind][1], "glow": look[4]})
		ComicLook.sculpt_mech(mat, "boss_" + look[0])
	else:
		mat = ComicLook.shader_material("comic", {"paint": look[1], "accent": look[2], "rust": look[3], "glow": look[4], "detail": 0.75})
	var parts := {}
	for node: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		node.material_override = mat
		parts[String(node.name)] = node
		if clay:
			_give_shadow(node, "sculpt_boss")
	var legs: Array[Node3D] = []
	for part: String in (["leg_0", "leg_1", "leg_2", "leg_3"] if kind in CRAWLERS else ["thigh_l", "thigh_r", "shin_l", "shin_r"]):
		legs.append(parts[part])
	var rig := {"mat": mat, "owner": "boss", "root": root, "parts": parts, "legs": legs, "hip": (parts["torso"] as Node3D).position.y}
	for side in ["l", "r"]:
		var at: Vector3 = parts["pad_" + side].position
		rig["smoke_" + side] = _make_damage_emitter(parts["torso"], at, true)
		rig["sparks_" + side] = _make_damage_emitter(parts["torso"], at, false)
	return rig


func _use_rig(kind: int) -> void:
	var rig: Dictionary = rigs[kind]
	if boss_rig == rig.root:
		return
	if boss_rig:
		boss_rig.visible = false
	boss_rig = rig.root
	boss_leg_pivots = rig.legs
	boss_armor_l = rig.parts["pad_l"]
	boss_armor_r = rig.parts["pad_r"]
	boss_smoke_l = rig.smoke_l
	boss_smoke_r = rig.smoke_r
	boss_sparks_l = rig.sparks_l
	boss_sparks_r = rig.sparks_r


func _make_damage_emitter(parent: Node3D, pos: Vector3, is_smoke: bool) -> Node3D:
	var ps: Variant = CPUParticles3D.new() if OS.has_feature("mobile") else GPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.75, 0.75) if is_smoke else Vector2(0.18, 0.18)
	var mat := CombatEffects3D.soft_material(not is_smoke)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color(0.10, 0.09, 0.09, 0.65) if is_smoke else Color(1.0, 0.55, 0.12, 0.95)
	quad.material = mat
	if ps is GPUParticles3D:
		var proc := ParticleProcessMaterial.new()
		proc.direction = Vector3.UP
		proc.spread = 28.0 if is_smoke else 65.0
		proc.initial_velocity_min = 0.8 if is_smoke else 2.0
		proc.initial_velocity_max = 1.8 if is_smoke else 4.5
		proc.gravity = Vector3(0, 0.6, 0) if is_smoke else Vector3(0, -6.0, 0)
		ps.process_material = proc
		ps.draw_pass_1 = quad
	else:
		ps.mesh = quad
		ps.direction = Vector3.UP
		ps.spread = 28.0 if is_smoke else 65.0
		ps.initial_velocity_min = 0.8 if is_smoke else 2.0
		ps.initial_velocity_max = 1.8 if is_smoke else 4.5
		ps.gravity = Vector3(0, 0.6, 0) if is_smoke else Vector3(0, -6.0, 0)
	ps.amount = 9 if is_smoke else 8
	ps.lifetime = 1.1 if is_smoke else 0.4
	ps.emitting = false
	ps.position = pos
	ps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(ps)
	return ps


func _update_boss(e: Dictionary, pos: Vector3, facing: Basis, delta: float) -> void:
	var kind: int = e.kind
	_use_rig(kind)
	var rig: Dictionary = rigs[kind]
	var parts: Dictionary = rig.parts
	var intro := float(e.get("intro", 0.0))
	var drop_y := pow(clampf(intro / 1.35, 0.0, 1.0), 2.0) * 7.5
	var hp_ratio := float(e.get("hp", 1800)) / maxf(float(e.get("max_hp", 1800)), 1.0)
	boss_rig.visible = true
	# Turns like something heavy.
	if not rig.has("facing") or intro > 0.0:
		rig["facing"] = facing.get_rotation_quaternion()
	rig.facing = (rig.facing as Quaternion).slerp(facing.get_rotation_quaternion(), minf(1.0, delta * (9.0 if e.get("act", "") in ["sweep_aim", "sweep", "charge_aim", "charge"] else 3.2)))
	_set_owner(rig, kind, "wreck" if e.get("wreck", false) else ("player" if e.get("driven", false) else "boss"))
	var crouch := 0.0
	if e.get("jump_warning", 0.0) > 0.0:
		crouch = sin(clampf(1.0 - e.jump_warning / 1.1, 0.0, 1.0) * PI * 0.5) * 0.22
	boss_rig.transform = Transform3D(Basis(rig.facing).scaled(Vector3.ONE * BOSS_SIZE), pos + Vector3(0, drop_y, 0))
	var act: String = e.get("act", "")
	var act_done := clampf(1.0 - float(e.get("act_time", 0.0)) / float(e.get("act_total", 1.0)), 0.0, 1.0) if act != "" else 0.0
	var hot := clampf(1.0 - float(e.get("attack", 3.0)) / 0.8, 0.0, 1.0)
	if act in ["rail", "aim", "flame", "sweep_aim", "sweep", "charge_aim", "charge"]:
		hot = act_done if act in ["rail", "aim", "sweep_aim", "charge_aim"] else 1.0
	# An open core glows through every gap until it has cooled down.
	var vent := (0.85 + 0.15 * sin(time * 9.0)) * minf(1.0, float(e.act_time) * 3.0) if BossAttacks.open(e) else 0.0
	if vent > 0.0:
		hot = 1.0
	for part: String in parts:
		parts[part].set_instance_shader_parameter("flash", 0.16 * clampf(e.get("shine", 0.0), 0.0, 1.0))
		parts[part].set_instance_shader_parameter("vent", vent)
		parts[part].set_instance_shader_parameter("heat", hot)
	boss_armor_l.visible = hp_ratio >= 0.70
	boss_armor_r.visible = hp_ratio >= 0.35
	boss_smoke_l.emitting = hp_ratio < 0.70 or vent > 0.0
	boss_sparks_l.emitting = hp_ratio < 0.70
	boss_smoke_r.emitting = hp_ratio < 0.35 or vent > 0.0
	boss_sparks_r.emitting = hp_ratio < 0.35
	rig["spin"] = fmod(rig.get("spin", 0.0) + delta * (3.0 + hot * 26.0), TAU)
	var torso: Node3D = parts["torso"]
	if kind in CRAWLERS:
		var pace := 5.2 if kind == BossAttacks.APOCALYPSE else 4.0
		torso.position.y = rig.hip - crouch + sin(time * pace) * 0.03
		torso.rotation = Vector3(crouch * 0.25, sin(time * 1.1) * 0.07, 0)
		parts["arm_l"].rotation.x = sin(time * 1.3) * 0.05
		parts["arm_r"].rotation.x = -sin(time * 1.3) * 0.05
		var stand := 0.0 if act != "" and act != "volley" or e.get("still", false) else 1.0
		for j in range(boss_leg_pivots.size()):
			var phase := time * pace + (0.0 if j in [0, 3] else PI)
			var side := 1.0 if j < 2 else -1.0
			boss_leg_pivots[j].rotation = Vector3(0, sin(phase) * 0.15 * side, maxf(cos(phase), 0.0) * 0.16 * side) * stand
	else:
		# Standing bosses plant their feet.
		rig["stride"] = move_toward(rig.get("stride", 1.0), 0.0 if e.get("still", act != "" and act != "charge") else 1.0, delta * 4.0)
		var step := time * (11.0 if act == "charge" else 3.6)
		var stride: float = sin(step) * rig.stride
		var lift: float = cos(step) * rig.stride
		torso.position.y = rig.hip - crouch + absf(lift) * 0.05 - 0.03
		torso.rotation = Vector3(0.05 + crouch * 0.5, stride * 0.05, lift * 0.03)
		boss_leg_pivots[0].rotation.x = -stride * 0.34 - 0.05 - crouch
		boss_leg_pivots[1].rotation.x = stride * 0.34 - 0.05 - crouch
		boss_leg_pivots[2].rotation.x = maxf(lift, 0.0) * 0.5 + crouch
		boss_leg_pivots[3].rotation.x = maxf(-lift, 0.0) * 0.5 + crouch
		parts["arm_l"].rotation.x = stride * 0.2
		parts["arm_r"].rotation.x = -stride * 0.07 - 0.16 * hot
	match kind:
		BossAttacks.APOCALYPSE:
			parts["barrels_l"].rotation.z = rig.spin
			parts["barrels_r"].rotation.z = rig.spin
		BossAttacks.GOLIATH:
			parts["barrels"].rotation.z = rig.spin
		BossAttacks.REAPER:
			# The rail gun swings down onto the lane, shivers while charging and kicks back.
			var aim := 1.0 if act == "rail" else (1.0 - act_done if act == "rest" else 0.0)
			rig["aim"] = lerpf(rig.get("aim", 0.0), aim, minf(1.0, delta * 9.0))
			var kick := (1.0 - act_done) if act == "rest" else 0.0
			parts["rail"].rotation.x = 0.42 * rig.aim - 0.30 * kick
			parts["rail"].position.z = 0.02 - 0.55 * kick + (sin(time * 70.0) * 0.012 * act_done if act == "rail" else 0.0)
		BossAttacks.HELLBRINGER:
			parts["saw"].rotation.x = rig.spin
			rig["aim"] = lerpf(rig.get("aim", 0.0), 1.0 if act in ["aim", "flame"] else 0.0, minf(1.0, delta * 7.0))
			for part in ["arm_l", "arm_r"]:
				parts[part].rotation.x += -0.12 * rig.aim + (sin(time * 60.0) * 0.012 if act == "flame" else 0.0)
		BossAttacks.IRON_SWARM:
			rig["aim"] = lerpf(rig.get("aim", 0.0), 1.0 if act == "launch" else 0.0, minf(1.0, delta * 7.0))
			parts["hatch"].rotation.x = -1.95 * rig.aim
			for j in range(4):
				var turret: Node3D = parts["turret_%d" % j]
				if act == "volley":
					turret.rotation.y += delta * 3.0
				else:
					turret.rotation.y = lerp_angle(turret.rotation.y, sin(time * 0.9 + j) * 0.35, minf(1.0, delta * 4.0))


## Whose machine it is: red eyes for the enemy, dead for a wreck, orange armour and cyan eyes for the player.
func _set_owner(rig: Dictionary, kind: int, owner_: String) -> void:
	if rig.owner == owner_:
		return
	rig.owner = owner_
	var look: Array = BOSS_LOOKS[kind]
	var mat: ShaderMaterial = rig.mat
	mat.set_shader_parameter("accent", ScrapUI.ORANGE if owner_ == "player" else (look[2] if ComicLook.lite() else BOSS_STEEL[kind][1]))
	mat.set_shader_parameter("glow_tint", ScrapUI.CYAN if owner_ == "player" else Color.WHITE)
	mat.set_shader_parameter("glow", 0.0 if owner_ == "wreck" else look[4])


func _update_machine(delta: float) -> void:
	var pos := Vector3(machine.pos.x / 50.0, 0.0, machine.pos.y / 50.0)
	_update_boss(machine, pos, Basis(Vector3.UP, atan2(machine.heading.x, machine.heading.y)), delta)
	if not machine.wreck:
		return
	# Collapsed: it leans to one side, the joints have given way.
	var rig: Dictionary = rigs[machine.kind]
	boss_rig.transform = Transform3D((Basis(rig.facing) * Basis(Vector3(0.75, 0.0, 0.66).normalized(), 0.17)).scaled(Vector3.ONE * BOSS_SIZE), pos + Vector3(0, -0.28, 0))
	var torso: Node3D = rig.parts["torso"]
	torso.position.y = rig.hip - 0.22
	torso.rotation = Vector3(0.24, 0.16, -0.08)
	for i in boss_leg_pivots.size():
		boss_leg_pivots[i].rotation = Vector3.ZERO if machine.kind in CRAWLERS else Vector3(-0.42 if i < 2 else 0.62, 0, 0)


## World position of a point on a part of a boss, for muzzles.
func boss_point(kind: int, part: String, local: Vector3) -> Vector3:
	return rigs[kind].parts[part].global_transform * local

# Every batch holds only the instances it really shows. A scaled-down spare copy would still
# cost its full triangle count in every render pass.
func update_swarm(enemies: Array, player: Vector2, delta: float) -> void:
	time += delta
	var count := mini(enemies.size(), CAPACITY)
	var used := {}
	var pools := {}
	for model: String in batches:
		used[model] = 0
		pools[model] = batches[model].multimesh
	var shade: MultiMesh = contact_shadows.multimesh if contact_shadows else null
	var bombs := 0
	for kind: int in rigs:
		rigs[kind].root.visible = prewarm_boss_frames > 0
	if not machine.is_empty():
		_update_machine(delta)
	for l in elite_lights:
		l.visible = false
	var elite_light_used := 0
	var follow := 1.0 - exp(-FOLLOW * delta)
	var turn := 1.0 - exp(-TURN * delta)
	for i in range(count):
		var e: Dictionary = enemies[i]
		var kind: int = e.kind
		var is_elite: bool = e.get("elite", false)
		var pos := Vector3(e.pos.x / 50.0, 0.0, e.pos.y / 50.0)
		var yaw := atan2(player.x - e.pos.x, player.y - e.pos.y)
		if e.has("heading"):
			yaw = atan2(e.heading.x, e.heading.y)
		elif e.has("siege") and camp != Vector2.INF:
			yaw = atan2(camp.x - e.pos.x, camp.y - e.pos.y)
		var moved := 0.0
		if e.has("seen"):
			# Nudges from the neighbours and turns at corners arrive as one flowing movement.
			var seen: Vector3 = e.seen
			if seen.distance_squared_to(pos) < 4.0:
				pos = seen.lerp(pos, follow)
				yaw = lerp_angle(e.seen_yaw, yaw, turn)
				moved = seen.distance_to(pos)
		e["seen"] = pos
		e["seen_yaw"] = yaw
		var facing := Basis(Vector3.UP, yaw)
		if kind in BOSSES:
			if contact_shadows:
				contact_shadows.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 3.0), pos + Vector3(0, 0.02, 0)))
			_update_boss(e, pos, facing, delta)
			continue
		# The walk offset belongs to the enemy, so nobody skips a step when another one dies.
		if not e.has("gait"):
			gait_counter = fmod(gait_counter + 0.173, 1.0)
			e["gait"] = gait_counter
		var gait: float = e.gait
		if not e.has("shape"):
			# Never changes for one enemy: its model, its size and its steps per second.
			var name := model_of(kind, gait)
			e["shape"] = [name, (HOPPER_SIZE if name == "hopper" else enemy_scale(kind)) * (1.0 if not is_elite else Champions.SIZE if e.has("champion") else ELITE_SIZE), LOOKS[name][2]]
		var shape: Array = e.shape
		var model: String = shape[0]
		var size: float = shape[1]
		var knock: Vector2 = e.get("knock", Vector2.ZERO)
		if knock != Vector2.ZERO:
			# Tip away from the hit.
			var push := knock.length()
			facing = Basis(Vector3(knock.y / push, 0.0, -knock.x / push), minf(push / 300.0, 1.0) * 0.45) * facing
		if shade:
			shade.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), pos + Vector3(0, 0.02, 0)))
		if kind == 4:
			pos.y = 0.75 + sin(time * 5.0 + gait * TAU) * 0.12
		var charge := ranged_charge(e) if kind == 2 else 0.0
		if e.has("warn"):
			# A leader about to shake the ground glows and trembles.
			facing = facing * Basis(Vector3.RIGHT, sin(time * 46.0) * 0.035)
			charge = 1.0
		if kind == EnemyTraits.RAMMER and e.get("phase", "") == "windup":
			# The rammer digs in before it charges.
			facing = facing * Basis(Vector3.RIGHT, 0.12 + sin(time * 40.0) * 0.02)
			charge = 1.0
		# Legs move as far as the machine does, and only fidget where it stands.
		var pace := clampf(moved * 50.0 / maxf(e.get("speed", 100.0) * delta, 0.001), 0.18, 1.5)
		var stride := fmod(float(e.get("stride", gait)) + shape[2] * pace * delta, 1.0)
		e["stride"] = stride
		var mm: MultiMesh = pools[model]
		var slot: int = used[model]
		used[model] = slot + 1
		mm.set_instance_transform(slot, Transform3D(facing.scaled_local(Vector3.ONE * size), pos))
		mm.set_instance_custom_data(slot, Color(clampf(e.get("shine", 0.0), 0.0, 1.0) + (2.0 if e.get("chill", 0.0) > 0.0 else 0.0), charge, stride, fmod(gait * 3.71, 1.0) * 0.99 + (0.0 if not is_elite else 4.0 if e.has("champion") else 2.0)))
		if is_elite and elite_light_used < elite_lights.size():
			elite_lights[elite_light_used].position = pos + Vector3(0, 1.3 * size, 0)
			elite_lights[elite_light_used].visible = true
			elite_lights[elite_light_used].light_color = Champions.TINT if e.has("champion") else Color("c65cff")
			elite_light_used += 1
		if kind == 7:
			var fuse: float = 1.0 - e.fuse / EnemyTraits.FUSE_TIME if e.has("fuse") else 0.0
			var beat := 1.0 + (0.40 * fuse + 0.07) * absf(sin(time * (5.0 + fuse * 22.0) + gait * TAU))
			bomb_core.multimesh.set_instance_transform(bombs, Transform3D(facing.scaled_local(Vector3.ONE * size * 1.35 * beat), pos + facing * Vector3(0, 0.98, -0.2) * size))
			bomb_core.multimesh.set_instance_custom_data(bombs, Color(0, fuse, 0, 0))
			bombs += 1
	for model: String in batches:
		show_count(batches[model], used[model])
	show_count(bomb_core, bombs)
	if contact_shadows:
		show_count(contact_shadows, count)
	prewarm_boss_frames = maxi(0, prewarm_boss_frames - 1)


# The first frames draw one tiny copy of everything, so its pipeline exists before it is needed.
func show_count(node: MultiMeshInstance3D, used: int) -> void:
	if used == 0 and prewarm_boss_frames > 0:
		node.multimesh.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
		used = 1
	node.multimesh.visible_instance_count = used
