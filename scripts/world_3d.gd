extends Node3D
class_name ScrapWorld3D

const MAX_PLAYER_PROJECTILES := 128
const MAX_ENEMY_PROJECTILES := 32
const MAX_ROCKET_TRAILS := 24
const ROCKET_FIRE_PARTICLES := 10
const ROCKET_SMOKE_PARTICLES := 10

var game: Node
var lighting: Dictionary
var robot: Robot3D
var camera: Camera3D
const CAMERA_FOLLOW := 14.0
var camera_center := Vector3.ZERO
var entities: Node3D
var enemy_nodes: Array[Node3D] = []
var projectile_nodes: Array[Node3D] = []
var crystal_nodes: Array[Node3D] = []
var crate_nodes: Array[Node3D] = []
var crate_scene: PackedScene = preload("res://assets/third_party/sketchfab/props/crate_scifi.glb")
var applied_arena_id := ""
var rain_particles: GPUParticles3D
var enemy_projectile_nodes: Array[Node3D] = []
var swarm: EnemySwarm3D
var effects_3d: CombatEffects3D
var boss_warning: MeshInstance3D
var markers: FloorMarkers3D
var collection_ring: MeshInstance3D
var hangar_stage: Node3D
var hangar_robot: Robot3D
var menu_state := UpgradeState.new()
var hangar_angle := -0.45
var applied_skin_id := ""
var metal := StandardMaterial3D.new()
var dark_rocket := StandardMaterial3D.new()
var red := StandardMaterial3D.new()
var ruby := StandardMaterial3D.new()
var ruby_halo := StandardMaterial3D.new()
var cyan := StandardMaterial3D.new()
var orange := StandardMaterial3D.new()
var tracer := StandardMaterial3D.new()
var plasma_glow := StandardMaterial3D.new()
var soot := StandardMaterial3D.new()
var crystal_mesh := PrismMesh.new()
var enemy_orb_mesh = SphereMesh.new()
var enemy_halo_mesh = SphereMesh.new()
var bullet_core_mesh = BoxMesh.new()
var bullet_tail_mesh = BoxMesh.new()
var rocket_body_mesh = BoxMesh.new()
var rocket_nose_mesh = BoxMesh.new()
var plasma_orb_mesh = SphereMesh.new()
var plasma_core_mesh: ArrayMesh
var plasma_aura_mesh: QuadMesh
var plasma_core_mat := StandardMaterial3D.new()
var tracer_hot := StandardMaterial3D.new()
var smoke_mesh := SphereMesh.new()
var smoke_process := ParticleProcessMaterial.new()
var rocket_trails: Array[Node3D] = []
var elapsed := 0.0
var prewarm_frames := 2
var dressing: Node3D
var boot_until := 0
var boot_enemies: Array = []
var stage_lit := -1
var scrap_mesh: ArrayMesh

func _ready() -> void:
	metal.albedo_color = Color("30343d")
	metal.metallic = 0.6
	metal.roughness = 0.7
	metal.albedo_texture = load("res://assets/third_party/ambientcg/MetalPlates001/MetalPlates001_1K-JPG_Color.jpg")
	metal.normal_enabled = true
	metal.normal_texture = load("res://assets/third_party/ambientcg/MetalPlates001/MetalPlates001_1K-JPG_NormalGL.jpg")
	dark_rocket.albedo_color = Color("1f242d")
	dark_rocket.metallic = 0.78
	dark_rocket.roughness = 0.35
	red = emissive(Color("ff3428"))
	ruby.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ruby.albedo_color = Color(0.98, 0.02, 0.015)
	ruby.emission_enabled = true
	ruby.emission = Color(0.96, 0.01, 0.006)
	ruby.emission_energy_multiplier = 0.85
	ruby_halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ruby_halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ruby_halo.albedo_color = Color(0.98, 0.02, 0.015, 0.35)
	ruby_halo.emission_enabled = true
	ruby_halo.emission = Color(0.95, 0.01, 0.005)
	ruby_halo.emission_energy_multiplier = 0.55
	cyan = emissive(Color("33f5ff"))
	orange = emissive(Color("ff7a1a"))
	cyan.albedo_color = Color("087b83")
	cyan.emission = Color("09b8c2")
	cyan.emission_energy_multiplier = 0.9
	orange.albedo_color = Color("7a3109")
	orange.emission = Color("b4480c")
	orange.emission_energy_multiplier = 0.6
	tracer.albedo_color = Color("ffe094")
	tracer.emission_enabled = true
	tracer.emission = Color("ff801a")
	tracer.emission_energy_multiplier = 2.8
	plasma_glow = emissive(Color("16dfff"))
	plasma_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plasma_glow.emission_energy_multiplier = 3.0
	soot.albedo_color = Color("8c867e")
	if not OS.has_feature("mobile"):
		soot.albedo_color = Color(0.32, 0.30, 0.28, 0.35)
		soot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	crystal_mesh.size = Vector3(0.24, 0.5, 0.24)
	enemy_orb_mesh.radius = 0.095
	enemy_orb_mesh.height = 0.19
	enemy_orb_mesh.radial_segments = 12
	enemy_orb_mesh.rings = 6
	enemy_halo_mesh.radius = 0.15
	enemy_halo_mesh.height = 0.30
	enemy_halo_mesh.radial_segments = 10
	enemy_halo_mesh.rings = 5
	bullet_core_mesh.size = Vector3(0.11, 0.11, 0.34)
	bullet_tail_mesh.size = Vector3(0.05, 0.05, 0.44)
	rocket_body_mesh.size = Vector3(0.16, 0.16, 0.44)
	rocket_nose_mesh.size = Vector3(0.13, 0.13, 0.16)
	plasma_orb_mesh.radius = 0.18
	plasma_orb_mesh.height = 0.36
	plasma_orb_mesh.radial_segments = 12
	plasma_orb_mesh.rings = 6
	smoke_mesh.radius = 0.075
	smoke_mesh.height = 0.15
	smoke_mesh.material = soot
	smoke_process.direction = Vector3(0, 0, 1)
	smoke_process.spread = 15
	smoke_process.initial_velocity_min = 0.3
	smoke_process.initial_velocity_max = 0.7
	smoke_process.gravity = Vector3(0, 0.4, 0)

	# Keep the legacy mobile meshes and materials intact.  Desktop projectiles
	# share tapered, vertex-faded strips aligned with their direction of travel.
	if not OS.has_feature("mobile"):
		enemy_orb_mesh = tracer_strip(0.17, 1.3)
		enemy_halo_mesh = tracer_strip(0.34, 1.7)
		bullet_core_mesh = tracer_strip(0.15, 1.5)
		bullet_tail_mesh = tracer_strip(0.09, 2.4)
		rocket_body_mesh = tracer_strip(0.11, 0.6)
		rocket_nose_mesh = tracer_strip(0.09, 0.25)
		plasma_orb_mesh = tracer_strip(0.3, 1.2)
		plasma_core_mesh = tracer_strip(0.17, 0.9)
		plasma_core_mat = emissive(Color("fff0d0"))
		plasma_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		plasma_core_mat.emission_energy_multiplier = 3.0
		tracer_hot = emissive(Color("ffd27a"))
		tracer_hot.emission_energy_multiplier = 4.6
		var aura_mat := CombatEffects3D.soft_material(true)
		aura_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		aura_mat.albedo_color = Color(1.4, 0.5, 0.1, 0.45)
		plasma_aura_mesh = QuadMesh.new()
		plasma_aura_mesh.size = Vector2.ONE * 0.8
		plasma_aura_mesh.material = aura_mat
		scrap_mesh = build_scrap_mesh()
		for mat in [ruby, ruby_halo, tracer, plasma_glow]:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
			mat.vertex_color_use_as_albedo = true
			mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		ruby.albedo_color = Color("ff2a2a")
		ruby.emission = Color("ff2a2a")
		ruby.emission_energy_multiplier = 6.0
		ruby_halo.albedo_color = Color(1.0, 0.165, 0.165, 0.35)
		ruby_halo.emission = Color("ff2a2a")
		ruby_halo.emission_energy_multiplier = 4.0
		tracer.albedo_color = Color("ff7a1a")
		tracer.emission = Color("ff7a1a")
		tracer.emission_energy_multiplier = 4.4
		plasma_glow.albedo_color = Color("ff7a1a")
		plasma_glow.emission = Color("ff7a1a")
		plasma_glow.emission_energy_multiplier = 4.6

	if not OS.has_feature("mobile"):
		setup_rocket_trails()
	lighting = ScrapEnvironment3D.build(self, OS.has_feature("mobile"), game.graphics_quality)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 40
	camera.position = Vector3(6, 15.5, 10.3)
	add_child(camera)
	camera.look_at(Vector3(0, 0.7, 0))
	ArenaFloor.build(self, OS.has_feature("mobile"))
	if OS.has_feature("mobile"):
		for z in [-25.0, 25.0]:
			box(self, Vector3(76, 2.5, 0.6), Vector3(0, 1.15, z), metal)
			for x in range(-34, 35, 4):
				box(self, Vector3(0.25, 3.0, 1.0), Vector3(x, 1.4, z), metal)
		for x in [-37.0, 37.0]:
			box(self, Vector3(0.6, 2.5, 50), Vector3(x, 1.15, 0), metal)
	else:
		ArenaBoundary.build(self)
		ArenaAtmosphere.build(self, false)
		dressing = ArenaDressing.build(self)
	ArenaProps.build(self)
	if OS.has_feature("mobile"):
		for x in range(-20, 21):
			box(self, Vector3(0.035, 0.012, 55), Vector3(x * 2, -0.09, 0), metal)
		for z in range(-14, 15):
			box(self, Vector3(80, 0.012, 0.035), Vector3(0, -0.09, z * 2), metal)
		for x in range(-18, 19, 2):
			box(self, Vector3(0.8, 0.02, 0.08), Vector3(x * 2, -0.08, -25), orange)
			box(self, Vector3(0.8, 0.02, 0.08), Vector3(x * 2, -0.08, 25), cyan)
	if OS.has_feature("mobile"):
		for z in [-8.0, 8.0]:
			box(self, Vector3(35, 0.02, 0.05), Vector3(0, -0.07, z), orange if z < 0 else cyan)
			for i in range(-14, 15):
				var stripe := MeshInstance3D.new()
				var mesh := BoxMesh.new()
				mesh.size = Vector3(0.45, 0.015, 0.07)
				stripe.mesh = mesh
				stripe.material_override = orange if z < 0 else cyan
				stripe.position = Vector3(i * 1.2, -0.06, z + 0.22)
				stripe.rotation.y = 0.6
				add_child(stripe)
	if OS.has_feature("mobile"):
		for z in [-8.0, 8.0]:
			for x in [-12.0, 0.0, 12.0]:
				var lamp := OmniLight3D.new()
				lamp.position = Vector3(x, 1.0, z)
				lamp.light_color = Color("ff7a1a") if z < 0 else Color("33f5ff")
				lamp.light_energy = 0.5
				lamp.omni_range = 5.0
				add_child(lamp)
	robot = Robot3D.new()
	add_child(robot)
	var player_light := OmniLight3D.new()
	player_light.position = Vector3(-0.8, 2.2, 1.2)
	player_light.light_color = Color("dae6ff") if OS.has_feature("mobile") else Color("fff2df")
	player_light.light_energy = 2.8 if OS.has_feature("mobile") else 1.1
	player_light.omni_range = 4.5
	player_light.light_cull_mask = 2
	robot.add_child(player_light)
	collection_ring = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 1.15
	ring.outer_radius = 1.18
	collection_ring.mesh = ring
	collection_ring.material_override = cyan
	if not OS.has_feature("mobile"):
		collection_ring.mesh = soft_ring_mesh(1.02, 1.17)
		var ring_mat := CombatEffects3D.soft_material(true)
		ring_mat.albedo_texture = null
		ring_mat.proximity_fade_enabled = false
		ring_mat.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		ring_mat.albedo_color = Color("33f5ff", 0.32)
		collection_ring.material_override = ring_mat
		collection_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(collection_ring)
	entities = Node3D.new()
	add_child(entities)
	swarm = EnemySwarm3D.new()
	add_child(swarm)
	effects_3d = CombatEffects3D.new()
	add_child(effects_3d)
	markers = FloorMarkers3D.new()
	add_child(markers)
	boss_warning = MeshInstance3D.new()
	var warning_ring := TorusMesh.new()
	warning_ring.inner_radius = 1.3
	warning_ring.outer_radius = 1.34
	boss_warning.mesh = warning_ring
	boss_warning.material_override = red
	add_child(boss_warning)
	boss_warning.visible = true

	# Pre-allocate object pools for projectiles and crystals so combat never stalls on allocations.
	sync_nodes(projectile_nodes, 48 if OS.has_feature("mobile") else MAX_PLAYER_PROJECTILES, "bullet")
	sync_nodes(enemy_projectile_nodes, 36 if OS.has_feature("mobile") else MAX_ENEMY_PROJECTILES, "enemy_bullet")
	sync_nodes(crystal_nodes, 128, "crystal")
	if not projectile_nodes.is_empty():
		projectile_nodes[0].visible = true
		if projectile_nodes[0].has_node("Smoke"):
			projectile_nodes[0].get_node("Smoke").emitting = true
	if not enemy_projectile_nodes.is_empty():
		enemy_projectile_nodes[0].visible = true
	if not crystal_nodes.is_empty():
		crystal_nodes[0].visible = true
	for _i in range(4):
		var cnode: Node3D = crate_scene.instantiate()
		cnode.scale = Vector3.ONE * 0.72
		cnode.visible = false
		if not OS.has_feature("mobile"):
			var clight := OmniLight3D.new()
			clight.light_color = Color("c65cff")
			clight.light_energy = 4.5
			clight.omni_range = 4.0
			clight.position = Vector3(0, 1.4, 0)
			cnode.add_child(clight)
		add_child(cnode)
		crate_nodes.append(cnode)
	if not crate_nodes.is_empty():
		crate_nodes[0].visible = true
	if not OS.has_feature("mobile"):
		rain_particles = GPUParticles3D.new()
		rain_particles.amount = 180
		rain_particles.lifetime = 0.65
		rain_particles.emitting = false
		rain_particles.visible = false
		var rproc := ParticleProcessMaterial.new()
		rproc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		rproc.emission_box_extents = Vector3(16.0, 0.5, 12.0)
		rproc.direction = Vector3(-0.12, -1.0, 0.08)
		rproc.spread = 2.0
		rproc.initial_velocity_min = 18.0
		rproc.initial_velocity_max = 22.0
		rproc.gravity = Vector3.ZERO
		rain_particles.process_material = rproc
		var rquad := QuadMesh.new()
		rquad.size = Vector2(0.03, 0.85)
		var rmat := StandardMaterial3D.new()
		rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		rmat.albedo_color = Color(0.58, 0.78, 0.96, 0.35)
		rmat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
		rquad.material = rmat
		rain_particles.draw_pass_1 = rquad
		add_child(rain_particles)
	for id in ["minigun", "rocket", "armor", "saw"]:
		for n in range(3 if id != "armor" else 2):
			menu_state.upgrade(id)
	build_hangar_stage()
	apply_quality(game.graphics_quality)
	if not OS.has_feature("mobile") and DisplayServer.get_name() != "headless" and game.get("mode") == "menu":
		boot_until = Engine.get_frames_drawn() + 8
		for kind in 10:
			if kind not in EnemySwarm3D.BOSSES:
				boot_enemies.append(RunSimulation.make_enemy(kind, Vector2(kind * 70 - 140, 90)))
	if OS.has_feature("mobile"):
		disable_environment_shadows(self)

func disable_environment_shadows(node: Node) -> void:
	if node is Robot3D:
		return
	if node is GeometryInstance3D:
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in node.get_children():
		disable_environment_shadows(child)

func build_hangar_stage() -> void:
	hangar_stage = Node3D.new()
	# Offset into the middle of a floor bay, so no lane paint runs under the turntable.
	hangar_stage.position = Vector3(0, -40, 0) if OS.has_feature("mobile") else Vector3(6, -40, 4)
	add_child(hangar_stage)
	if OS.has_feature("mobile"):
		build_mobile_hangar()
	else:
		HangarSet.build(hangar_stage)
	hangar_robot = Robot3D.new()
	hangar_stage.add_child(hangar_robot)
	hangar_robot.glow.emission_energy_multiplier = 0.25
	hangar_robot.animation.pause()
	hangar_robot.animation.seek(0.18, true)
	if not OS.has_feature("mobile"):
		return
	var key_light := OmniLight3D.new()
	key_light.position = Vector3(-1.4, 2.5, 2.4)
	key_light.light_color = Color("fff0e0")
	key_light.light_energy = 1.75
	key_light.omni_range = 6.5
	key_light.light_cull_mask = 2
	hangar_stage.add_child(key_light)
	var rim_light := OmniLight3D.new()
	rim_light.position = Vector3(1.6, 2.2, -1.8)
	rim_light.light_color = Color("5cc8ff")
	rim_light.light_energy = 1.1
	rim_light.omni_range = 5.5
	rim_light.light_cull_mask = 2
	hangar_stage.add_child(rim_light)

func build_mobile_hangar() -> void:
	var hall_dark := StandardMaterial3D.new()
	hall_dark.albedo_color = Color("141922")
	hall_dark.metallic = 0.55
	hall_dark.roughness = 0.68
	var hall_trim := StandardMaterial3D.new()
	hall_trim.albedo_color = Color("232b38")
	hall_trim.metallic = 0.65
	hall_trim.roughness = 0.52
	var ring_orange := StandardMaterial3D.new()
	ring_orange.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_orange.albedo_color = Color("ff7a1a")
	ring_orange.emission_enabled = true
	ring_orange.emission = Color("ff7a1a")
	ring_orange.emission_energy_multiplier = 1.25
	var lamp_orange := StandardMaterial3D.new()
	lamp_orange.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lamp_orange.albedo_color = Color("ff8c2b")
	lamp_orange.emission_enabled = true
	lamp_orange.emission = Color("ff6e0a")
	lamp_orange.emission_energy_multiplier = 2.2
	# Floor & back wall of the industrial hangar hall
	box(hangar_stage, Vector3(26, 0.2, 18), Vector3(0, -0.18, -2.5), hall_dark)
	box(hangar_stage, Vector3(26, 9.0, 0.4), Vector3(0, 4.2, -6.2), hall_dark)
	# Turntable pedestal
	var ped := MeshInstance3D.new()
	var ped_mesh := CylinderMesh.new()
	ped_mesh.top_radius = 1.12
	ped_mesh.bottom_radius = 1.24
	ped_mesh.height = 0.14
	ped_mesh.radial_segments = 48
	ped.mesh = ped_mesh
	ped.material_override = hall_trim
	ped.position = Vector3(0, -0.07, 0)
	hangar_stage.add_child(ped)
	var inner_disc := MeshInstance3D.new()
	var inner_mesh := CylinderMesh.new()
	inner_mesh.top_radius = 0.94
	inner_mesh.bottom_radius = 0.96
	inner_mesh.height = 0.15
	inner_mesh.radial_segments = 48
	inner_disc.mesh = inner_mesh
	inner_disc.material_override = hall_dark
	inner_disc.position = Vector3(0, -0.06, 0)
	hangar_stage.add_child(inner_disc)
	for radii in [[1.01, 1.07], [0.76, 0.79]]:
		var ring_inst := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = radii[0]
		torus.outer_radius = radii[1]
		ring_inst.mesh = torus
		ring_inst.material_override = ring_orange
		ring_inst.position = Vector3(0, 0.012, 0)
		hangar_stage.add_child(ring_inst)
	for i in range(12):
		var a := TAU * float(i) / 12.0
		var tick := MeshInstance3D.new()
		var tick_mesh := BoxMesh.new()
		tick_mesh.size = Vector3(0.06, 0.02, 0.16)
		tick.mesh = tick_mesh
		tick.material_override = ring_orange
		tick.position = Vector3(cos(a) * 0.90, 0.015, sin(a) * 0.90)
		tick.rotation.y = -a
		hangar_stage.add_child(tick)
	# Industrial columns, girders, and glowing orange wall lamps
	for x in [-5.2, -3.4, -1.6, 1.6, 3.4, 5.2]:
		box(hangar_stage, Vector3(0.42, 6.5, 0.55), Vector3(x, 3.0, -4.6), hall_trim)
		box(hangar_stage, Vector3(0.54, 0.5, 0.72), Vector3(x, 0.2, -4.5), hall_dark)
		box(hangar_stage, Vector3(0.28, 0.16, 0.12), Vector3(x, 1.85, -4.28), lamp_orange)
		box(hangar_stage, Vector3(0.22, 0.10, 0.12), Vector3(x, 0.38, -4.12), lamp_orange)
		if absf(x) > 2.0:
			box(hangar_stage, Vector3(0.05, 1.6, 0.05), Vector3(x + (0.24 if x < 0 else -0.24), 2.8, -4.3), cyan)
	for y_beam in [3.4, 4.8]:
		box(hangar_stage, Vector3(16.0, 0.28, 0.35), Vector3(0, y_beam, -4.4), hall_trim)
	for lx in [-3.4, 0.0, 3.4]:
		var wall_light := OmniLight3D.new()
		wall_light.position = Vector3(lx, 1.6, -3.5)
		wall_light.light_color = Color("ff7a1a")
		wall_light.light_energy = 1.15
		wall_light.omni_range = 6.5
		hangar_stage.add_child(wall_light)

func emissive(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 2.5
	return material

func shade_prop(node: Node) -> void:
	if node is MeshInstance3D:
		node.material_override = metal
	for child in node.get_children():
		shade_prop(child)

func box(parent: Node3D, size: Vector3, pos: Vector3, material: Material) -> void:
	var instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = pos
	instance.material_override = material
	parent.add_child(instance)

func create_enemy() -> Node3D:
	var enemy := Node3D.new()
	entities.add_child(enemy)
	box(enemy, Vector3(0.7, 0.3, 0.55), Vector3(0, 0.35, 0), metal)
	box(enemy, Vector3(0.38, 0.08, 0.08), Vector3(0, 0.38, -0.3), red)
	for side in [-1, 1]:
		for i in range(3):
			var leg := Node3D.new()
			leg.position = Vector3(side * 0.45, 0.25, (i - 1) * 0.25)
			leg.rotation_degrees.z = side * 25
			enemy.add_child(leg)
			box(leg, Vector3(0.5, 0.07, 0.07), Vector3(side * 0.15, 0, 0), metal)
	return enemy

# Collectable scrap: a chamfered steel hex nut with an energised core and a soft floor glow.
func build_scrap_mesh() -> ArrayMesh:
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("7d8f99")
	steel.metallic = 0.85
	steel.roughness = 0.32
	steel.emission_enabled = true
	steel.emission = Color("0a5a63")
	steel.emission_energy_multiplier = 0.9
	var core := StandardMaterial3D.new()
	core.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core.albedo_color = Color("33f5ff")
	core.emission_enabled = true
	core.emission = Color("33f5ff")
	core.emission_energy_multiplier = 1.7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Radius and height of the profile, from the bottom hole edge around to the top one.
	var profile := [[0.095, -0.075], [0.18, -0.075], [0.215, -0.045], [0.215, 0.045], [0.18, 0.075], [0.095, 0.075]]
	for i in range(6):
		var a := TAU * i / 6.0
		var b := TAU * (i + 1) / 6.0
		for k in range(profile.size() - 1):
			var p0 := Vector3(cos(a) * profile[k][0], profile[k][1], sin(a) * profile[k][0])
			var p1 := Vector3(cos(b) * profile[k][0], profile[k][1], sin(b) * profile[k][0])
			var p2 := Vector3(cos(b) * profile[k + 1][0], profile[k + 1][1], sin(b) * profile[k + 1][0])
			var p3 := Vector3(cos(a) * profile[k + 1][0], profile[k + 1][1], sin(a) * profile[k + 1][0])
			for v in [p0, p1, p2, p0, p2, p3]:
				st.add_vertex(v)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, steel)
	var cs := SurfaceTool.new()
	cs.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(6):
		var a := TAU * i / 6.0
		var b := TAU * (i + 1) / 6.0
		for h: float in [0.05, -0.05]:
			var p0 := Vector3(cos(a) * 0.1, h, sin(a) * 0.1)
			var p1 := Vector3(cos(b) * 0.1, h, sin(b) * 0.1)
			for v in ([Vector3(0, h * 1.6, 0), p0, p1] if h > 0.0 else [Vector3(0, h * 1.6, 0), p1, p0]):
				cs.add_vertex(v)
	core.cull_mode = BaseMaterial3D.CULL_DISABLED
	cs.commit(mesh)
	mesh.surface_set_material(1, core)
	return mesh

# Flat ring that fades out on both edges.
func soft_ring_mesh(inner: float, outer: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var radii := [inner, lerpf(inner, outer, 0.8), outer]
	var alphas := [0.0, 1.0, 0.0]
	for i in range(72):
		var a := TAU * i / 72.0
		var b := TAU * (i + 1) / 72.0
		for k in range(2):
			for c in [[a, k], [a, k + 1], [b, k + 1], [a, k], [b, k + 1], [b, k]]:
				st.set_color(Color(1, 1, 1, alphas[c[1]]))
				st.add_vertex(Vector3(cos(c[0]) * radii[c[1]], 0, sin(c[0]) * radii[c[1]]))
	return st.commit()

# Four triangles form a bright center and a tapered, transparent rear.
func tracer_strip(width: float, length: float) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var points := [Vector3(0, 0, -length * 0.25), Vector3(-width, 0, 0), Vector3(0, 0, 0), Vector3(0, 0, -length * 0.25), Vector3(0, 0, 0), Vector3(width, 0, 0), Vector3(-width, 0, 0), Vector3(0, 0, length * 0.75), Vector3(0, 0, 0), Vector3(0, 0, 0), Vector3(0, 0, length * 0.75), Vector3(width, 0, 0)]
	for point in points:
		var alpha: float = 1.0 if point == Vector3.ZERO else 0.0
		surface.set_color(Color(1, 1, 1, alpha))
		surface.add_vertex(point)
	return surface.commit()

func sync_nodes(nodes: Array[Node3D], count: int, kind: String) -> void:
	while nodes.size() < count:
		var node: Node3D
		if kind == "enemy":
			node = create_enemy()
		else:
			node = Node3D.new()
			entities.add_child(node)
			if kind == "crystal":
				var gem := MeshInstance3D.new()
				if scrap_mesh:
					gem.name = "Scrap"
					gem.mesh = scrap_mesh
					gem.position.y = 0.26
					gem.rotation = Vector3(0.45, float(nodes.size()) * 2.4, 0.25)
				else:
					gem.mesh = crystal_mesh
					gem.material_override = cyan
					gem.position.y = 0.3
				gem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(gem)
			elif kind == "enemy_bullet":
				var orb := MeshInstance3D.new()
				orb.mesh = enemy_orb_mesh
				orb.material_override = ruby
				orb.position.y = 0.32
				orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(orb)
				var halo := MeshInstance3D.new()
				halo.mesh = enemy_halo_mesh
				halo.material_override = ruby_halo
				halo.position.y = 0.32
				halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(halo)
			else:
				var core := MeshInstance3D.new()
				core.name = "Core"
				core.mesh = bullet_core_mesh
				core.material_override = tracer
				core.position = Vector3(0, 0.3, 0)
				core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(core)
				var tail := MeshInstance3D.new()
				tail.name = "Tail"
				tail.mesh = bullet_tail_mesh
				tail.material_override = tracer
				tail.position = Vector3(0, 0.3, 0.55)
				tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(tail)
				var r_body := MeshInstance3D.new()
				r_body.name = "RocketBody"
				r_body.mesh = rocket_body_mesh
				r_body.material_override = dark_rocket if OS.has_feature("mobile") else tracer
				r_body.position = Vector3(0, 0.3, 0)
				r_body.visible = false
				r_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(r_body)
				var r_nose := MeshInstance3D.new()
				r_nose.name = "RocketNose"
				r_nose.mesh = rocket_nose_mesh
				r_nose.material_override = ruby if OS.has_feature("mobile") else tracer
				r_nose.position = Vector3(0, 0.3, -0.28)
				r_nose.visible = false
				r_nose.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(r_nose)
				if OS.has_feature("mobile"):
					add_smoke(node)
				var plasma_orb := MeshInstance3D.new()
				plasma_orb.name = "PlasmaOrb"
				plasma_orb.mesh = plasma_orb_mesh
				plasma_orb.material_override = plasma_glow
				plasma_orb.position.y = 0.3
				plasma_orb.visible = false
				plasma_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(plasma_orb)
				if not OS.has_feature("mobile"):
					var p_core := MeshInstance3D.new()
					p_core.name = "PlasmaCore"
					p_core.mesh = plasma_core_mesh
					p_core.material_override = plasma_core_mat
					p_core.position = Vector3(0, 0.32, 0)
					p_core.visible = false
					p_core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					node.add_child(p_core)
					var p_aura := MeshInstance3D.new()
					p_aura.name = "PlasmaAura"
					p_aura.mesh = plasma_aura_mesh
					p_aura.position = Vector3(0, 0.3, 0)
					p_aura.visible = false
					p_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					node.add_child(p_aura)
		nodes.append(node)
	for i in range(nodes.size()):
		nodes[i].visible = i < count
		if kind == "bullet" and i >= count and nodes[i].has_node("Smoke"):
			nodes[i].get_node("Smoke").emitting = false

func add_smoke(node: Node3D) -> void:
	var smoke: Variant = CPUParticles3D.new() if OS.has_feature("mobile") else GPUParticles3D.new()
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	smoke.name = "Smoke"
	if smoke is GPUParticles3D:
		smoke.process_material = smoke_process
		smoke.draw_pass_1 = smoke_mesh
	else:
		smoke.mesh = smoke_mesh
		smoke.direction = Vector3(0, 0, 1)
		smoke.spread = 15
		smoke.initial_velocity_min = 0.3
		smoke.initial_velocity_max = 0.7
		smoke.gravity = Vector3(0, 0.4, 0)
	smoke.amount = 4 if OS.has_feature("mobile") else ROCKET_SMOKE_PARTICLES
	smoke.lifetime = 0.5
	smoke.emitting = false
	node.add_child(smoke)

func apply_arena(arena_id: String) -> void:
	if applied_arena_id == arena_id:
		return
	var first_apply := applied_arena_id.is_empty()
	applied_arena_id = arena_id
	stage_lit = -1
	var is_yard := arena_id == "rainyard"
	var cfg: Dictionary = ArenaCatalog.get_def(arena_id)
	if lighting.has("environment") and is_instance_valid(lighting["environment"]):
		var env: Environment = lighting["environment"]
		env.fog_light_color = cfg["fog_color"]
		env.ambient_light_color = cfg["ambient_tint"]
		if not OS.has_feature("mobile") and env.sky:
			if is_yard:
				var outdoor_sky := ProceduralSkyMaterial.new()
				outdoor_sky.sky_top_color = Color("06080d")
				outdoor_sky.sky_horizon_color = Color("131922")
				outdoor_sky.ground_bottom_color = Color("05070a")
				outdoor_sky.ground_horizon_color = Color("0e131a")
				outdoor_sky.sun_angle_max = 0.0
				env.sky.sky_material = outdoor_sky
				env.background_energy_multiplier = 0.24
				env.ambient_light_energy = 0.92
			else:
				var panorama := PanoramaSkyMaterial.new()
				panorama.panorama = load("res://assets/third_party/polyhaven/industrial_pipe_and_valve_01/industrial_pipe_and_valve_01_2k.hdr")
				env.sky.sky_material = panorama
				env.background_energy_multiplier = 0.14
				env.ambient_light_energy = 1.45
	if lighting.has("sun") and is_instance_valid(lighting["sun"]):
		lighting["sun"].light_color = cfg["sun_color"]
		if not OS.has_feature("mobile"):
			lighting["sun"].light_energy = 1.5 if is_yard else 2.1
	var floor_root := get_node_or_null("ArenaFloor")
	if floor_root:
		var floor_mesh := floor_root.get_node_or_null("Floor") as MeshInstance3D
		if floor_mesh and floor_mesh.material_override is ShaderMaterial:
			(floor_mesh.material_override as ShaderMaterial).set_shader_parameter("yard_blend", 1.0 if is_yard else 0.0)
	var atmo := get_node_or_null("ArenaAtmosphere") as Node3D
	if atmo:
		ArenaAtmosphere.set_outdoor(atmo, is_yard)
	ArenaDressing.set_arena(dressing, is_yard)
	if not first_apply and not OS.has_feature("mobile"):
		var old_b := get_node_or_null("ArenaBoundary")
		if old_b:
			remove_child(old_b)
			old_b.queue_free()
		ArenaBoundary.build(self, 36.0, 24.0, arena_id)
		var old_p := get_node_or_null("ArenaProps")
		if old_p:
			remove_child(old_p)
			old_p.queue_free()
		ArenaProps.build(self, 36.0, 24.0, 4711, arena_id)
	if is_instance_valid(rain_particles):
		var is_rain: bool = bool(cfg["rain"])
		rain_particles.visible = is_rain
		rain_particles.emitting = is_rain


## Everything the graphics setting controls on PC: post effects, shadows, anti-aliasing.
func apply_quality(quality: String) -> void:
	if OS.has_feature("mobile"):
		return
	ScrapEnvironment3D.apply_quality(lighting.environment, lighting.sun, quality)
	stage_lit = -1
	swarm.set_shadow_detail(quality == "hoch")
	var view := get_viewport()
	view.msaa_3d = Viewport.MSAA_2X if quality == "hoch" else Viewport.MSAA_DISABLED
	view.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if quality == "niedrig" else Viewport.SCREEN_SPACE_AA_SMAA

## True for the first drawn frames on PC; main.gd covers the screen meanwhile.
func booting() -> bool:
	return Engine.get_frames_drawn() < boot_until

# The hangar has its own spots; the arena's sun would wash them out.
func set_stage_light(in_hangar: bool) -> void:
	if OS.has_feature("mobile") or stage_lit == int(in_hangar):
		return
	stage_lit = int(in_hangar)
	var is_yard := applied_arena_id == "rainyard"
	lighting["sun"].light_energy = 0.12 if in_hangar else (1.5 if is_yard else 2.1)
	lighting["rim"].visible = not in_hangar
	lighting["environment"].ambient_light_energy = 0.75 if in_hangar else (0.92 if is_yard else 1.45)
	lighting["environment"].background_energy_multiplier = 0.14 if in_hangar or not is_yard else 0.24
	lighting["environment"].volumetric_fog_density = 0.012 if in_hangar else 0.002
	# Ambient occlusion needs a second pass over the whole scene. It pays off on the big mech in
	# the hangar; in a dense swarm nobody can tell, but it costs a fifth of the frame.
	lighting["environment"].ssao_enabled = in_hangar and game.graphics_quality != "niedrig"
	lighting["environment"].ssil_enabled = in_hangar and game.graphics_quality == "hoch"

func update_view() -> void:
	if not game:
		return
	var delta := get_process_delta_time()
	if prewarm_frames > 0:
		prewarm_frames -= 1
		if prewarm_frames == 0:
			boss_warning.visible = false
			if not projectile_nodes.is_empty():
				if projectile_nodes[0].has_node("Smoke"):
					projectile_nodes[0].get_node("Smoke").emitting = false
	visible = true
	var skin_id: String = game.get("selected_skin") if game.get("selected_skin") != null else "standard"
	if skin_id != applied_skin_id:
		applied_skin_id = skin_id
		var skin_res: Resource = load("res://data/skins/" + skin_id + ".tres")
		if skin_res:
			robot.set_skin(skin_res)
			if is_instance_valid(hangar_robot):
				hangar_robot.set_skin(skin_res)
	var chassis_id: String = game.progress.selected_chassis
	if is_instance_valid(robot):
		robot.set_chassis(chassis_id)
	if is_instance_valid(hangar_robot):
		hangar_robot.set_chassis(chassis_id)
	apply_arena(game.progress.selected_arena)
	if is_instance_valid(rain_particles) and rain_particles.visible:
		rain_particles.position = robot.position + Vector3(0, 12.0, 0)
	var in_hangar: bool = game.mode in ["menu", "hangar", "settings", "end", "credits", "unlocks"]
	if booting():
		# Behind the start cover: draw the arena with one of everything, so all pipelines exist
		# before the first fight and nothing stutters or flashes up later.
		in_hangar = false
	set_stage_light(in_hangar)
	if is_instance_valid(hangar_stage):
		hangar_stage.visible = in_hangar
		hangar_robot.set_process(in_hangar)
	robot.visible = not in_hangar
	collection_ring.visible = not in_hangar
	entities.visible = not in_hangar
	swarm.visible = not in_hangar
	effects_3d.visible = not in_hangar
	markers.visible = not in_hangar
	if in_hangar:
		boss_warning.visible = false
		hangar_robot.definitions = game.definitions
		hangar_robot.state = game.state if game.mode == "end" else menu_state
		hangar_robot.refresh()
		hangar_angle += delta * 0.42
		hangar_robot.rotation.y = hangar_angle
		hangar_robot.update_parts()
		var base_pos := hangar_stage.position
		camera.fov = 35
		if game.mode == "end":
			camera.position = base_pos + Vector3(2.05, 2.0, 7.8)
			camera.look_at(base_pos + Vector3(2.05, 1.00, 0.0))
		elif game.mode == "hangar":
			camera.position = base_pos + Vector3(-0.08, 1.55, 7.2)
			camera.look_at(base_pos + Vector3(-0.08, 0.98, 0.0))
		else:
			camera.position = base_pos + Vector3(-0.78, 1.55, 5.0)
			camera.look_at(base_pos + Vector3(-0.78, 0.88, 0.0))
		return
	camera.fov = 40
	robot.state = game.state
	robot.definitions = game.definitions
	var center := Vector3(game.player.x / 50.0, 0, game.player.y / 50.0)
	robot.position = center
	collection_ring.position = center + Vector3(0, 0.03, 0)
	if dressing:
		(dressing.get_node("Dust") as Node3D).position = center + Vector3(0, 2.2, 0)
	collection_ring.scale = Vector3.ONE * (1.0 + game.state.level("magnet") * 0.2)
	var cam_mode: String = game.camera_shot_mode if "camera_shot_mode" in game else ""
	if cam_mode == "overview":
		camera.fov = 48
		camera.position = Vector3(0.0, 48.0, 38.0)
		camera.look_at(Vector3(0.0, 0.0, -2.0))
	elif cam_mode == "boundary_north":
		camera.position = Vector3(-16.0, 9.5, -10.5)
		camera.look_at(Vector3(-24.0, 1.4, -24.5))
	elif cam_mode == "boundary_south":
		camera.position = Vector3(18.0, 9.5, 11.5)
		camera.look_at(Vector3(24.0, 1.0, 24.2))
	else:
		# The camera trails slightly, so a dash visibly leaps ahead. Large jumps snap.
		if camera_center.distance_to(center) > 5.0:
			camera_center = center
		else:
			camera_center = camera_center.lerp(center, 1.0 - exp(-CAMERA_FOLLOW * get_process_delta_time()))
		camera.position = camera_center + Vector3(6, 15.5, 10.3)
		camera.look_at(camera_center + Vector3(0, 0.7, 0))
		if game.shake_enabled and game.shake > 0.0:
			camera.position += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * game.shake * 0.05
	swarm.update_swarm(boot_enemies if booting() else game.enemies, game.player, get_process_delta_time())
	sync_nodes(projectile_nodes, game.bullets.size() if OS.has_feature("mobile") else mini(game.bullets.size(), MAX_PLAYER_PROJECTILES), "bullet")
	sync_nodes(crystal_nodes, game.crystals.size(), "crystal")
	sync_nodes(enemy_projectile_nodes, game.enemy_shots.size() if OS.has_feature("mobile") else mini(game.enemy_shots.size(), MAX_ENEMY_PROJECTILES), "enemy_bullet")
	if prewarm_frames == 0:
		boss_warning.visible = false
	for e in game.enemies:
		if e.kind == 3 and e.get("jump_warning", 0.0) > 0:
			boss_warning.position = Vector3(e.jump_target.x / 50.0, 0.02, e.jump_target.y / 50.0)
			boss_warning.visible = true
	if prewarm_frames == 0:
		markers.update(game)
	var trail_used := 0
	for i in range(mini(game.bullets.size(), projectile_nodes.size())):
		var p: Vector2 = game.bullets[i].pos
		var py: float = float(game.bullets[i].get("y", 0.5))
		projectile_nodes[i].position = Vector3(p.x / 50.0, py, p.y / 50.0)
		var is_plasma: bool = game.bullets[i].get("plasma", false)
		var is_rocket: bool = game.bullets[i].get("rocket", false) and not is_plasma
		var is_swarm: bool = not OS.has_feature("mobile") and game.bullets[i].get("visual", "") == "swarm"
		var is_turret: bool = not OS.has_feature("mobile") and game.bullets[i].get("visual", "") == "turret"
		projectile_nodes[i].get_child(0).visible = not is_plasma
		projectile_nodes[i].get_child(1).visible = not is_plasma
		projectile_nodes[i].get_node("PlasmaOrb").visible = is_plasma
		if projectile_nodes[i].has_node("PlasmaAura"):
			projectile_nodes[i].get_node("PlasmaCore").visible = is_plasma
			projectile_nodes[i].get_node("PlasmaAura").visible = is_plasma
		projectile_nodes[i].get_node("RocketBody").visible = is_rocket or is_swarm
		projectile_nodes[i].get_node("RocketNose").visible = is_rocket or is_swarm
		var velocity: Vector2 = game.bullets[i].vel
		projectile_nodes[i].rotation.y = atan2(velocity.x, velocity.y) + (0.0 if OS.has_feature("mobile") else PI)
		if not OS.has_feature("mobile"):
			projectile_nodes[i].scale = Vector3(0.8, 1.0, 0.8) if is_swarm else (Vector3(0.8, 1.0, 1.3) if is_turret else Vector3.ONE)
			var want_mat: Material = tracer_hot if is_turret else tracer
			if projectile_nodes[i].get_child(0).material_override != want_mat:
				projectile_nodes[i].get_child(0).material_override = want_mat
				projectile_nodes[i].get_child(1).material_override = want_mat
		if projectile_nodes[i].has_node("Smoke"):
			projectile_nodes[i].get_node("Smoke").emitting = is_rocket or is_swarm
		elif (is_rocket or is_swarm) and trail_used < rocket_trails.size():
			var trail: Node3D = rocket_trails[trail_used]
			trail.position = projectile_nodes[i].position + Vector3(velocity.x, 0, velocity.y).normalized() * -0.3
			trail.get_node("Fire").emitting = true
			trail.get_node("Smoke").emitting = true
			trail_used += 1
	for k in range(trail_used, rocket_trails.size()):
		rocket_trails[k].get_node("Fire").emitting = false
		rocket_trails[k].get_node("Smoke").emitting = false
	for i in range(mini(game.enemy_shots.size(), enemy_projectile_nodes.size())):
		var p: Vector2 = game.enemy_shots[i].pos
		enemy_projectile_nodes[i].position = Vector3(p.x / 50.0, 0.4, p.y / 50.0)
		var velocity: Vector2 = game.enemy_shots[i].vel
		enemy_projectile_nodes[i].rotation.y = atan2(velocity.x, velocity.y) + (0.0 if OS.has_feature("mobile") else PI)
	var spin := Time.get_ticks_msec() * 0.0016
	for i in range(game.crystals.size()):
		var p: Vector2 = game.crystals[i]
		# Scrap lifts off the floor towards the mech while it is pulled in.
		var lift := 1.0 - clampf(p.distance_to(game.player) / 90.0, 0.0, 1.0)
		crystal_nodes[i].position = Vector3(p.x / 50.0, lift * 0.7, p.y / 50.0)
		crystal_nodes[i].rotation.y = spin + p.x * 0.05
	var crate_count: int = mini(game.crates.size(), crate_nodes.size())
	for i in range(crate_nodes.size()):
		if prewarm_frames > 0 and i == 0:
			crate_nodes[i].visible = true
		else:
			crate_nodes[i].visible = i < crate_count
		if i < crate_count:
			var cp: Vector2 = game.crates[i]
			crate_nodes[i].position = Vector3(cp.x / 50.0, 0.08, cp.y / 50.0)
			crate_nodes[i].rotation.y = Time.get_ticks_msec() * 0.0012

# PC: fixed pool of rocket fire + smoke trail emitters, reused by the first
# MAX_ROCKET_TRAILS rockets/swarm missiles on screen.
func setup_rocket_trails() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.material = CombatEffects3D.soft_material(true)
	var fire_proc := ParticleProcessMaterial.new()
	fire_proc.direction = Vector3.UP
	fire_proc.spread = 25.0
	fire_proc.initial_velocity_min = 0.1
	fire_proc.initial_velocity_max = 0.5
	fire_proc.gravity = Vector3.ZERO
	fire_proc.scale_min = 0.5
	fire_proc.scale_max = 0.7
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1.0))
	shrink.add_point(Vector2(1, 0.2))
	var shrink_tex := CurveTexture.new()
	shrink_tex.curve = shrink
	fire_proc.scale_curve = shrink_tex
	fire_proc.color_ramp = CombatEffects3D.fade_ramp(Color(1.0, 0.7, 0.25, 1.0), Color(1.0, 0.3, 0.04, 0.8))
	var smoke_quad := QuadMesh.new()
	smoke_quad.size = Vector2.ONE
	smoke_quad.material = CombatEffects3D.soft_material(false)
	var smoke_proc := ParticleProcessMaterial.new()
	smoke_proc.direction = Vector3.UP
	smoke_proc.spread = 30.0
	smoke_proc.initial_velocity_min = 0.2
	smoke_proc.initial_velocity_max = 0.6
	smoke_proc.gravity = Vector3(0, 0.5, 0)
	smoke_proc.scale_min = 0.35
	smoke_proc.scale_max = 0.55
	smoke_proc.scale_curve = CombatEffects3D.grow_curve()
	smoke_proc.color_ramp = CombatEffects3D.fade_ramp(Color(0.4, 0.38, 0.36, 0.5), Color(0.22, 0.21, 0.2, 0.35))
	for i in range(MAX_ROCKET_TRAILS):
		var holder := Node3D.new()
		add_child(holder)
		var fire := GPUParticles3D.new()
		fire.name = "Fire"
		fire.process_material = fire_proc
		fire.draw_pass_1 = quad
		fire.amount = ROCKET_FIRE_PARTICLES
		fire.lifetime = 0.28
		fire.emitting = false
		fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(fire)
		var smoke := GPUParticles3D.new()
		smoke.name = "Smoke"
		smoke.process_material = smoke_proc
		smoke.draw_pass_1 = smoke_quad
		smoke.amount = ROCKET_SMOKE_PARTICLES
		smoke.lifetime = 0.8
		smoke.emitting = false
		smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(smoke)
		rocket_trails.append(holder)
