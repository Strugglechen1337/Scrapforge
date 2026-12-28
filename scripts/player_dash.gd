class_name PlayerDash
extends RefCounted
## Short thruster boost with cooldown. The mech takes no damage while it lasts
## and shoves enemies out of its way.

const DURATION := 0.2
const SPEED := 760.0
const COOLDOWN := 2.5
const SHOVE_RADIUS := 62.0
const SHOVE_STRENGTH := 330.0
## Share of cooldown refunded and combo heat gained when dashing through an incoming hit.
const DODGE_REFUND := 0.5
const DODGE_HEAT := 0.12

var time_left := 0.0
var cooldown_left := 0.0
## Thrusters shorten this.
var cooldown := COOLDOWN
var direction := Vector2.ZERO
var dodged := false


func active() -> bool:
	return time_left > 0.0


## 0 right after a dash, 1 when the next one is ready.
func charge() -> float:
	return 1.0 - clampf(cooldown_left / cooldown, 0.0, 1.0)


func try_start(wanted: Vector2) -> bool:
	if cooldown_left > 0.0 or wanted.length_squared() < 0.0001:
		return false
	direction = wanted.normalized()
	time_left = DURATION
	cooldown_left = cooldown
	dodged = false
	return true


## Rewards a well-timed dash that evaded an attack once per dash.
func reward_dodge() -> bool:
	if not active() or dodged:
		return false
	dodged = true
	cooldown_left = maxf(0.0, cooldown_left - cooldown * DODGE_REFUND)
	return true


## Returns the distance to move in this frame.
func step(delta: float, recharge_rate := 1.0) -> Vector2:
	cooldown_left = maxf(0.0, cooldown_left - delta * recharge_rate)
	var used := minf(delta, time_left)
	time_left = maxf(0.0, time_left - delta)
	return direction * SPEED * used
