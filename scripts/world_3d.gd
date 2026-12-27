extends Node3D
class_name ScrapWorld3D

const MAX_ROCKET_TRAILS := 24
const SMOKING := ["rocket", "swarm", "shell"]
const ROCKET_FIRE_PARTICLES := 10
const ROCKET_SMOKE_PARTICLES := 24

var game: Node
var lighting: Dictionary
var robot: Robot3D
var camera: Camera3D
const CAMERA_FOLLOW := 13.0
## Where the camera stands, seen from the player.
const VIEW := Vector3(6, 15.5, 10.3)
## Seconds the camera looks ahead of the walk. Makes up for most of its lag.
const CAMERA_LEAD := 0.11
const MECH_SIZE := 1.3
## Sun, ambient light, sky and rim light per arena.
var camera_center := Vector3.ZERO
var entities: Node3D
var enemy_nodes: Array[Node3D] = []
var projectile_nodes: Array[Node3D] = []
var crystal_nodes: Array[Node3D] = []
var applied_arena_id := ""
var enemy_projectile_nodes: Array[Node3D] = []
var swarm: EnemySwarm3D
var effects_3d: CombatEffects3D
## Fires that last. Null on phones without the full renderer.
var blaze: Blaze3D
## 0 to 1 while the camera moves in on a fallen pilot.
var farewell := 0.0
var markers: FloorMarkers3D
var pickups: Pickups3D
## Broken enemies, and what the arena throws at everyone.
var wrecks: Wrecks3D
var hazards_view: Hazards3D
var nuke_view: Nuke3D
var allies_view: Allies3D
var collection_ring: MeshInstance3D
var hangar_stage: Node3D
var hangar_robot: Robot3D
var menu_state := UpgradeState.new()
var hangar_angle := -0.45
## The part of the stage that is put together again when the base grows.
var base_set: Node3D
var base_key := ""
var applied_skin_id := ""
var metal := StandardMaterial3D.new()
var red := StandardMaterial3D.new()
var ruby := StandardMaterial3D.new()
var ruby_halo := StandardMaterial3D.new()
var cyan := StandardMaterial3D.new()
var orange := StandardMaterial3D.new()
var tracer := StandardMaterial3D.new()
var plasma_glow := StandardMaterial3D.new()
var soot := StandardMaterial3D.new()
var enemy_orb_mesh = SphereMesh.new()
var enemy_halo_mesh = SphereMesh.new()
var bullet_core_mesh = BoxMesh.new()
var bullet_tail_mesh = BoxMesh.new()
var plasma_orb_mesh = SphereMesh.new()
var smoke_mesh := SphereMesh.new()
var smoke_process := ParticleProcessMaterial.new()
var rocket_trails: Array[Node3D] = []
var rounds: Rounds3D
var missile_mesh: Mesh = ComicLook.mesh("missile")
var shell_mesh: Mesh = ComicLook.mesh("shell")
var elapsed := 0.0
var camera_speed := Vector3.ZERO
var prewarm_frames := 2
var boot_until := 0
var boot_enemies: Array = []
var stage_lit := -1
var small_things: ShaderMaterial
var city_view: CityRuins3D
var impacts: Impacts3D
var stage: BodyStage3D
var bolts: Bolts3D:
	get: return stage.bolts
var player_light: OmniLight3D
var hangar_pilot: Pilot3D
var portraits: Portraits3D
var outline: MeshInstance3D

func _ready() -> void:
	small_things = ComicLook.shader_material("comic", {"glow": 0.8, "glow_tint": Color(0.35, 0.72, 1.0), "rust": 0.05, "detail": 3.0})
	metal.albedo_color = Color("30343d")
	metal.metallic = 0.6
	metal.roughness = 0.7
	metal.albedo_texture = load("res://assets/third_party/ambientcg/MetalPlates001/MetalPlates001_1K-JPG_Color.jpg")
	metal.normal_enabled = true
	metal.normal_texture = load("res://assets/third_party/ambientcg/MetalPlates001/MetalPlates001_1K-JPG_NormalGL.jpg")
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
	if not ComicLook.lite():
		soot.albedo_color = Color(0.32, 0.30, 0.28, 0.35)
		soot.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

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

	if not ComicLook.lite():
		rounds = Rounds3D.new()
		add_child(rounds)
		rounds.prewarm()
		setup_rocket_trails()
	lighting = ScrapEnvironment3D.build(self, OS.has_feature("mobile"), game.graphics_quality)
	camera = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = 40
	# Nothing is ever this close. A larger value keeps thin layers on the floor apart on phones.
	camera.near = 0.3
	camera.position = VIEW
	add_child(camera)
	camera.look_at(Vector3(0, 0.7, 0))
	robot = Robot3D.new()
	robot.size = MECH_SIZE
	add_child(robot)
	player_light = OmniLight3D.new()
	player_light.position = Vector3(-0.8, 2.2, 1.2)
	player_light.light_color = Color("dae6ff") if OS.has_feature("mobile") else Color("fff2df")
	player_light.light_energy = 2.8 if OS.has_feature("mobile") else 1.1
	player_light.omni_range = 4.5
	player_light.light_cull_mask = 2
	add_child(player_light)
	stage = BodyStage3D.new()
	stage.name = "Bodies"
	stage.world = self
	add_child(stage)
	collection_ring = MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = 1.15
	ring.outer_radius = 1.18
	collection_ring.mesh = ring
	collection_ring.material_override = cyan
	if not ComicLook.lite():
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
	impacts = Impacts3D.new()
	impacts.name = "Impacts"
	add_child(impacts)
	effects_3d = CombatEffects3D.new()
	add_child(effects_3d)
	if not ComicLook.lite():
		blaze = Blaze3D.new()
		add_child(blaze)
		effects_3d.blaze = blaze
	wrecks = Wrecks3D.new()
	wrecks.effects = effects_3d
	add_child(wrecks)
	hazards_view = Hazards3D.new()
	hazards_view.world = self
	add_child(hazards_view)
	pickups = Pickups3D.new()
	add_child(pickups)
	nuke_view = Nuke3D.new()
	add_child(nuke_view)
	markers = FloorMarkers3D.new()
	add_child(markers)
	allies_view = Allies3D.new()
	add_child(allies_view)

	# Pre-allocate object pools for projectiles and crystals so combat never stalls on allocations.
	if ComicLook.lite():
		sync_nodes(projectile_nodes, 48, "bullet")
		sync_nodes(enemy_projectile_nodes, 36, "enemy_bullet")
	sync_nodes(crystal_nodes, 128, "crystal")
	if not projectile_nodes.is_empty():
		projectile_nodes[0].visible = true
		if projectile_nodes[0].has_node("Smoke"):
			projectile_nodes[0].get_node("Smoke").emitting = true
	if not enemy_projectile_nodes.is_empty():
		enemy_projectile_nodes[0].visible = true
	if not crystal_nodes.is_empty():
		crystal_nodes[0].visible = true
	for id in ["minigun", "rocket", "armor", "saw"]:
		for n in range(3 if id != "armor" else 2):
			menu_state.upgrade(id)
	build_hangar_stage()
	apply_quality(game.graphics_quality)
	if not ComicLook.lite() and DisplayServer.get_name() != "headless" and game.get("mode") == "menu":
		boot_until = Engine.get_frames_drawn() + 8
		for kind in EnemySwarm3D.SIZES.size():
			if kind not in EnemySwarm3D.BOSSES:
				boot_enemies.append(RunSimulation.make_enemy(kind, Vector2(kind * 70 - 140, 90)))
	if OS.has_feature("mobile"):
		disable_environment_shadows(self)
	else:
		outline = ComicLook.outline()
		add_child(outline)

## Whatever the player moves right now: mech, pilot or tank.
## The run is over because the pilot fell: the last look stays on the battlefield.
func pilot_fell() -> bool:
	return game != null and game.mode == "end" and game.hp <= 0.0 and game.pilot.on_foot() and not game.endless


func actor() -> Node3D:
	return stage.actor()


func change_body() -> void:
	stage.change_body()


func disable_environment_shadows(node: Node) -> void:
	if node is Robot3D or node is Pilot3D:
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
		update_base()
	hangar_robot = Robot3D.new()
	hangar_stage.add_child(hangar_robot)
	hangar_robot.animation.pause()
	hangar_robot.animation.seek(0.18, true)
	hangar_pilot = Pilot3D.new()
	hangar_pilot.size = BodyStage3D.PILOT_SIZE / MECH_SIZE
	hangar_pilot.showing = true
	hangar_pilot.helmeted = false
	hangar_stage.add_child(hangar_pilot)
	portraits = Portraits3D.new(hangar_stage)
	add_child(portraits)
	if not OS.has_feature("mobile"):
		return
	var key_light := OmniLight3D.new()
	key_light.position = Vector3(-1.4, 2.5, 2.4)
	key_light.light_color = Color("fff0e0")
	key_light.light_energy = 1.1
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

func update_base() -> void:
	var key := HangarSet.signature(game.progress) + "|" + applied_skin_id
	if key == base_key:
		return
	base_key = key
	if is_instance_valid(base_set):
		hangar_stage.remove_child(base_set)
		base_set.queue_free()
	base_set = Node3D.new()
	base_set.name = "Base"
	hangar_stage.add_child(base_set)
	HangarSet.build(base_set, game.progress, robot.skin if is_instance_valid(robot) else null)

## The pilot stands next to the machine; in front of it while the pilot is being fitted out.
func _show_pilot() -> void:
	var progress: ProgressState = game.progress
	hangar_pilot.dress(PilotCatalog.model(progress.selected_pilot), progress.outfit())
	var close: bool = game.mode == "hangar" and game.hangar_tab == "pilot"
	hangar_pilot.visible = game.mode != "end"
	# Beside the mech and clear of its arms, but inside the picture on narrow screens too.
	var wide := get_viewport().get_visible_rect().size
	var room := clampf((wide.x / maxf(wide.y, 1.0) - 1.6) / 0.178, 0.0, 1.0)
	hangar_pilot.position = Vector3(-0.04, 0.0, 1.15) if close else (Vector3(1.02, 0.0, 1.05) if game.mode == "hangar" else Vector3(lerpf(0.79, 0.90, room), 0.0, 0.84))
	hangar_pilot.rotation.y = 0.22 + 0.10 * sin(Time.get_ticks_msec() * 0.0004) if close else -0.30
	if game.mode in ["mutations", "daily"]:
		hangar_pilot.position = Portraits3D.ASIDE
		hangar_pilot.rotation.y = -0.45 + 0.14 * sin(Time.get_ticks_msec() * 0.0005)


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
				gem.name = "Crystal"
				gem.mesh = ComicLook.mesh("crystal")
				gem.material_override = small_things
				gem.rotation.y = float(nodes.size()) * 2.4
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
				r_body.mesh = missile_mesh
				r_body.material_override = small_things
				r_body.position = Vector3(0, 0.3, 0)
				r_body.scale = Vector3.ONE * 1.35
				r_body.rotation.y = PI
				r_body.visible = false
				r_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(r_body)
				add_smoke(node)
				var plasma_orb := MeshInstance3D.new()
				plasma_orb.name = "PlasmaOrb"
				plasma_orb.mesh = plasma_orb_mesh
				plasma_orb.material_override = plasma_glow
				plasma_orb.position.y = 0.3
				plasma_orb.visible = false
				plasma_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(plasma_orb)
		nodes.append(node)
	for i in range(nodes.size()):
		nodes[i].visible = i < count
		if kind == "bullet" and i >= count and nodes[i].has_node("Smoke"):
			nodes[i].get_node("Smoke").emitting = false

func add_smoke(node: Node3D) -> void:
	var smoke: Variant = CPUParticles3D.new() if ComicLook.lite() else GPUParticles3D.new()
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
	smoke.amount = 4 if ComicLook.lite() else ROCKET_SMOKE_PARTICLES
	smoke.lifetime = 0.5
	smoke.emitting = false
	node.add_child(smoke)

func apply_arena(arena_id: String) -> void:
	if applied_arena_id == arena_id:
		return
	applied_arena_id = arena_id
	stage_lit = -1
	if city_view:
		remove_child(city_view)
		city_view.queue_free()
	city_view = CityRuins3D.new()
	city_view.name = "CityRuins"
	city_view.site = ArenaCatalog.site(arena_id)
	city_view.blaze = blaze
	add_child(city_view)
	var cfg: Dictionary = ArenaCatalog.get_def(arena_id)
	var env: Environment = lighting["environment"]
	env.fog_light_color = cfg["fog_color"]
	env.ambient_light_color = cfg["ambient_tint"]
	lighting["sun"].light_color = cfg["sun_color"]


## Everything the graphics setting controls on PC: post effects, shadows, anti-aliasing.
func apply_quality(quality: String) -> void:
	if OS.has_feature("mobile"):
		# Glow and shadows are what some phone drivers get wrong, so both can be switched off.
		lighting.environment.glow_enabled = quality == "hoch"
		lighting.sun.shadow_enabled = quality != "niedrig"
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
	var look: int = game.progress.base_stage if in_hangar else 0
	if OS.has_feature("mobile") or stage_lit == look:
		return
	stage_lit = look
	var outside := look == 1
	var cfg: Dictionary = ArenaCatalog.get_def(applied_arena_id)
	var env: Environment = lighting["environment"]
	lighting["sun"].light_energy = (0.55 if outside else 0.12) if in_hangar else cfg["sun"]
	lighting["sun"].rotation_degrees = Vector3(-55, -35, 0) if in_hangar else Vector3(-48, -38, 0)
	lighting["rim"].visible = not in_hangar
	lighting["rim"].light_energy = cfg["rim"]
	env.background_mode = Environment.BG_SKY if in_hangar else Environment.BG_COLOR
	env.background_color = cfg["fog_color"]
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY if in_hangar else Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = 0.75 if in_hangar else cfg["ambient"]
	env.background_energy_multiplier = (0.45 if outside else 0.14) if in_hangar else 0.3
	# The view from above fits one shadow map; a second split would draw the whole swarm twice.
	lighting["sun"].directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if in_hangar and game.graphics_quality != "niedrig" else DirectionalLight3D.SHADOW_ORTHOGONAL
	lighting["sun"].directional_shadow_max_distance = 45.0 if in_hangar else 38.0
	env.volumetric_fog_enabled = in_hangar and game.graphics_quality == "hoch"
	env.volumetric_fog_density = 0.012
	env.tonemap_exposure = 1.18 if in_hangar else 1.0
	# Haze swallows what lies behind the playfield.
	env.fog_enabled = not in_hangar
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = cfg["fog"].x
	env.fog_depth_end = cfg["fog"].y
	env.fog_density = 0.85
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
		robot.set_chassis(game.pilot.wreck.body if not game.pilot.wreck.is_empty() and not game.pilot.wreck.tank else (game.progress.body() if game.pilot.phase == PilotRun.SEATED else robot.chassis_id))
	if is_instance_valid(hangar_robot):
		hangar_robot.set_chassis(chassis_id)
	apply_arena(game.progress.selected_arena)
	var in_hangar: bool = game.mode in ["menu", "hangar", "settings", "end", "credits", "unlocks", "mutations", "daily"]
	if booting():
		# Behind the start cover: draw the arena with one of everything, so all pipelines exist
		# before the first fight and nothing stutters or flashes up later.
		in_hangar = false
	var last_look := pilot_fell()
	if last_look:
		in_hangar = false
	else:
		farewell = 0.0
	set_stage_light(in_hangar)
	if is_instance_valid(hangar_stage):
		hangar_stage.visible = in_hangar
		hangar_robot.set_process(in_hangar)
		if in_hangar:
			_show_pilot()
	portraits.run(game.mode in ["mutations", "daily"], chassis_id)
	stage.visible = not in_hangar
	player_light.visible = not in_hangar
	if in_hangar:
		robot.visible = false
		if stage.pilot:
			stage.pilot.visible = false
	collection_ring.visible = not in_hangar
	entities.visible = not in_hangar and not last_look
	swarm.visible = not in_hangar and not last_look
	effects_3d.visible = not in_hangar
	nuke_view.visible = not in_hangar
	wrecks.visible = not in_hangar
	hazards_view.visible = not in_hangar
	allies_view.visible = not in_hangar and not last_look
	if city_view:
		city_view.visible = not in_hangar
	markers.visible = not in_hangar and not last_look
	collection_ring.visible = collection_ring.visible and not last_look
	if in_hangar:
		update_base()
		if game.mode != "end":
			menu_state.levels = {} if game.mode == "hangar" and game.hangar_tab == "pilot" else ChassisCatalog.show_gear(chassis_id)
		hangar_robot.definitions = game.definitions
		hangar_robot.state = game.pilot.mech_state(game) if game.mode == "end" else menu_state
		# After a defeat the wreck stands on the platform.
		hangar_robot.destroyed = game.mode == "end" and (game.hp <= 0.0 or game.pilot.phase != PilotRun.SEATED)
		hangar_robot.refresh()
		hangar_angle += delta * 0.42
		hangar_robot.rotation.y = hangar_angle
		# Behind the pilot the mech stands back and unarmed, so nothing sticks out behind the head.
		var backdrop: bool = game.mode == "hangar" and game.hangar_tab == "pilot"
		hangar_robot.position = Vector3(0.0, 0.0, -1.7) if backdrop else Vector3.ZERO
		if backdrop:
			hangar_robot.rotation.y = -0.30
		if game.mode in ["menu", "settings", "credits", "unlocks", "mutations", "daily"]:
			# On the title picture the mech stands turned towards the plate and only sways a little.
			hangar_robot.rotation.y = -0.42 + 0.10 * sin(Time.get_ticks_msec() * 0.0005)
		hangar_robot.update_parts()
		var base_pos := hangar_stage.position
		camera.fov = 35
		if game.mode == "end":
			camera.position = base_pos + Vector3(2.05, 2.0, 7.8)
			camera.look_at(base_pos + Vector3(2.05, 1.00, 0.0))
		elif game.mode == "hangar" and game.hangar_tab == "pilot":
			camera.position = base_pos + Vector3(-0.04, 0.78, 3.75)
			camera.look_at(base_pos + Vector3(-0.04, 0.50, 0.0))
		elif game.mode == "hangar":
			camera.position = base_pos + Vector3(-0.08, 1.55, 7.2)
			camera.look_at(base_pos + Vector3(-0.08, 0.98, 0.0))
		else:
			camera.position = base_pos + Vector3(-0.68, 1.02, 4.30)
			camera.look_at(base_pos + Vector3(-0.62, 1.06, 0.0))
		if blaze:
			blaze.commit(camera.position)
		return
	camera.fov = 40
	robot.state = game.pilot.mech_state(game)
	robot.definitions = game.definitions
	var center := Vector3(game.player.x / 50.0, 0, game.player.y / 50.0)
	stage.update(delta)
	player_light.position = center + Vector3(-0.8, 2.2, 1.2)
	collection_ring.position = center + Vector3(0, 0.03, 0)
	collection_ring.scale = Vector3.ONE * (1.0 + game.state.level("magnet") * 0.2) * (0.7 if game.pilot.on_foot() else 1.0)
	collection_ring.visible = not game.pilot.falling() and not last_look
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
			camera_speed = Vector3.ZERO
		else:
			var lead := Vector3(game.move_vel.x, 0, game.move_vel.y) / 50.0 * CAMERA_LEAD
			var follow := Springs.damp(camera_center, camera_speed, center + lead, CAMERA_FOLLOW, delta)
			camera_center = follow[0]
			camera_speed = follow[1]
		camera.position = camera_center + VIEW * stage.zoom
		camera.look_at(camera_center + Vector3(0, 0.7, 0))
		if game.shake_enabled and game.shake > 0.0:
			camera.position += camera.basis * Vector3(game.shake_offset.x, game.shake_offset.y, 0) * 0.05
		camera.position += Vector3(game.kick.x, 0, game.kick.y) / 50.0
		if last_look:
			# Closes in on the pilot, who stays in the free part of the picture left of the report.
			farewell = lerpf(farewell, 1.0, 1.0 - exp(-2.2 * minf(delta, 0.05)))
			var wide := get_viewport().get_visible_rect().size
			var far := lerpf(VIEW.length() * stage.zoom, 4.6, farewell)
			var aside := tan(deg_to_rad(camera.fov * 0.5)) * far * wide.x / maxf(wide.y, 1.0) * 0.56 * farewell
			camera.position = center + Vector3(0, 0.35, 0) + VIEW.normalized().lerp(Vector3(0.36, 0.62, 0.70), farewell).normalized() * far
			camera.look_at(center + Vector3(0, 0.35, 0))
			camera.position += camera.basis.x * aside
	if city_view and city_view.visible:
		impacts.update(game.city, Vector2(camera_center.x, camera_center.z), delta)
		city_view.update(game.city, Vector2(camera_center.x, camera_center.z), delta)
	RenderingServer.global_shader_parameter_set(&"hero", Vector3(game.player.x / 50.0, 0.45 if game.pilot.phase == PilotRun.FOOT else 1.0, game.player.y / 50.0))
	swarm.machine = game.ride.machine(game) if game.ride.offered() or game.ride.riding() else {}
	swarm.camp = game.allies.camp
	actor().set_heat(1.0 if game.combo.hot() else maxf(0.0, game.combo.heat - 0.5) * 1.4)
	swarm.update_swarm(boot_enemies if booting() else game.enemies, game.player, get_process_delta_time())
	sync_nodes(crystal_nodes, game.crystals.size(), "crystal")
	if game.mode in ["playing", "end"]:
		wrecks.advance(delta)
	hazards_view.update(game, delta)
	if prewarm_frames == 0:
		markers.update(game)
		allies_view.update(game, delta)
		stage.gadgets.update(game, delta)
	if ComicLook.lite():
		update_plain_projectiles()
	elif prewarm_frames == 0 and not booting():
		rounds.update(game.bullets, game.enemy_shots)
		update_rocket_trails()
	var spin := Time.get_ticks_msec() * 0.0016
	for i in range(game.crystals.size()):
		var p: Vector2 = game.crystals[i]
		# Scrap lifts off the floor towards the mech while it is pulled in.
		var lift := 1.0 - clampf(p.distance_to(game.player) / 90.0, 0.0, 1.0)
		crystal_nodes[i].position = Vector3(p.x / 50.0, lift * 0.7, p.y / 50.0)
		crystal_nodes[i].rotation.y = spin + p.x * 0.05
	if prewarm_frames == 0:
		pickups.update(game, get_process_delta_time())
		nuke_view.update(game)
	if blaze:
		blaze.commit(camera.position)

# PC: fixed pool of rocket fire + smoke trail emitters, reused by the first
# MAX_ROCKET_TRAILS rockets/swarm missiles on screen.
func update_rocket_trails() -> void:
	# A missile keeps its smoke trail for its whole flight.
	var taken := {}
	for bullet in game.bullets:
		if bullet.has("trail"):
			taken[bullet.trail] = true
	for bullet in game.bullets:
		if Rounds3D.kind_of(bullet) not in SMOKING:
			continue
		if not bullet.has("trail"):
			for k in rocket_trails.size():
				if not taken.has(k):
					taken[k] = true
					bullet["trail"] = k
					break
		if bullet.has("trail"):
			var back: Vector2 = bullet.vel.normalized() * -0.45
			rocket_trails[bullet.trail].position = Vector3(bullet.pos.x / 50.0 + back.x, float(bullet.get("y", Rounds3D.HEIGHT)), bullet.pos.y / 50.0 + back.y)
	for k in rocket_trails.size():
		var burning := taken.has(k)
		rocket_trails[k].get_node("Fire").emitting = burning
		rocket_trails[k].get_node("Smoke").emitting = burning


## The simple shapes for devices without the full renderer.
func update_plain_projectiles() -> void:
	sync_nodes(projectile_nodes, game.bullets.size(), "bullet")
	sync_nodes(enemy_projectile_nodes, game.enemy_shots.size(), "enemy_bullet")
	for i in game.bullets.size():
		var bullet: Dictionary = game.bullets[i]
		var node := projectile_nodes[i]
		var kind := Rounds3D.kind_of(bullet)
		var is_plasma := kind in ["plasma", "orb"]
		var is_missile := kind in SMOKING
		node.position = Vector3(bullet.pos.x / 50.0, float(bullet.get("y", 0.5)), bullet.pos.y / 50.0)
		node.rotation.y = atan2(bullet.vel.x, bullet.vel.y)
		node.get_node("Core").visible = not is_plasma and not is_missile
		node.get_node("Tail").visible = not is_plasma and not is_missile
		node.get_node("PlasmaOrb").visible = is_plasma
		var body: MeshInstance3D = node.get_node("RocketBody")
		body.visible = is_missile
		body.mesh = shell_mesh if kind == "shell" else missile_mesh
		node.get_node("Smoke").emitting = is_missile
	for i in game.enemy_shots.size():
		var shot: Dictionary = game.enemy_shots[i]
		enemy_projectile_nodes[i].position = Vector3(shot.pos.x / 50.0, 0.4, shot.pos.y / 50.0)
		enemy_projectile_nodes[i].rotation.y = atan2(shot.vel.x, shot.vel.y)


func setup_rocket_trails() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.8
	quad.material = ComicLook.shader_material("lick")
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
	smoke_quad.material = ComicLook.shader_material("puff", {"opacity": 0.7})
	var smoke_proc := ParticleProcessMaterial.new()
	smoke_proc.direction = Vector3.UP
	smoke_proc.spread = 30.0
	smoke_proc.initial_velocity_min = 0.2
	smoke_proc.initial_velocity_max = 0.6
	smoke_proc.gravity = Vector3(0, 0.5, 0)
	smoke_proc.scale_min = 0.6
	smoke_proc.scale_max = 0.85
	smoke_proc.scale_curve = CombatEffects3D.grow_curve()
	smoke_proc.color_ramp = CombatEffects3D.fade_ramp(Color(0.80, 0.77, 0.74, 0.85), Color(0.62, 0.60, 0.58, 0.5))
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
		smoke.lifetime = 1.15
		smoke.emitting = false
		smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		holder.add_child(smoke)
		rocket_trails.append(holder)
