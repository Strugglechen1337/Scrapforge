class_name Springs
extends RefCounted
## Movement that speeds up and brakes instead of jumping. All steps are exact or in small
## pieces, so 30 and 120 pictures per second look the same.

const STEP := 1.0 / 120.0


## Critically damped: reaches `target` without overshooting. Returns [value, speed].
static func damp(value: Variant, speed: Variant, target: Variant, stiffness: float, delta: float) -> Array:
	var gap: Variant = value - target
	var push: Variant = (speed + gap * stiffness) * delta
	var fade := exp(-stiffness * delta)
	return [target + (gap + push) * fade, (speed - push * stiffness) * fade]


## The same for a direction in radians: takes the short way round.
static func damp_angle(value: float, speed: float, target: float, stiffness: float, delta: float) -> Array:
	var step := damp(value, speed, value + wrapf(target - value, -PI, PI), stiffness, delta)
	return [wrapf(step[0], -PI, PI), step[1]]


## Swings back to zero and a little past it, like something heavy on dampers.
static func bounce(value: float, speed: float, stiffness: float, damping: float, delta: float, goal := 0.0) -> Array:
	var left := minf(delta, 0.1)
	while left > 0.0:
		var dt := minf(left, STEP)
		speed += ((goal - value) * stiffness * stiffness - speed * 2.0 * damping * stiffness) * dt
		value += speed * dt
		left -= dt
	return [value, speed]
