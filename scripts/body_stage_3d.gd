class_name BodyStage3D
extends Node3D
## Everything the player can sit in or walk away from: the pilot, the tank, the burning wreck and the
## hulls that wait on the map. Lives in ScrapWorld3D next to the mech.

const PILOT_SIZE := 0.74
const TANK_SIZE := 1.06
## The camera comes closer to somebody on foot.
const NEAR_VIEW := 0.76
const GOLD := Color("ffc03a")

var world: ScrapWorld3D
var pilot: Pilot3D
var tank: Tank3D
var tank_wreck: Tank3D
var smoke: MechDamage
var marks: TrackMarks3D
var gadgets: Gadgets3D
var bolts: Bolts3D
var spots: Array[Dictionary] = []
var zoom := 1.0


func _ready() -> void:
	marks = TrackMarks3D.new()
	add_child(marks)
	gadgets = Gadgets3D.new()
	add_child(gadgets)
	bolts = Bolts3D.new()
	add_child(bolts)


func _game():
	return world.game


func actor() -> Node3D:
	var run: PilotRun = _game().pilot
	return self if run.driving() else (pilot if run.on_foot() else world.robot)


# -- the tank answers like a mech, so the weapons need not know what they sit on ---------------------

func weapon_muzzle_world(id: String, _pos := Vector2.ZERO, _dir := Vector2.ZERO) -> Vector3:
	return tank.coax_world() if id == "coax" else tank.muzzle_world()


func trigger_weapon_fire(id: String, strength := 1.0) -> void:
	if id != "coax":
		tank.fire(strength * {"tank_twin": 0.45, "tank_howitzer": 1.35, "tank_plasma": 0.7}.get(id, 0.4))


func draw_gun(_id: String) -> void:
	pass


func slash() -> void:
	pass


func throw_something() -> void:
	pass


func land() -> void:
	pass


func set_heat(_value: float) -> void:
	pass


# -- changing seats ----------------------------------------------------------------------------------

func _pilot() -> Pilot3D:
	if pilot == null:
		pilot = Pilot3D.new()
		pilot.size = PILOT_SIZE
		pilot.blaze = world.blaze
		# A child of the world, like the mech.
		world.add_child(pilot)
	var progress: ProgressState = _game().progress
	pilot.dress(PilotCatalog.model(progress.selected_pilot), progress.outfit())
	return pilot


func _new_tank(id: String) -> Tank3D:
	var out := Tank3D.new()
	out.size = TANK_SIZE
	add_child(out)
	out.build(id)
	return out


## The game has put the player into something else.
func change_body() -> void:
	var game = _game()
	var run: PilotRun = game.pilot
	var at := Vector3(game.player.x / 50.0, 0, game.player.y / 50.0)
	if run.on_foot():
		if tank:
			# What the pilot jumped out of stays behind and burns.
			if tank_wreck:
				tank_wreck.queue_free()
			tank_wreck = tank
			tank = null
			tank_wreck.show_damage(0.95)
			tank_wreck.slump()
		_pilot().position = at
		pilot.rest()
	elif run.driving():
		if tank:
			tank.queue_free()
		tank = _new_tank(game.progress.body())
		tank.position = at
		tank.rest()
		tank.last_position = tank.global_position
		marks.last = [0.0, 0.0]
	else:
		if tank:
			tank.queue_free()
			tank = null
		world.robot.rest()
		world.robot.position = at
		world.robot.set_chassis(game.progress.body())
	update(0.0)


## A new run: nothing of the last one stays.
func reset() -> void:
	for node in [tank, tank_wreck]:
		if is_instance_valid(node):
			node.queue_free()
	tank = null
	tank_wreck = null
	for spot in spots:
		if is_instance_valid(spot.node):
			spot.node.queue_free()
	spots.clear()
	marks.clear()
	zoom = 1.0
	_pilot().visible = false


# -- every frame -------------------------------------------------------------------------------------

func update(delta: float) -> void:
	var game = _game()
	var run: PilotRun = game.pilot
	var riding: bool = game.ride.riding()
	var at := Vector3(game.player.x / 50.0, 0, game.player.y / 50.0)
	zoom = lerpf(zoom, NEAR_VIEW if run.on_foot() and not riding else 1.0, 1.0 - exp(-2.6 * delta))
	var robot := world.robot
	if run.phase == PilotRun.SEATED or (run.falling() and not run.mech.get("was_tank", false)):
		robot.visible = not riding
		robot.position = at
	elif not run.wreck.is_empty() and not run.wreck.tank:
		robot.visible = true
		robot.position = Vector3(run.wreck.pos.x / 50.0, 0, run.wreck.pos.y / 50.0)
	else:
		robot.visible = false
	robot.destroyed = run.phase != PilotRun.SEATED
	if pilot:
		pilot.visible = run.on_foot() and not riding
		pilot.position = at
		pilot.state = game.state
		pilot.veil(game.ability.cloaked())
	if tank:
		tank.visible = not riding
		tank.position = at
		_drive(game, run, delta)
	if tank_wreck:
		tank_wreck.visible = not run.wreck.is_empty() and run.wreck.tank
	var burning := tank_wreck if tank_wreck and tank_wreck.visible else (tank if tank and run.driving() else null)
	_burn(burning, 0.95 if burning == tank_wreck else 1.0 - clampf(game.hp / maxf(game.max_hp(), 1.0), 0.0, 1.0), delta)
	_hulls(game, run, delta)
	if not run.driving():
		marks.idle(delta)


func _drive(game, run: PilotRun, delta: float) -> void:
	var drive := run.drive
	var yaw := atan2(drive.heading.x, drive.heading.y)
	var aim := yaw
	var height := 0.0
	if not game.enemies.is_empty():
		var target := EnemyTraits.pick_target(game)
		var way: Vector2 = target.pos - game.player
		if way.length_squared() > 1.0:
			aim = atan2(way.x, way.y)
			height = atan2(WeaponLogic.target_height(target) - 1.0, way.length() / 50.0)
	if game.mode == "playing":
		var tracks := Vector2(drive.left, drive.right)
		tank.drive(yaw, -drive.turn, tracks, aim, height, delta)
		if tank.spec.has("wheels"):
			var stretch: float = tank.spec.wheels[-1] * -0.5 * TANK_SIZE
			marks.roll(tank.position, yaw, tracks, tank.spec.track_x * TANK_SIZE, 0.27 * TANK_SIZE, stretch, delta)
			if drive.velocity.length() > 90.0 and randf() < delta * 9.0:
				var behind := Basis(Vector3.UP, yaw) * Vector3((1.0 if randf() < 0.5 else -1.0) * tank.spec.track_x, 0, -1.1)
				world.effects_3d.step_dust(tank.position + behind)


## Smoke and flames over a badly hit tank.
func _burn(node: Tank3D, damage: float, delta: float) -> void:
	if node == null:
		if smoke:
			smoke.visible = false
		return
	var shown := snappedf(damage, 0.05)
	if node.get_meta("damage", -1.0) != shown:
		node.set_meta("damage", shown)
		node.show_damage(shown)
	if damage < MechDamage.SPARKS_FROM or ComicLook.lite():
		if smoke:
			smoke.visible = false
		return
	if smoke == null:
		smoke = MechDamage.new()
		add_child(smoke)
	smoke.visible = true
	smoke.update_tank(node, damage, delta)


func _hulls(game, run: PilotRun, delta: float) -> void:
	for i in range(spots.size() - 1, -1, -1):
		if not run.hulls.any(func(hull): return is_same(hull, spots[i].hull)):
			if is_instance_valid(spots[i].node):
				spots[i].node.queue_free()
			spots.remove_at(i)
	for hull in run.hulls:
		var spot := {}
		for known in spots:
			if is_same(known.hull, hull):
				spot = known
		if spot.is_empty():
			spot = {"hull": hull, "node": null}
			spots.append(spot)
			HullModels.request(hull.id)
		if spot.node == null and HullModels.ready_for(hull.id):
			spot.node = _hull_node(game, hull)
		if is_instance_valid(spot.node):
			spot.node.visible = not game.mode in ["menu", "hangar"]
			if hull.id in PilotCatalog.LEGENDARY:
				var beam: Node3D = spot.node.get_node("Beam")
				beam.rotation.y = -(spot.node as Node3D).rotation.y + 0.53


func _hull_node(game, hull: Dictionary) -> Node3D:
	var place := Vector3(hull.pos.x / 50.0, 0, hull.pos.y / 50.0)
	var node: Node3D
	if PilotCatalog.is_tank(hull.id):
		node = _new_tank(hull.id)
		(node as Tank3D).turret.rotation.y = 0.5
	else:
		var mech := Robot3D.new()
		mech.size = ScrapWorld3D.MECH_SIZE
		add_child(mech)
		mech.set_chassis(hull.id)
		if hull.id == "salvaged":
			mech.definitions = game.definitions
			mech.state = UpgradeState.new()
			mech.state.levels = {"minigun": 1, "rocket": 1}
			mech.refresh()
		mech.set_process(false)
		node = mech
	node.position = place
	node.rotation.y = hull.yaw
	if hull.id in PilotCatalog.LEGENDARY:
		var beam := _beam()
		node.add_child(beam)
	return node


## A shaft of golden light that shows from afar where a legend stands.
func _beam() -> Node3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(3.4, 15.0)
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
	float side = clamp(1.0 - abs(UV.x - 0.5) * 2.0, 0.0001, 1.0);
	float streak = 0.75 + 0.25 * sin(UV.x * 60.0 + TIME * 0.7) * sin(UV.x * 23.0 - TIME);
	float a = pow(side, 2.2) * streak * pow(clamp(UV.y, 0.0001, 1.0), 0.8) * (1.0 - smoothstep(0.97, 1.0, UV.y));
	ALBEDO = vec3(1.0, 0.68, 0.20);
	ALPHA = clamp(a * 0.62, 0.0, 1.0);
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	var node := MeshInstance3D.new()
	node.name = "Beam"
	node.mesh = quad
	node.material_override = mat
	node.position.y = 7.4
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
