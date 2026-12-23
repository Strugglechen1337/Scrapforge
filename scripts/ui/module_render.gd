class_name ModuleRender
extends RefCounted
## Product shots of the real module models for cards and HUD slots (PC only).
## Every module gets one small viewport that renders exactly once.

const SIZE := Vector2i(320, 224)
static var views := {}


static func available() -> bool:
	return not OS.has_feature("mobile") and DisplayServer.get_name() != "headless"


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
	env.ambient_light_energy = 0.9
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	return env


static func _material(color: Color, metallic: float, roughness: float, emission := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metallic
	m.roughness = roughness
	if emission > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emission
	return m


static func _build(parent: Node, id: String, definition: UpgradeDefinition, env: Environment) -> void:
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
	for entry in [[Vector3(-42, -38, 0), Color("fff1e0"), 2.6], [Vector3(-12, 150, 0), Color("9fd0ff"), 2.4]]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = entry[0]
		sun.light_color = entry[1]
		sun.light_energy = entry[2]
		view.add_child(sun)
	var module: Node3D = definition.visual_script.new()
	view.add_child(module)
	parent.add_child(view)
	module.build(id, 1 if UpgradeState.EVOLUTIONS.has(id) else 3, _material(Color("8d8a84"), 0.2, 0.55), _material(Color("222b35"), 0.7, 0.42), _material(Color("ff620d"), 0.0, 0.5, 1.6), _material(Color("e97220"), 0.1, 0.55))
	module.set_process(false)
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
	views[id] = view
