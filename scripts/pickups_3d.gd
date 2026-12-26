class_name Pickups3D
extends Node3D
## Loot crates, repair kits, experience points and the saw blades that circle the mech.

const MAX_CRATES := 4
const MAX_BLADES := 6
const OPEN_TIME := 2.6

var crates: Array[Node3D] = []
var kits: Array[Node3D] = []
var blades: Array[Node3D] = []
## Stays behind for a moment with its lid up after the mech took the content.
var opened: Node3D
var opened_left := 0.0
var points: XpView
var magnet: Node3D


func _ready() -> void:
	var case := ComicLook.shader_material("comic", {"paint": Color("4f4a52"), "rust": 0.3, "detail": 1.4})
	for i in range(MAX_CRATES + 1):
		var crate := ComicLook.scene("loot_crate")
		for part in crate.find_children("*", "MeshInstance3D", true, false):
			part.material_override = case
		crate.scale = Vector3.ONE * 1.15
		_light(crate, Color("c65cff"), 2.4)
		add_child(crate)
		crates.append(crate)
	opened = crates.pop_back()
	var olive := ComicLook.shader_material("comic", {"paint": ComicLook.OLIVE, "rust": 0.2, "detail": 1.6})
	for i in range(WeaponLogic.MAX_KITS):
		var kit := _single("repair_kit", olive)
		kit.scale = Vector3.ONE * 1.25
		_light(kit, Color("54ff48"), 1.1)
		kits.append(kit)
	var steel := ComicLook.shader_material("comic", {"rust": 0.12, "detail": 1.6})
	for i in range(MAX_BLADES):
		blades.append(_single("saw_blade", steel))
	magnet = _single("magnet", ComicLook.shader_material("comic", {"paint": Color("b3261e"), "rust": 0.1, "detail": 1.6}))
	magnet.scale = Vector3.ONE * 1.9
	_light(magnet, Color("33f5ff"), 2.0)
	points = XpView.new()
	add_child(points)
	# One of each is drawn while the game loads, so nothing compiles during a fight.
	for node: Node3D in crates.slice(1) + kits.slice(1) + blades.slice(1):
		node.visible = false


func _single(model: String, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = ComicLook.mesh(model)
	node.material_override = material
	add_child(node)
	return node


func _light(node: Node3D, color: Color, energy: float) -> void:
	if OS.has_feature("mobile"):
		return
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = energy
	light.omni_range = 4.0
	light.position = Vector3(0, 1.2, 0)
	node.add_child(light)


func open_at(at: Vector2) -> void:
	opened.position = Vector3(at.x / 50.0, 0.0, at.y / 50.0)
	opened.rotation.y = 0.5
	opened_left = OPEN_TIME


func update(game, delta: float) -> void:
	var turn := Time.get_ticks_msec() * 0.0012
	for i in crates.size():
		crates[i].visible = i < game.crates.size()
		if crates[i].visible:
			crates[i].position = Vector3(game.crates[i].x / 50.0, 0.04, game.crates[i].y / 50.0)
			crates[i].rotation.y = turn
	for i in kits.size():
		kits[i].visible = i < game.kits.size()
		if kits[i].visible:
			kits[i].position = Vector3(game.kits[i].x / 50.0, 0.18 + sin(turn * 2.6 + i) * 0.08, game.kits[i].y / 50.0)
			kits[i].rotation.y = turn * 0.9 + i
	magnet.visible = not game.magnets.is_empty()
	if magnet.visible:
		magnet.position = Vector3(game.magnets[0].x / 50.0, 0.65 + sin(turn * 3.0) * 0.12, game.magnets[0].y / 50.0)
		magnet.rotation.y = turn * 1.6
	points.update(game.motes, game.player, turn)
	opened_left = maxf(0.0, opened_left - delta)
	opened.visible = opened_left > 0.0
	if opened.visible:
		var lid := opened.find_child("lid", true, false) as Node3D
		lid.rotation.x = -1.9 * ease(clampf((OPEN_TIME - opened_left) / 0.35, 0.0, 1.0), 0.4)
		opened.scale = Vector3.ONE * 1.15 * clampf(opened_left / 0.3, 0.01, 1.0)
	# The blades fly where run_simulation.gd lets them cut.
	var orbit: Dictionary = RunSimulation.saw_orbit(game)
	for i in blades.size():
		blades[i].visible = i < orbit.count
		if blades[i].visible:
			var at: Vector2 = game.player + Vector2.from_angle(game.elapsed * orbit.speed + TAU * i / orbit.count) * orbit.radius
			blades[i].position = Vector3(at.x / 50.0, 0.55, at.y / 50.0)
			blades[i].basis = (Basis(Vector3.UP, game.elapsed * -16.0) * Basis(Vector3.BACK, PI / 2.0)).scaled(Vector3.ONE * orbit.reach / 50.0 / 0.26)
