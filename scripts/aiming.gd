class_name Aiming
extends RefCounted
## Aiming by hand: right stick, a second thumb on the screen, or the mouse. The weapons still fire by
## themselves, but only where the player points. A little help pulls the shot onto whoever stands
## close to that line. Switched on in the settings or by pressing the right stick.

const DEAD := 0.28
const WOBBLE := 0.16
## Cosine of the angle within which an enemy counts as aimed at, and how far beside the line at least.
const CONE := 0.965
const BESIDE := 34.0
const AREA := 0.80
const FAR := 480.0
## Where a shot goes when nobody stands there.
const EMPTY := 230.0

static var _mouse := Vector2.INF
static var _by_mouse := false


## Which way on the ground looks like `way` on the screen.
static func on_ground(camera: Camera3D, way: Vector2) -> Vector2:
	var side := Vector2(camera.global_basis.x.x, camera.global_basis.x.z).normalized()
	var back := Vector2(camera.global_basis.z.x, camera.global_basis.z.z).normalized()
	return (side * way.x + back * way.y / maxf(camera.global_basis.z.y, 0.2)).normalized()


## The same for the camera of a run, wherever it is at the moment. Keeps the length: this is how the
## player walks, so that up on the stick is up on the screen.
static func walk(way: Vector2) -> Vector2:
	if way == Vector2.ZERO:
		return way
	var view := ScrapWorld3D.VIEW
	var flat := Vector2(view.x, view.z)
	var back := flat.normalized()
	var side := Vector2(back.y, -back.x)
	return (side * way.x + back * way.y * view.length() / view.y).normalized() * way.length()


## The left stick without its rest wobble, from a slow walk to full speed.
static func left_stick() -> Vector2:
	var way := _farthest(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	if way.length() < WOBBLE:
		return Vector2.ZERO
	return way.normalized() * clampf((way.length() - WOBBLE) / (0.92 - WOBBLE), 0.0, 1.0)


static func stick() -> Vector2:
	return _farthest(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)


## Of all controllers the one that is held furthest.
static func _farthest(across: JoyAxis, along: JoyAxis) -> Vector2:
	var best := Vector2.ZERO
	for pad in Input.get_connected_joypads():
		var way := Vector2(Input.get_joy_axis(pad, across), Input.get_joy_axis(pad, along))
		if way.length_squared() > best.length_squared():
			best = way
	return best


## Turns the aim. Without input it stays where it was.
static func read(game) -> void:
	if not game.manual_aim or game.autoplay:
		return
	var way := stick()
	if is_instance_valid(game.touch_controls) and game.touch_controls.aim.length() > way.length():
		way = game.touch_controls.aim
	var camera: Camera3D = game.world_3d.camera
	if way.length() > DEAD:
		_by_mouse = false
	elif not TouchControls.phone() and DisplayServer.get_name() != "headless":
		var at: Vector2 = game.get_viewport().get_mouse_position()
		if _mouse.is_finite() and at.distance_to(_mouse) > 2.0:
			_by_mouse = true
		_mouse = at
		if _by_mouse:
			way = at - camera.unproject_position(Vector3(game.player.x / 50.0, 0.8, game.player.y / 50.0))
	if way.length() > DEAD:
		game.aim_dir = on_ground(camera, way.normalized())


## The enemy the player points at, or an empty spot on that line.
static func target(game) -> Dictionary:
	var best := {}
	var near := INF
	for enemy in game.enemies:
		if enemy.hp <= 0.0:
			continue
		var offset: Vector2 = enemy.pos - game.player
		var gap := offset.length()
		var along: float = offset.dot(game.aim_dir)
		if along <= 0.0 or gap > FAR or (along < gap * CONE and absf(offset.cross(game.aim_dir)) > BESIDE):
			continue
		var cost := gap * (1.0 + 5.0 * (1.0 - along / maxf(gap, 1.0)))
		if cost < near:
			near = cost
			best = enemy
	if best.is_empty():
		best = {"pos": game.player + game.aim_dir * EMPTY, "hp": 0.0, "kind": 0, "flash": 0.0, "empty": true}
	game.focus = best
	return best


## Whether shells and grenades may go for this spot.
static func allows(game, spot: Vector2) -> bool:
	return not game.manual_aim or (spot - game.player).normalized().dot(game.aim_dir) > AREA
