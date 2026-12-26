class_name TankDrive
extends RefCounted
## A tracked vehicle: it only rolls along its hull, turns on its tracks and reverses when the way lies
## behind it. A hover tank slides instead.

const REVERSE_FROM := deg_to_rad(125.0)
const REVERSE_SHARE := 0.6

var heading := Vector2.DOWN
var speed := 0.0
var turn := 0.0
var velocity := Vector2.ZERO
## Metres each track has run, for the links and the marks on the ground.
var left := 0.0
var right := 0.0


func start(way: Vector2) -> void:
	heading = way.normalized() if way.length_squared() > 0.01 else Vector2.DOWN
	speed = 0.0
	turn = 0.0
	velocity = Vector2.ZERO


## Returns the way covered in this step.
func step(def: Dictionary, wanted: Vector2, top: float, delta: float) -> Vector2:
	var push := minf(wanted.length(), 1.0)
	var goal := 0.0
	var off := 0.0
	if push > 0.05:
		off = heading.angle_to(wanted)
		var back: bool = absf(off) > REVERSE_FROM and not def.get("hover", false)
		if back:
			off = wrapf(off + PI, -PI, PI)
		# It slows down for a bend and turns on the spot when the way lies beside it.
		var ahead := clampf(1.15 * cos(off) - 0.15, 0.0, 1.0)
		goal = top * push * ahead * (-REVERSE_SHARE if back else 1.0)
	var agility: float = def.get("turn", 2.4)
	turn = lerpf(turn, clampf(off * 5.0, -agility, agility), 1.0 - exp(-10.0 * delta))
	heading = heading.rotated(turn * delta)
	speed = move_toward(speed, goal, (top * 3.2 if absf(goal) < absf(speed) else top * 2.1) * delta)
	if def.get("hover", false):
		velocity = velocity.lerp(wanted.limit_length(1.0) * top, 1.0 - exp(-3.4 * delta))
	else:
		velocity = heading * speed
	var wide: float = def.get("track", 0.8) * 0.5
	left += (speed / 50.0 + turn * wide) * delta
	right += (speed / 50.0 - turn * wide) * delta
	return velocity * delta
