extends SceneTree

func _initialize() -> void:
	call_deferred("run_tests")

func run_tests() -> void:
	for model in ["gatling_body", "gatling_barrels", "missile_pod", "laser", "flamer", "tesla", "flak", "autocannon", "railgun", "siege_mortar", "shell", "scout_drone", "scout_rotor", "shield_gen", "saw_arm", "saw_blade", "thruster", "radar_base", "radar_dish", "sensor", "cooler", "magnet", "armor", "armor_plate", "hauler", "cargo", "crystal_big", "repair_kit", "tesla_coil", "cryo", "mine", "mine_rack", "disc_launcher", "disc", "battery", "repair_unit", "breaker", "spikes"]:
		assert(ComicLook.mesh(model) != null, "Missing weapon " + model)
	var robot := Robot3D.new()
	root.add_child(robot)
	robot.state = UpgradeState.new()
	for id in ["minigun", "laser", "turret", "rocket", "drone", "shield"]:
		robot.definitions[id] = load("res://data/" + id + ".tres")
		robot.state.upgrade(id)
	robot.refresh()
	var expected := {"minigun": "right_arm", "laser": "left_arm", "turret": "left_shoulder", "rocket": "right_shoulder", "drone": "back", "shield": "back"}
	for module in robot.parts.get_children():
		var id: String = module.get_meta("module_id")
		assert(module.get_node_or_null("asset_" + id) != null)
		assert(module.get_meta("socket") == expected[id])
		var socket: Marker3D = robot.sockets[module.get_meta("socket")]
		assert(module.position.distance_to(robot.to_local(socket.global_position)) < 0.4)
	assert(robot.sockets["right_arm"].get_parent() == robot.chassis["forearm_r"])
	assert(robot.sockets["left_arm"].get_parent() == robot.chassis["forearm_l"])
	assert(robot.sockets["back"].get_parent() == robot.chassis["torso"])
	robot.state = UpgradeState.new()
	robot.definitions = {"swarm": load("res://data/swarm.tres")}
	robot.state.upgrade("swarm")
	robot.refresh()
	assert(robot.parts.get_child_count() == 2)
	var swarm_sockets := []
	for module in robot.parts.get_children(): swarm_sockets.append(module.get_meta("socket"))
	assert("left_shoulder" in swarm_sockets and "right_shoulder" in swarm_sockets)
	# All modules build without primitive MeshInstance3D nodes at level 5.
	var all_ids := ["minigun", "laser", "rocket", "turret", "drone", "shield", "swarm", "flamethrower", "plasma", "thruster", "armor", "magnet", "cooldown", "radar", "sensor", "saw", "autocannon", "railgun", "mortar", "titan_cannon", "gauss", "barrage", "tesla", "cryo", "mines", "disc", "battery", "repair", "breaker", "spikes", "storm", "blizzard", "minefield", "buzzstorm"]
	var mod_script := load("res://scripts/module_visual_3d.gd")
	for id in all_ids:
		var m: Node3D = mod_script.new()
		root.add_child(m)
		m.build(id, 5, robot.gear)
		_assert_no_primitives(m, id)
		m.free()
	robot.free()
	print("Module assets and sockets passed")
	quit()

func _assert_no_primitives(node: Node, module_id: String) -> void:
	if node is MeshInstance3D:
		var mesh := (node as MeshInstance3D).mesh
		assert(not (mesh is BoxMesh or mesh is CylinderMesh or mesh is SphereMesh or mesh is PrismMesh), "Primitive mesh found in module " + module_id)
	for child in node.get_children():
		_assert_no_primitives(child, module_id)
