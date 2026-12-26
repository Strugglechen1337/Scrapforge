extends SceneTree

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var state := UpgradeState.new()
	assert(state.upgrade("minigun"))
	assert(state.arm_socket("minigun") == "right_arm")
	assert(state.upgrade("laser"))
	assert(state.arm_socket("laser") == "left_arm")
	assert(not state.can_upgrade("plasma"))
	assert(not state.upgrade("flamethrower"))
	assert(state.upgrade("laser"))
	var gear := ComicLook.gear(null)
	for id in ["laser", "flamethrower", "plasma", "turret", "sensor", "shield", "drone"]:
		var definition: UpgradeDefinition = load("res://data/" + id + ".tres")
		assert(definition and definition.values.size() == 5 and not definition.socket.is_empty())
		var counts := []
		for level in range(1, 6):
			var visual = definition.visual_script.new()
			visual.build(id, level, gear)
			# Every level shows: more parts or a bigger weapon.
			var bulk: float = visual.primary_part.scale.x if visual.primary_part else 0.0
			counts.append(visual.get_child_count() + bulk)
			visual.free()
		for i in range(1, 5): assert(counts[i] > counts[i - 1])
	var robot := Robot3D.new()
	root.add_child(robot)
	for id in ["standard", "red", "green", "yellow", "blue"]:
		var skin: SkinDefinition = load("res://data/skins/" + id + ".tres")
		assert(skin)
		robot.set_skin(skin)
		assert(robot.body_material.get_shader_parameter("paint") == skin.armor_color)
		assert(robot.gear["comic"].get_shader_parameter("paint") == skin.armor_color)
	robot.queue_free()
	print("Mech-Tests bestanden")
	quit()
