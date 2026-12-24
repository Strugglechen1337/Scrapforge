extends SceneTree

func _initialize() -> void:
	call_deferred("run_tests")

func run_tests() -> void:
	var robot := Robot3D.new()
	root.add_child(robot)
	for part in ["torso", "head", "shoulder_l", "shoulder_r", "upper_arm_l", "upper_arm_r", "forearm_l", "forearm_r", "thigh_l", "thigh_r", "shin_l", "shin_r", "foot_l", "foot_r"]:
		assert(robot.chassis.get(part) is MeshInstance3D, "Missing part: " + part)
	for socket in ["left_arm", "right_arm", "left_shoulder", "right_shoulder", "head", "back", "legs", "core"]:
		assert(robot.sockets.get(socket) is Marker3D, "Missing socket: " + socket)
	for skin_id in ["standard", "red", "green", "yellow", "blue", "desert", "hazard", "arctic", "blackops"]:
		var s := load("res://data/skins/%s.tres" % skin_id) as SkinDefinition
		robot.set_skin(s)
		assert(robot.body_material.get_shader_parameter("paint") == s.armor_color)
		assert(robot.body_material.get_shader_parameter("accent") == s.accent_color)
		assert(robot.body_material.get_shader_parameter("camo_amount") == (s.camo_amount if s.camouflage else 0.0))
	# Every chassis has the same skeleton, so weapons and animation fit all of them.
	for id in ChassisCatalog.CHASSIS_IDS:
		robot.set_chassis(id)
		assert(robot.chassis.size() == 14 and robot.sockets.size() == 8, "Incomplete chassis: " + id)
		assert(robot.chassis["shin_l"].get_parent() == robot.chassis["thigh_l"])
		assert(robot.chassis["foot_l"].get_parent() == robot.chassis["shin_l"])
	robot.free()
	print("Colossus parts, sockets and paint passed")
	quit()
