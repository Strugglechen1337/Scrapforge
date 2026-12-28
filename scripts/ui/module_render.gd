class_name ModuleRender
extends RefCounted
## Product shots of the real module models for cards and HUD slots (not on phones without Vulkan).
## Every module gets one small viewport that renders exactly once.

const SIZE := Vector2i(320, 224)
static var views := {}


static func available() -> bool:
	return RenderingServer.get_rendering_device() != null and DisplayServer.get_name() != "headless"


## A weapon in one of its paints, see WeaponMastery. Made when it is first asked for.
static func painted(parent: Node, id: String, definition: UpgradeDefinition, number: int) -> Texture2D:
	if number == 0 or not available():
		return texture(id)
	var key := "%s*%d" % [id, number]
	if not is_instance_valid(views.get(key)):
		_build(parent, id, definition, _studio(), number)
	return texture(key)


static func texture(id: String) -> Texture2D:
	var view: SubViewport = views.get(id)
	return view.get_texture() if is_instance_valid(view) else null


## One module per frame, so building the set never blocks the menu.
static func warm_up(parent: Node, definitions: Dictionary) -> void:
	if not available():
		return
	var world := _studio()
	for id: String in definitions:
		if is_instance_valid(views.get(id)):
			continue
		_build(parent, id, definitions[id], world)
		await parent.get_tree().process_frame
		if not is_instance_valid(parent):
			return


static func _studio() -> Environment:
	var env := Environment.new()
	var sky := Sky.new()
	var panorama := PanoramaSkyMaterial.new()
	panorama.panorama = load("res://assets/third_party/polyhaven/industrial_pipe_and_valve_01/industrial_pipe_and_valve_01_2k.hdr")
	sky.sky_material = panorama
	env.sky = sky
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.45
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	return env


## Bust of the mech for the combat display, rendered once per chassis and paint.
static func portrait(parent: Node, chassis: String, skin: Resource, progress: ProgressState = null) -> Texture2D:
	if not available():
		return null
	var on_foot := chassis == "pilot" and progress != null
	var key := "%s/%s" % [chassis, "%s_%s" % [progress.selected_pilot, progress.outfit()] if on_foot else skin.resource_path if skin else ""]
	if is_instance_valid(views.get(key)):
		return texture(key)
	var view := SubViewport.new()
	view.size = Vector2i(192, 192)
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var world := WorldEnvironment.new()
	world.environment = _studio()
	view.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, -38, 0)
	sun.light_color = Color("fff1e0")
	sun.light_energy = 1.6
	view.add_child(sun)
	parent.add_child(view)
	var from := Vector3(0.0, 1.75, 4.1)
	var to := Vector3(0.0, 1.62, 0.0)
	var figure: Node3D
	if on_foot:
		var someone := Pilot3D.new()
		figure = someone
		view.add_child(someone)
		someone.showing = true
		someone.dress(PilotCatalog.model(progress.selected_pilot), progress.outfit())
		from = Vector3(0.0, 1.68, 1.75)
		to = Vector3(0.0, 1.60, 0.0)
	elif PilotCatalog.is_tank(chassis):
		var tank := Tank3D.new()
		figure = tank
		view.add_child(tank)
		tank.build(chassis)
		from = Vector3(0.0, 2.6, 7.6)
		to = Vector3(0.0, 0.62, 0.0)
	else:
		var mech := Robot3D.new()
		figure = mech
		view.add_child(mech)
		if skin:
			mech.set_skin(skin)
		mech.set_chassis(chassis)
		# The titan is a head taller and needs a step back.
		var tall: float = ChassisCatalog.factor(chassis, "size")
		to.y *= tall
		from = Vector3(0.0, from.y * tall, from.z * tall * tall)
	figure.rotation.y = 0.45
	figure.set_process(false)
	var camera := Camera3D.new()
	camera.fov = 24
	view.add_child(camera)
	camera.position = from
	camera.look_at(to)
	views[key] = view
	return view.get_texture()


static func _build(parent: Node, id: String, definition: UpgradeDefinition, env: Environment, paint := 0) -> void:
	if not definition.visual_script:
		return
	var view := SubViewport.new()
	view.size = SIZE
	view.own_world_3d = true
	view.transparent_bg = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	var world := WorldEnvironment.new()
	world.environment = env
	view.add_child(world)
	for entry in [[Vector3(-42, -38, 0), Color("fff1e0"), 1.5], [Vector3(-12, 150, 0), Color("9fd0ff"), 1.0]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = entry[0]
		sun.light_color = entry[1]
		sun.light_energy = entry[2]
		view.add_child(sun)
	var module: Node3D = definition.visual_script.new()
	view.add_child(module)
	parent.add_child(view)
	module.build(id, 1, WeaponMastery.gear(null, UpgradeState.EVOLUTIONS.has(id), paint))
	module.set_process(false)
	# Drones pose above their dock instead of circling out of the picture.
	for i in module.orbiters.size():
		module.orbiters[i].position = Vector3(0, 0.34, 0)
		module.orbiters[i].visible = i == 0
	var box := AABB()
	var found := false
	for node in module.find_children("*", "MeshInstance3D", true, false):
		if not node.is_visible_in_tree() or node.mesh == null:
			continue
		var part: AABB = module.global_transform.affine_inverse() * node.global_transform * node.get_aabb()
		box = box.merge(part) if found else part
		found = true
	var camera := Camera3D.new()
	camera.fov = 24
	view.add_child(camera)
	var radius := maxf(box.size.length() * 0.5, 0.05)
	var center := box.get_center()
	camera.near = 0.01
	camera.position = center + Vector3(0.95, 0.62, 0.85).normalized() * radius / sin(deg_to_rad(12.0)) * 0.66
	camera.look_at(center)
	views[id if paint == 0 else "%s*%d" % [id, paint]] = view
