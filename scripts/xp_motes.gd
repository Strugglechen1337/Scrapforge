class_name XpMotes
extends RefCounted
## The experience a destroyed enemy leaves behind. It hops out of the wreck, lies on the floor and
## flies to the mech once it is near.

enum {SHARD, ORB, CORE, RING}
## Values are counted in sixths of a piece of scrap: one enemy is worth one piece, however it is split.
const WHOLE := 6
const SHARDS := 3
const ORBS := 2
const CAPACITY := 420
## So many of the oldest ones become one ring when the floor is full.
const MERGE := 24
const HOP_TIME := 0.42
const PICKUP_RADIUS := 24.0
## What lies around for a while gathers into fewer, larger pieces.
const TIDY_EVERY := 1.0
const TIDY_AGE := 6.0
const TIDY_CELL := 78.0
const TIDY_MIN := 3
## With this much on the floor it gathers from further away, two pieces are enough.
const TIDY_CROWD := 110
const TIDY_WIDE := 1.7
## How fast a magnet pulls, per second and unit of distance.
const CALL_SPEED := 620.0

var pos := PackedVector2Array()
var vel := PackedVector2Array()
var age := PackedFloat32Array()
var worth := PackedInt32Array()
var kind := PackedInt32Array()
var flying := PackedByteArray()
var bank := 0
## Everything that lay on the floor when a magnet was picked up comes in from any distance.
var called := PackedByteArray()
var tidy_clock := 0.0


func size() -> int:
	return pos.size()


func clear() -> void:
	pos.clear()
	vel.clear()
	age.clear()
	worth.clear()
	kind.clear()
	flying.clear()
	called.clear()
	bank = 0
	tidy_clock = 0.0


## What an enemy leaves: shards, two orbs for a heavy one, a cracked core for an elite.
func drop(at: Vector2, heavy: bool, elite := false) -> void:
	if elite:
		_throw(at, 1, CORE, WHOLE)
	elif heavy:
		_throw(at, ORBS, ORB, WHOLE / ORBS)
	else:
		_throw(at, SHARDS, SHARD, WHOLE / SHARDS)


## Large packages, five pieces of scrap at most in each.
func reward(at: Vector2, amount: int) -> void:
	var parts := ceili(amount / 5.0)
	for i in parts:
		_throw(at, 1, RING, (amount / parts + (1 if i < amount % parts else 0)) * WHOLE)


func _throw(at: Vector2, count: int, what: int, value: int) -> void:
	if pos.size() + count > CAPACITY:
		_merge()
	var turn := randf() * TAU
	for i in count:
		pos.append(at)
		vel.append(Vector2.from_angle(turn + TAU * i / count + randf_range(-0.3, 0.3)) * randf_range(55.0, 115.0))
		age.append(randf_range(-0.05, 0.0))
		worth.append(value)
		kind.append(what)
		flying.append(0)
		called.append(0)


func _merge() -> void:
	var value := 0
	var at := pos[0]
	for i in range(MERGE - 1, -1, -1):
		value += worth[i]
		_remove(i)
	pos.append(at)
	vel.append(Vector2.ZERO)
	age.append(HOP_TIME)
	worth.append(value)
	kind.append(RING)
	flying.append(0)
	called.append(0)


func call_in() -> void:
	called.fill(1)


## Turns what lies close together for a while into one piece of the same worth.
func tidy(player: Vector2, pull_range: float) -> void:
	var cells := {}
	var crowd := pos.size() > TIDY_CROWD
	var wide := TIDY_CELL * (TIDY_WIDE if crowd else 1.0)
	for i in pos.size():
		if age[i] < TIDY_AGE or called[i] or kind[i] == RING or player.distance_to(pos[i]) < pull_range * 1.3:
			continue
		var cell := Vector2i((pos[i] / wide).floor())
		if not cells.has(cell):
			cells[cell] = PackedInt32Array()
		cells[cell].append(i)
	var gone := PackedInt32Array()
	for cell: Vector2i in cells:
		var group: PackedInt32Array = cells[cell]
		if group.size() < (2 if crowd else TIDY_MIN):
			continue
		var value := 0
		var middle := Vector2.ZERO
		for i in group:
			value += worth[i]
			middle += pos[i]
		var first := group[0]
		pos[first] = middle / group.size()
		worth[first] = value
		kind[first] = ORB if value < WHOLE * 2 else (CORE if value < WHOLE * 5 else RING)
		gone.append_array(group.slice(1))
	gone.sort()
	for k in range(gone.size() - 1, -1, -1):
		_remove(gone[k])


func _remove(i: int) -> void:
	pos.remove_at(i)
	vel.remove_at(i)
	age.remove_at(i)
	worth.remove_at(i)
	kind.remove_at(i)
	flying.remove_at(i)
	called.remove_at(i)


## Height above the floor in metres.
func height(i: int, player: Vector2) -> float:
	var hop := clampf(age[i] / HOP_TIME, 0.0, 1.0)
	return 4.0 * hop * (1.0 - hop) * 0.75 + (1.0 - clampf(pos[i].distance_to(player) / 90.0, 0.0, 1.0)) * 0.6


## Moves everything and returns how many whole pieces of scrap came in.
func update(player: Vector2, pull_range: float, delta: float) -> int:
	tidy_clock += delta
	if tidy_clock >= TIDY_EVERY:
		tidy_clock = 0.0
		tidy(player, pull_range)
	for i in range(pos.size() - 1, -1, -1):
		age[i] += delta
		if age[i] < HOP_TIME:
			pos[i] += vel[i] * delta
			continue
		var distance := player.distance_to(pos[i])
		flying[i] = 1 if distance < pull_range or called[i] else 0
		if called[i] and distance >= pull_range:
			pos[i] = pos[i].move_toward(player, (CALL_SPEED + distance * 1.4) * delta)
			distance = player.distance_to(pos[i])
		elif distance < pull_range:
			pos[i] = pos[i].move_toward(player, lerpf(WeaponLogic.PULL_SPEED_NEAR, WeaponLogic.PULL_SPEED_FAR, distance / pull_range) * delta)
			distance = player.distance_to(pos[i])
		if distance < PICKUP_RADIUS:
			bank += worth[i]
			_remove(i)
	var whole := bank / WHOLE
	bank %= WHOLE
	return whole
