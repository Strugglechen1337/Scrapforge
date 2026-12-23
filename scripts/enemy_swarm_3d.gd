extends Node3D
class_name EnemySwarm3D

const CAPACITY := 600
const SIZES := [0.45, 0.80, 0.60, 2.50, 0.68, 2.95, 0.74, 0.58, 0.88, 0.98]
const BOSSES := [3, 5]
const SPIDERS := [0, 7]
const BRUTES := [1, 6, 8]
const TYPE_SCALE := [Vector3(1.0, 0.85, 1.0), Vector3(1.22, 1.08, 1.05), Vector3.ONE, Vector3.ONE, Vector3(1.1, 0.85, 1.25), Vector3.ONE, Vector3(1.0, 0.85, 1.35), Vector3(1.0, 0.9, 1.0), Vector3(1.25, 1.1, 0.95), Vector3(1.35, 0.9, 1.35)]

var spider: MultiMeshInstance3D
var brute: MultiMeshInstance3D
var brute_armor: MultiMeshInstance3D
var ranged: MultiMeshInstance3D
var ranged_cannon: MultiMeshInstance3D
var ranged_sensor: MultiMeshInstance3D
var front_plate: MultiMeshInstance3D
var bomb_core: MultiMeshInstance3D
var eyes: MultiMeshInstance3D
var boss_rig: Node3D
var boss_leg_pivots: Array[Node3D] = []
var boss_hit_overlay: ShaderMaterial
var boss_turrets: Array[Node3D] = []
var boss_armor_meshes: Array[MeshInstance3D] = []
var boss_armor_l: Node3D
var boss_armor_r: Node3D
var boss_smoke_l: Node3D
var boss_smoke_r: Node3D
var boss_sparks_l: Node3D
var boss_sparks_r: Node3D
var boss_steel_mat := StandardMaterial3D.new()
var boss_trim_mat := StandardMaterial3D.new()
var boss_dark_mat := StandardMaterial3D.new()
var boss_flash_mat := StandardMaterial3D.new()
var eye_mat := StandardMaterial3D.new()
var enemy_gunmetal_mat := StandardMaterial3D.new()
var enemy_dark_mat := StandardMaterial3D.new()
var plates_normal: Texture2D
var plates_roughness: Texture2D
var time := 0.0
var prewarm_boss_frames := 2
var gait_counter := 0.0
var elite_lights: Array[OmniLight3D] = []
var contact_shadows: MultiMeshInstance3D

func enemy_scale(kind: int) -> float:
	return SIZES[clampi(kind, 0, SIZES.size() - 1)]

func body_dimensions(kind: int) -> Vector3:
	var size := enemy_scale(kind)
	var width := 1.42 if kind == 1 else (1.04 if kind == 2 else 0.94)
	var body_len := 0.92 if kind == 1 else 0.76
	return Vector3(0.72 * width, 0.30, body_len) * size

func leg_count(kind: int) -> int:
	return 6 if kind == 1 else 8

func has_turret(kind: int) -> bool:
	return kind == 2 or kind == 3

func ranged_charge(e: Dictionary) -> float:
	if int(e.get("kind", 0)) != 2:
		return 0.0
	var atk := float(e.get("attack", 2.0))
	return clampf(1.0 - atk / 0.75, 0.0, 1.0) if atk <= 0.75 else 0.0

func _ready() -> void:
	if not OS.has_feature("mobile"):
		for _i in range(4):
			var el := OmniLight3D.new()
			el.light_color = Color("c65cff")
			el.light_energy = 4.2
			el.omni_range = 4.5
			el.visible = false
			add_child(el)
			elite_lights.append(el)
	plates_normal = load("res://assets/third_party/ambientcg/MetalPlates001/MetalPlates001_1K-JPG_NormalGL.jpg")
	plates_roughness = load("res://assets/third_party/ambientcg/MetalPlates001/MetalPlates001_1K-JPG_Roughness.jpg")

	enemy_gunmetal_mat.albedo_color = Color("2b313a")
	enemy_gunmetal_mat.metallic = 0.52
	enemy_gunmetal_mat.roughness = 0.48
	enemy_gunmetal_mat.normal_enabled = true
	enemy_gunmetal_mat.normal_texture = plates_normal
	enemy_gunmetal_mat.normal_scale = 0.5
	enemy_gunmetal_mat.roughness_texture = plates_roughness

	enemy_dark_mat.albedo_color = Color("161a20")
	enemy_dark_mat.metallic = 0.65
	enemy_dark_mat.roughness = 0.44
	enemy_dark_mat.normal_enabled = true
	enemy_dark_mat.normal_texture = plates_normal
	enemy_dark_mat.normal_scale = 0.45

	eye_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	eye_mat.albedo_color = Color(2.8, 0.28, 0.22, 1.0) if OS.has_feature("mobile") else Color(3.4, 0.06, 0.30, 1.0)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color("ff2a2a") if OS.has_feature("mobile") else Color(1.0, 0.03, 0.06)
	eye_mat.emission_energy_multiplier = 4.2 if OS.has_feature("mobile") else 1.8

	boss_steel_mat.albedo_color = Color("626c7a")
	boss_steel_mat.metallic = 0.38
	boss_steel_mat.roughness = 0.42
	boss_steel_mat.normal_enabled = true
	boss_steel_mat.normal_texture = plates_normal
	boss_steel_mat.normal_scale = 0.55
	boss_steel_mat.roughness_texture = plates_roughness

	boss_dark_mat.albedo_color = Color("3e4756")
	boss_dark_mat.metallic = 0.48
	boss_dark_mat.roughness = 0.40
	boss_dark_mat.normal_enabled = true
	boss_dark_mat.normal_texture = plates_normal
	boss_dark_mat.normal_scale = 0.45

	var eye_sphere := SphereMesh.new()
	eye_sphere.radius = 0.5
	eye_sphere.height = 1.0
	eye_sphere.radial_segments = 8
	eye_sphere.rings = 4

	var spider_scene := load("res://assets/third_party/sketchfab/mech_spider/mech_spider.glb") as PackedScene
	var spider_root := spider_scene.instantiate()
	var spider_mesh: Mesh = find_mesh(spider_root)
	spider_root.free()
	var spider_material := ShaderMaterial.new()
	spider_material.shader = load("res://assets/third_party/sketchfab/mech_spider/walk.gdshader")
	spider_material.set_shader_parameter("albedo_texture", load("res://assets/third_party/sketchfab/mech_spider/gunmetal.png"))
	spider_material.set_shader_parameter("detail_normal", plates_normal)
	spider_material.set_shader_parameter("detail_rough", plates_roughness)
	spider_material.set_shader_parameter("walk_vat", load("res://assets/third_party/sketchfab/mech_spider/walk_vat.png"))
	spider = batch(spider_mesh, spider_material, CAPACITY, true)
	brute = variant_batch("res://assets/third_party/sketchfab/brute_spider/brute_spider.glb", false)
	brute_armor = attachment_batch("res://assets/models/enemies/brute_armor.glb", CAPACITY)
	front_plate = attachment_batch("res://assets/models/enemies/boss_armor_plate.glb", CAPACITY * 2)
	# Painted plates: the shield has to read at a glance.
	var plate_mat := enemy_gunmetal_mat.duplicate() as StandardMaterial3D
	plate_mat.albedo_color = Color("6a1d17")
	plate_mat.metallic = 0.1
	plate_mat.metallic_specular = 0.25
	plate_mat.roughness_texture = null
	plate_mat.roughness = 0.68
	plate_mat.rim_enabled = true
	plate_mat.rim = 0.25
	plate_mat.rim_tint = 0.6
	for i in range(front_plate.multimesh.mesh.get_surface_count()):
		if front_plate.multimesh.mesh.surface_get_material(i) == enemy_gunmetal_mat:
			front_plate.multimesh.mesh.surface_set_material(i, plate_mat)
	bomb_core = attachment_batch("res://assets/models/enemies/boss_weakspot.glb", CAPACITY)
	ranged = variant_batch("res://assets/third_party/sketchfab/ranged_spider/ranged_spider.glb", true)
	ranged_cannon = attachment_batch("res://assets/models/enemies/ranged_cannon.glb", CAPACITY)
	var sensor_mat := StandardMaterial3D.new()
	sensor_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sensor_mat.albedo_color = Color("ff2a2a") if OS.has_feature("mobile") else eye_mat.albedo_color
	sensor_mat.emission_enabled = true
	sensor_mat.emission = eye_mat.emission
	sensor_mat.emission_energy_multiplier = 3.5 if OS.has_feature("mobile") else 1.8
	ranged_sensor = batch(eye_sphere, sensor_mat, CAPACITY, false)
	eyes = batch(eye_sphere, eye_mat, CAPACITY * 2, false)
	build_boss_rig()
	if not OS.has_feature("mobile"):
		contact_shadows = batch(contact_shadow_mesh(), null, CAPACITY, false)
		set_shadow_detail(true)

# Soft dark patch under every enemy; grounds the swarm at any quality level.
func contact_shadow_mesh() -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.3, 2.3)
	quad.orientation = PlaneMesh.FACE_Y
	var mat := CombatEffects3D.soft_material(false)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	mat.proximity_fade_enabled = false
	mat.albedo_color = Color(0.0, 0.0, 0.0, 0.8)
	mat.render_priority = -10
	quad.material = mat
	return quad

func set_shadow_detail(enabled: bool) -> void:
	var mode := GeometryInstance3D.SHADOW_CASTING_SETTING_ON if enabled else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for node in [spider, brute, ranged]:
		node.cast_shadow = mode
	for node in boss_rig.find_children("*", "MeshInstance3D", true, false):
		node.cast_shadow = mode

func find_mesh(node: Node) -> Mesh:
	if node is MeshInstance3D:
		return node.mesh
	for child in node.get_children():
		var found := find_mesh(child)
		if found:
			return found
	return null

func attachment_batch(path: String, count: int) -> MultiMeshInstance3D:
	var scene := load(path) as PackedScene
	var root := scene.instantiate()
	var mesh := find_mesh(root).duplicate() as Mesh
	root.free()
	for i in range(mesh.get_surface_count()):
		var source := mesh.surface_get_material(i)
		if source and source.resource_name == "mat_red":
			mesh.surface_set_material(i, eye_mat)
		elif source and source.resource_name == "mat_dark":
			mesh.surface_set_material(i, enemy_dark_mat)
		else:
			mesh.surface_set_material(i, enemy_gunmetal_mat)
	return batch(mesh, null, count, false)

func variant_batch(path: String, hovering: bool) -> MultiMeshInstance3D:
	var scene := load(path) as PackedScene
	var root := scene.instantiate()
	var mesh := find_mesh(root).duplicate() as Mesh
	root.free()
	var shader := load("res://assets/third_party/sketchfab/enemy_variants.gdshader") as Shader
	for i in range(mesh.get_surface_count()):
		var source := mesh.surface_get_material(i) as StandardMaterial3D
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("hover", hovering)
		material.set_shader_parameter("detail_normal", plates_normal)
		material.set_shader_parameter("detail_rough", plates_roughness)
		if source:
			material.set_shader_parameter("albedo_texture", source.albedo_texture)
			if source.normal_texture:
				material.set_shader_parameter("own_normal", source.normal_texture)
				material.set_shader_parameter("own_rough", source.roughness_texture)
				material.set_shader_parameter("own_maps", true)
		mesh.surface_set_material(i, material)
	return batch(mesh, null, CAPACITY, true)

func batch(mesh: Mesh, material: Material, count: int, colors: bool) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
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

func _load_boss_part(path: String, pos: Vector3, rot_deg := Vector3.ZERO) -> Node3D:
	var scene := load(path) as PackedScene
	var node := scene.instantiate() as Node3D
	node.position = pos
	node.rotation_degrees = rot_deg
	_apply_enemy_glb_materials(node, true)
	boss_rig.add_child(node)
	return node

func _apply_enemy_glb_materials(node: Node, is_boss := false) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		for s in range(mesh_node.mesh.get_surface_count()):
			var orig := mesh_node.get_active_material(s)
			if orig and orig.resource_name == "mat_red":
				mesh_node.set_surface_override_material(s, eye_mat)
			elif orig and orig.resource_name == "mat_dark":
				mesh_node.set_surface_override_material(s, boss_dark_mat if is_boss else enemy_dark_mat)
			else:
				mesh_node.set_surface_override_material(s, boss_steel_mat if is_boss else enemy_gunmetal_mat)
		mesh_node.material_overlay = boss_hit_overlay
		mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		_apply_enemy_glb_materials(child, is_boss)

func _make_damage_emitter(pos: Vector3, is_smoke: bool) -> Node3D:
	var ps: Variant = CPUParticles3D.new() if OS.has_feature("mobile") else GPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.55, 0.55) if is_smoke else Vector2(0.18, 0.18)
	var mat := CombatEffects3D.soft_material(not is_smoke)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color(0.14, 0.14, 0.15, 0.65) if is_smoke else Color(1.0, 0.55, 0.12, 0.95)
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
	ps.amount = 6 if is_smoke else 8
	ps.lifetime = 0.9 if is_smoke else 0.4
	ps.emitting = false
	ps.position = pos
	ps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	boss_rig.add_child(ps)
	return ps

func build_boss_rig() -> void:
	var scene := load("res://assets/third_party/sketchfab/boss_spider/boss_spider.glb") as PackedScene
	boss_rig = scene.instantiate() as Node3D
	add_child(boss_rig)
	boss_leg_pivots.clear()
	boss_turrets.clear()
	for i in range(4):
		var pivot := boss_rig.find_child("LegPivot%d" % i, true, false) as Node3D
		if pivot:
			boss_leg_pivots.append(pivot)
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled;
uniform float hit = 0.0;
void fragment() { ALBEDO = vec3(0.65, 0.35, 0.22); ALPHA = hit * 0.06; }
"""
	boss_hit_overlay = ShaderMaterial.new()
	boss_hit_overlay.shader = shader
	prepare_boss_meshes(boss_rig)
	# Red glowing optics + dorsal turret + weapon muzzles + exposed flank/rear weakspots + detachable flank armor
	var lamp_mesh := SphereMesh.new()
	lamp_mesh.radius = 0.14
	lamp_mesh.height = 0.24
	for eye_pos in [Vector3(-0.36, 1.35, 1.24), Vector3(0.36, 1.35, 1.24), Vector3(0.0, 1.44, 1.30)]:
		var lamp := MeshInstance3D.new()
		lamp.mesh = lamp_mesh
		lamp.material_override = eye_mat
		lamp.position = eye_pos
		boss_rig.add_child(lamp)
	var turret := _load_boss_part("res://assets/models/enemies/boss_turret.glb", Vector3(0, 1.98, 0.05))
	var muzzle_mesh := SphereMesh.new()
	muzzle_mesh.radius = 0.11
	muzzle_mesh.height = 0.20
	for m_pos in [Vector3(-0.22, 0.14, 0.72), Vector3(0.22, 0.14, 0.72)]:
		var muzzle := MeshInstance3D.new()
		muzzle.mesh = muzzle_mesh
		muzzle.material_override = eye_mat
		muzzle.position = m_pos
		turret.add_child(muzzle)
	boss_turrets.append(turret)
	for side in [-1.0, 1.0]:
		var pod_glow := MeshInstance3D.new()
		pod_glow.mesh = muzzle_mesh
		pod_glow.material_override = eye_mat
		pod_glow.position = Vector3(side * 0.74, 1.28, 0.96)
		boss_rig.add_child(pod_glow)
	_load_boss_part("res://assets/models/enemies/boss_weakspot.glb", Vector3(-0.92, 1.05, 0.05))
	_load_boss_part("res://assets/models/enemies/boss_weakspot.glb", Vector3(0.92, 1.05, 0.05), Vector3(0, 180, 0))
	_load_boss_part("res://assets/models/enemies/boss_weakspot.glb", Vector3(0.0, 1.38, -1.02), Vector3(0, 90, 0))
	boss_armor_l = _load_boss_part("res://assets/models/enemies/boss_armor_plate.glb", Vector3(-1.12, 1.05, 0.05))
	boss_armor_r = _load_boss_part("res://assets/models/enemies/boss_armor_plate.glb", Vector3(1.12, 1.05, 0.05))
	boss_smoke_l = _make_damage_emitter(Vector3(-0.95, 1.15, 0.05), true)
	boss_smoke_r = _make_damage_emitter(Vector3(0.95, 1.15, 0.05), true)
	boss_sparks_l = _make_damage_emitter(Vector3(-0.95, 1.10, 0.05), false)
	boss_sparks_r = _make_damage_emitter(Vector3(0.95, 1.10, 0.05), false)

func prepare_boss_meshes(node: Node) -> void:
	if node is MeshInstance3D:
		var mesh_node := node as MeshInstance3D
		for s in range(mesh_node.mesh.get_surface_count()):
			var orig := mesh_node.get_active_material(s) as StandardMaterial3D
			if orig and orig.emission_enabled and orig.emission.r > 0.5:
				mesh_node.set_surface_override_material(s, eye_mat)
				continue
			if orig and orig.albedo_texture and not OS.has_feature("mobile"):
				# Keep the authored PBR maps; only lift them so the hull reads in the hall.
				var authored := orig.duplicate() as StandardMaterial3D
				authored.albedo_color = Color(0.80, 0.50, 0.46)
				authored.metallic_specular = 0.6
				authored.rim_enabled = true
				authored.rim = 0.35
				authored.rim_tint = 0.4
				mesh_node.set_surface_override_material(s, authored)
				continue
			var mat := StandardMaterial3D.new()
			mat.albedo_color = Color("56606e")
			mat.metallic = 0.36
			mat.roughness = 0.42
			mat.normal_enabled = true
			mat.normal_texture = plates_normal
			mat.normal_scale = 0.55
			mat.roughness_texture = plates_roughness
			mesh_node.set_surface_override_material(s, mat)
		mesh_node.material_overlay = boss_hit_overlay
		mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		prepare_boss_meshes(child)

func plate_transform(base: Vector3, rotation: Basis, offset: Vector3, yaw: float, scale: Vector3) -> Transform3D:
	return Transform3D(rotation * Basis(Vector3.UP, yaw) * Basis.from_scale(scale), base + rotation * offset)

func transform_at(base: Vector3, rotation: Basis, offset: Vector3, scale: Vector3) -> Transform3D:
	return Transform3D(rotation * Basis.from_scale(scale), base + rotation * offset)

# Every batch holds only the instances it really shows. A scaled-down spare copy would still
# cost its full triangle count in every render pass.
func update_swarm(enemies: Array, player: Vector2, delta: float) -> void:
	time += delta
	var count := mini(enemies.size(), CAPACITY)
	var spiders := 0
	var brutes := 0
	var plates := 0
	var gunners := 0
	var cannons := 0
	var shields := 0
	var bombs := 0
	var eye_count := 0
	if prewarm_boss_frames > 0:
		boss_rig.visible = true
		boss_rig.position = Vector3.ZERO
	else:
		boss_rig.visible = false

	var elite_light_used := 0
	for l in elite_lights:
		l.visible = false
	for i in range(count):
		var e: Dictionary = enemies[i]
		var kind: int = e.kind
		var is_elite: bool = e.get("elite", false)
		var size := enemy_scale(kind) * (1.45 if is_elite else 1.0)
		var pos := Vector3(e.pos.x / 50.0, 0.0, e.pos.y / 50.0)
		var yaw := atan2(player.x - e.pos.x, player.y - e.pos.y)
		if e.has("heading"):
			yaw = atan2(e.heading.x, e.heading.y)
		var rotation := Basis(Vector3.UP, yaw)
		var knock: Vector2 = e.get("knock", Vector2.ZERO)
		if knock != Vector2.ZERO:
			# Tip away from the hit.
			var push := knock.length()
			rotation = Basis(Vector3(knock.y / push, 0.0, -knock.x / push), minf(push / 300.0, 1.0) * 0.45) * rotation
		var flash: bool = e.get("flash", 0.0) > 0.0
		if contact_shadows:
			contact_shadows.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * size), pos + Vector3(0, 0.015, 0)))

		if kind not in BOSSES:
			# The walk offset belongs to the enemy, so nobody skips a step when another one dies.
			if not e.has("gait"):
				gait_counter = fmod(gait_counter + 0.173, 1.0)
				e["gait"] = gait_counter
			var gait: float = e.gait
			var type_scale: Vector3 = TYPE_SCALE[kind]
			var hover := Vector3(0, 0.35 + sin(time * 8.0 + gait * TAU) * 0.12, 0) if kind == 4 else Vector3.ZERO
			var charge := ranged_charge(e)
			var chosen: MultiMesh
			var slot: int
			if kind in SPIDERS:
				chosen = spider.multimesh
				slot = spiders
				spiders += 1
			elif kind in BRUTES:
				chosen = brute.multimesh
				slot = brutes
				brutes += 1
			else:
				chosen = ranged.multimesh
				slot = gunners
				gunners += 1
			chosen.set_instance_transform(slot, transform_at(pos, rotation, hover, type_scale * size))
			chosen.set_instance_color(slot, Color(1.0 if flash else 0.0, charge, gait, 1.0))
			if kind in SPIDERS or kind in BRUTES:
				for eye_x: float in [-0.12, 0.12]:
					eyes.multimesh.set_instance_transform(eye_count, transform_at(pos, rotation, Vector3(eye_x, 0.48, 0.32) * size, Vector3.ONE * 0.10 * size))
					eye_count += 1
			if is_elite and elite_light_used < elite_lights.size():
				elite_lights[elite_light_used].position = pos + Vector3(0, 1.3 * size, 0)
				elite_lights[elite_light_used].visible = true
				elite_light_used += 1
			if kind == 1 or kind == 4 or is_elite:
				brute_armor.multimesh.set_instance_transform(plates, transform_at(pos, rotation, hover, type_scale * size))
				plates += 1
			if kind == 6:
				# A plough of two plates meeting in front.
				for side: float in [-1.0, 1.0]:
					front_plate.multimesh.set_instance_transform(shields, plate_transform(pos, rotation, Vector3(side * 0.27, 0.34, 0.86) * size, side * 0.95, Vector3(0.7, 0.72, 1.35) * size))
					shields += 1
			elif kind == 8:
				# A wall of two tall plates.
				for side: float in [-1.0, 1.0]:
					front_plate.multimesh.set_instance_transform(shields, plate_transform(pos, rotation, Vector3(side * 0.40, 0.62, 0.92) * size, side * 1.42, Vector3(0.7, 1.35, 1.65) * size))
					shields += 1
			elif kind == 7:
				var fuse: float = 1.0 - e.fuse / EnemyTraits.FUSE_TIME if e.has("fuse") else 0.0
				var beat := 1.0 + (0.45 * fuse + 0.10) * absf(sin(time * (5.0 + fuse * 22.0) + gait * TAU))
				bomb_core.multimesh.set_instance_transform(bombs, Transform3D(rotation * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3.ONE * 2.0 * beat * size), pos + rotation * Vector3(0, 0.66, -0.06) * size))
				bombs += 1
			if kind == 2:
				var bob := 0.14 + sin(time * 4.0 + gait * TAU * 5.0) * 0.045
				ranged_cannon.multimesh.set_instance_transform(cannons, transform_at(pos, rotation, Vector3(0, bob, 0) * size, Vector3.ONE * size))
				var orb_scale := (0.07 + charge * 0.22) * size
				ranged_sensor.multimesh.set_instance_transform(cannons, transform_at(pos, rotation, Vector3(0, 0.58 + bob, 0.72) * size, Vector3.ONE * orb_scale))
				cannons += 1
			continue

		if kind == 3 or kind == 5:
			var intro := float(e.get("intro", 0.0))
			var drop_y := pow(clampf(intro / 1.35, 0.0, 1.0), 2.0) * 7.5
			var hp_ratio := float(e.get("hp", 1800)) / maxf(float(e.get("max_hp", 1800)), 1.0)
			boss_rig.visible = true
			boss_rig.position = pos + Vector3(0, drop_y, 0)
			boss_rig.basis = rotation
			boss_rig.scale = Vector3.ONE * (1.18 if kind == 5 else 1.0)
			boss_hit_overlay.set_shader_parameter("hit", 1.0 if flash else 0.0)
			if is_instance_valid(boss_armor_l):
				boss_armor_l.visible = hp_ratio >= 0.70
			if is_instance_valid(boss_armor_r):
				boss_armor_r.visible = hp_ratio >= 0.35
			if is_instance_valid(boss_smoke_l):
				boss_smoke_l.emitting = hp_ratio < 0.70
				boss_sparks_l.emitting = hp_ratio < 0.70
			if is_instance_valid(boss_smoke_r):
				boss_smoke_r.emitting = hp_ratio < 0.35
				boss_sparks_r.emitting = hp_ratio < 0.35
			for t in boss_turrets:
				t.rotation.y = sin(time * 1.4) * 0.15
			for j in range(boss_leg_pivots.size()):
				var phase := time * 7.0 + float(j % 2) * PI + float(j / 2) * PI
				boss_leg_pivots[j].rotation.y = sin(phase) * 0.16
				boss_leg_pivots[j].rotation.z = sin(phase) * (0.09 if j < 2 else -0.09)

	show_count(spider, spiders)
	show_count(brute, brutes)
	show_count(brute_armor, plates)
	show_count(ranged, gunners)
	show_count(front_plate, shields)
	show_count(bomb_core, bombs)
	show_count(ranged_cannon, cannons)
	show_count(ranged_sensor, cannons)
	show_count(eyes, eye_count)
	if contact_shadows:
		show_count(contact_shadows, count)
	prewarm_boss_frames = maxi(0, prewarm_boss_frames - 1)

# The first frames draw one tiny copy of everything, so its pipeline exists before it is needed.
func show_count(node: MultiMeshInstance3D, used: int) -> void:
	if used == 0 and prewarm_boss_frames > 0:
		node.multimesh.set_instance_transform(0, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
		used = 1
	node.multimesh.visible_instance_count = used
