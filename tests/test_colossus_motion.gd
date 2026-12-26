extends SceneTree
## The walk: feet stand still on the ground while the body moves over them, on every mech.

const DT := 1.0 / 60.0
const SPEED := 3.8

func _initialize() -> void:
	call_deferred("run_tests")

func run_tests() -> void:
	for id: String in ChassisCatalog.CHASSIS_IDS:
		var robot := Robot3D.new()
		root.add_child(robot)
		robot.set_process(false)
		robot.state = UpgradeState.new()
		robot.set_chassis(id)
		var hip: float = robot.chassis["torso"].global_position.y
		# It faces +z and walks that way.
		for i in 60:
			robot.position.z += SPEED * DT
			robot._process(DT)
		var feet: Array = [robot.chassis["foot_l"], robot.chassis["foot_r"]]
		var before := [Vector3.ZERO, Vector3.ZERO]
		var steps := [0, 0]
		var was := [false, false]
		for i in 120:
			robot.position.z += SPEED * DT
			robot._process(DT)
			for f in 2:
				var at: float = robot.planted[f]
				var here: Vector3 = feet[f].global_position
				if at > 0.12 and at < 0.28:
					assert(here.distance_to(before[f]) < 0.01, "%s: standing foot slides %.3f m" % [id, here.distance_to(before[f])])
				before[f] = here
				if at < 0.5 and not was[f]:
					steps[f] += 1
				was[f] = at < 0.5
			assert(robot.planted[0] < 0.5 or robot.planted[1] < 0.5, "One foot always carries the mech")
			assert(minf(feet[0].global_position.y, feet[1].global_position.y) > 0.0)
		assert(steps[0] >= 2 and absi(steps[0] - steps[1]) <= 1, "%s walks with both legs %s" % [id, steps])
		# Shot to pieces it goes down on its knees, and a new run puts it back on its feet.
		robot.destroyed = true
		for i in 150:
			robot._process(DT)
		var scale_y := robot.global_basis.get_scale().y
		assert(robot.chassis["torso"].global_position.y < hip - 0.3 * scale_y, id + " collapses")
		robot.rest()
		for i in 30:
			robot._process(DT)
		assert(absf(robot.chassis["torso"].global_position.y - hip) < 0.06 * scale_y, id + " stands again")
		var arm: Node3D = robot.chassis["forearm_l"]
		var socket: Marker3D = robot.sockets["left_arm"]
		var old := socket.global_position
		arm.rotation.x += 0.4
		assert(not socket.global_position.is_equal_approx(old))
		robot.free()
	print("Walk, collapse and socket following passed")
	quit()
