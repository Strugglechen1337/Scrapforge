extends SceneTree

func _initialize() -> void:
	call_deferred("run_tests")

func run_tests() -> void:
	var robot := Robot3D.new()
	root.add_child(robot)
	robot.state = UpgradeState.new()
	robot.definitions["minigun"] = load("res://data/minigun.tres")
	robot.state.upgrade("minigun")
	robot.refresh()
	assert(robot.parts.get_child_count() == 1)
	assert(not "base_parts" in robot)
	var gun := robot.parts.get_child(0)
	assert(gun.get_node_or_null("asset_minigun") != null)
	var first: float = gun.primary_part.scale.x
	robot.state.upgrade("minigun")
	robot.refresh()
	assert(robot.parts.get_child(0).primary_part.scale.x > first)
	assert(robot.sockets.size() == 8)
	assert(robot.sockets["right_arm"].get_parent() == robot.chassis["forearm_r"])
	assert(robot.animation.has_animation("Walk"))
	assert(robot.animation.current_animation == "Walk")
	var marker := Marker3D.new()
	robot.add_child(marker)
	marker.set_meta("rest_basis", Basis.IDENTITY)
	var test_part := Node3D.new()
	robot.add_child(test_part)
	marker.rotation.z = 0.7
	robot.follow_bone(test_part, marker, false)
	assert(test_part.basis.orthonormalized().is_equal_approx(Basis(Vector3.FORWARD, -0.7)))
	robot.queue_free()
	print("3D-Bauteiltests bestanden")
	quit()
