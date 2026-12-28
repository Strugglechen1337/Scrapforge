class_name Modes3D
extends Node3D
## Shows what RunMode puts on the map: reactor, truck with its road blocks, parts, the frame where the
## mech grows, and the drop ship.

const PART_MODELS := {"legs": "part_legs", "reactor": "part_reactor", "cockpit": "part_cockpit", "gun": "part_gun"}
## Which parts of the mech appear with which find.
const GROWS := {
	"legs": ["thigh_l", "thigh_r", "shin_l", "shin_r", "foot_l", "foot_r"],
	"reactor": ["torso"], "cockpit": ["head", "shoulder_l", "shoulder_r"],
	"gun": ["upper_arm_l", "upper_arm_r", "forearm_l", "forearm_r"],
}

var world: ScrapWorld3D
var shown := ""
var steel: ShaderMaterial
var hot: ShaderMaterial
var core: Node3D
var ship: MeshInstance3D
var stand: Node3D
var half: Robot3D
var finds: Array[MeshInstance3D] = []
var smoke := 0.0


func _model(mesh: String, at := Vector3.ZERO, size := 1.0, yaw := 0.0, to: Node3D = self) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = ComicLook.mesh(mesh)
	node.material_override = steel
	node.position = at
	node.scale = Vector3.ONE * size
	node.rotation.y = yaw
	to.add_child(node)
	return node


static func spot(pos: Vector2, y := 0.0) -> Vector3:
	return Vector3(pos.x / 50.0, y, pos.y / 50.0)


func clear() -> void:
	for child in get_children():
		child.queue_free()
	finds.clear()
	core = null
	ship = null
	stand = null
	half = null
	shown = ""


func _build(game) -> void:
	var mission: RunMode = game.mission
	if steel == null:
		steel = ComicLook.shader_material("comic", {"rust": 0.22, "glow": 2.6, "detail": 0.8, "paint": Color("7d7f58"), "accent": Color("8a4a26")})
	match mission.id:
		"fortress":
			core = Node3D.new()
			add_child(core)
			core.position = spot(mission.core.pos)
			_model("fort_core", Vector3(0, 0.10, 0), 1.55, 0.0, core)
			for x in [-1, 0, 1]:
				for z in [-1, 0, 1]:
					_model("fort_tile", Vector3(x * 3.0, 0.0, z * 3.0), 1.0, 0.0, core)
			_model("fort_console", Vector3(-2.7, 0.05, 1.5), 1.1, -0.5, core)
			_model("fort_console", Vector3(2.7, 0.05, 1.5), 1.1, 0.5, core)
			_light(core, ScrapUI.CYAN, Vector3(0, 2.6, 0.6), 7.0)
		"convoy":
			core = Node3D.new()
			add_child(core)
			_model("convoy_truck", Vector3.ZERO, 0.92, 0.0, core)
			_light(core, Color("ffd9a0"), Vector3(0, 1.4, 4.0), 5.0)
			for i in mission.spots.size():
				var ahead: Vector2 = mission._along(RunMode.BLOCKS[i] * mission.length + 30.0) - mission.spots[i].pos
				finds.append(_model("road_block", spot(mission.spots[i].pos), 0.95, atan2(ahead.x, ahead.y) + PI))
		"scrapyard":
			stand = _model("mech_frame", spot(mission.frame), 1.12)
			half = Robot3D.new()
			half.size = world.robot.size
			half.state = UpgradeState.new()
			half.definitions = game.definitions
			add_child(half)
			half.set_chassis(game.progress.selected_chassis)
			half.set_skin(game.get_selected_skin_resource())
			half.position = spot(mission.frame, 0.16)
			half.process_mode = Node.PROCESS_MODE_DISABLED
			for node: MeshInstance3D in half.chassis.values():
				node.set_meta("own_mesh", node.mesh)


func _light(to: Node3D, tint: Color, at: Vector3, reach: float) -> void:
	if OS.has_feature("mobile"):
		return
	var lamp := OmniLight3D.new()
	lamp.light_color = tint
	lamp.light_energy = 3.2
	lamp.omni_range = reach
	lamp.position = at
	to.add_child(lamp)


func update(game, delta: float) -> void:
	var mission: RunMode = game.mission
	if shown != mission.id or (mission.active() and get_child_count() == 0 and mission.id != "salvage"):
		clear()
		shown = mission.id
		if mission.active():
			_build(game)
	if not mission.active():
		return
	match mission.id:
		"fortress":
			_smoke(game, mission, delta)
			core.visible = not mission.failed
		"convoy":
			core.position = spot(mission.core.pos)
			var way: Vector2 = mission.core.way
			core.rotation.y = atan2(way.x, way.y)
			if mission.rolling:
				core.position.y = 0.012 * sin(game.elapsed * 23.0)
				core.rotation.z = 0.006 * sin(game.elapsed * 7.0)
			for i in finds.size():
				finds[i].visible = not mission.spots[i].done
			_smoke(game, mission, delta)
			core.visible = not mission.failed
		"salvage", "scrapyard":
			_show_finds(game, mission)
	if mission.id == "scrapyard":
		half.visible = mission.stage == 0
		for piece: String in GROWS:
			for name: String in GROWS[piece]:
				# Without its mesh a part is invisible while its children stay where they are.
				var node: MeshInstance3D = half.chassis[name]
				node.mesh = node.get_meta("own_mesh") if mission.mounted.has(piece) else null


func _show_finds(game, mission: RunMode) -> void:
	while finds.size() < mission.spots.size():
		var what: String = mission.spots[finds.size()].what
		if what == "pad":
			ship = _model("drop_ship", Vector3.ZERO, 0.95, 0.5)
			finds.append(ship)
		else:
			finds.append(_model(PART_MODELS.get(what, what), spot(mission.spots[finds.size()].pos), 1.25, finds.size() * 1.7))
	for i in finds.size():
		if i >= mission.spots.size():
			finds[i].visible = false
			continue
		var place := mission.spots[i]
		if place.what == "pad":
			# Down out of the sky, and up again with everything on board.
			var high := pow(1.0 - clampf(place.age / RunMode.LANDING, 0.0, 1.0), 2.0) * 26.0
			if mission.stage == 2:
				high = pow(mission.clock, 2.2) * 5.0
			ship.position = spot(place.pos, high + (0.03 * sin(game.elapsed * 3.0) if high > 0.1 else 0.0))
			ship.rotation.y = 0.5 + high * 0.03
			continue
		finds[i].visible = not place.done
		# It comes out of the ground while somebody digs.
		if mission.id == "salvage":
			finds[i].position.y = lerpf(-0.9, 0.0, place.hold)


## The worse it gets, the thicker the smoke.
func _smoke(game, mission: RunMode, delta: float) -> void:
	var bad: float = 1.0 - mission.core.hp / mission.core.max_hp
	smoke -= delta
	if bad < 0.4 or smoke > 0.0 or mission.failed:
		return
	smoke = lerpf(0.7, 0.16, bad)
	var off := Vector2(randf_range(-40, 40), randf_range(-30, 30))
	world.effects_3d.step_dust(spot(mission.core.pos + off, 1.4))
	if bad > 0.65:
		world.effects_3d.burst(mission.core.pos + off, "hit")
