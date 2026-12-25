class_name Portraits3D
extends Node
## Two small pictures out of the hangar for the briefing: the mech and the pilot who go in.
## They look into the same world as the big camera, which rests as long as they run.

const MECH := Vector2(376, 262)
const PILOT := Vector2(300, 262)
## Where the pilot stands meanwhile, out of the picture of the mech.
const ASIDE := Vector3(2.3, 0.0, 1.3)

var stage: Node3D
var mech: SubViewport
var pilot: SubViewport
var lamp: OmniLight3D
var running := false


func _init(hangar: Node3D) -> void:
	stage = hangar
	mech = _lens(29.0)
	pilot = _lens(19.0)
	# Away from the platform it would be dark.
	lamp = OmniLight3D.new()
	lamp.position = ASIDE + Vector3(-0.8, 1.5, 1.5)
	lamp.light_color = Color("fff0e0")
	lamp.light_energy = 0.9
	lamp.omni_range = 3.0
	lamp.visible = false
	hangar.add_child(lamp)


func _lens(fov: float) -> SubViewport:
	var view := SubViewport.new()
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.msaa_3d = Viewport.MSAA_2X
	view.size = Vector2i(16, 16)
	var camera := Camera3D.new()
	camera.fov = fov
	view.add_child(camera)
	add_child(view)
	return view


func run(on: bool, chassis: String) -> void:
	if on != running:
		running = on
		lamp.visible = on
		get_viewport().disable_3d = on
		for view: SubViewport in [mech, pilot]:
			view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
	if not on:
		return
	var sharp := clampf(get_window().size.y / 800.0, 0.5, 1.6)
	_size(mech, MECH * sharp)
	_size(pilot, PILOT * sharp)
	var size := float(ChassisCatalog.get_def(chassis).get("size", 1.0))
	_aim(mech, stage.position + Vector3(-1.5, 1.55, 5.4) * lerpf(1.0, size, 0.8), stage.position + Vector3(0.0, 0.93 * size, 0.0))
	_aim(pilot, stage.position + ASIDE + Vector3(-0.30, 0.92, 2.15), stage.position + ASIDE + Vector3(0.0, 0.70, 0.0))


func _size(view: SubViewport, wanted: Vector2) -> void:
	if view.size != Vector2i(wanted):
		view.size = Vector2i(wanted)


func _aim(view: SubViewport, from: Vector3, to: Vector3) -> void:
	(view.get_child(0) as Camera3D).look_at_from_position(from, to)
