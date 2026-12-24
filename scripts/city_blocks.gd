class_name CityBlocks
extends RefCounted
## What the mech can run over, as part of the 2D simulation (50 units = 1 metre): the last houses of the
## ruined city, containers and wagons in the freight yard, crates and machines in the hall.
## The mech tramples them. The swarm has to walk around them, a charging rammer or a boss does not.

## Must match ruins_ground.gdshader (metres).
const BLOCK := Vector2(12.0, 10.0)
const ROAD := 1.9
## Footprints in metres, must match tools/blender/concept/houses.py and grounds.py.
const TYPES := {
	"house_a": Vector2(2.7, 2.7),
	"house_b": Vector2(3.6, 2.7),
	"house_c": Vector2(1.8, 1.8),
	"house_d": Vector2(3.6, 1.8),
	"house_e": Vector2(1.8, 2.7),
	"car_a": Vector2(1.15, 0.54),
	"car_b": Vector2(1.15, 0.54),
	"cont_a": Vector2(2.5, 2.2),
	"cont_b": Vector2(2.5, 1.06),
	"cont_c": Vector2(2.5, 1.06),
	"cont_d": Vector2(2.5, 3.3),
	"wagon": Vector2(4.5, 1.1),
	"wagon_load": Vector2(4.5, 1.1),
	"crane": Vector2(4.5, 3.8),
	"crates": Vector2(1.45, 1.4),
	"forklift": Vector2(1.5, 0.66),
	"lamp": Vector2(0.4, 0.4),
	"cases_a": Vector2(2.05, 1.35),
	"cases_b": Vector2(1.6, 1.1),
	"generator": Vector2(1.5, 1.95),
	"stand": Vector2(2.5, 2.0),
	"robot_arm": Vector2(0.85, 1.9),
	"gripper": Vector2(3.5, 0.95),
	"desk": Vector2(2.0, 0.6),
}
## These burst without slowing the mech down.
const SMALL := ["car_a", "car_b", "crates", "forklift", "lamp", "cases_b", "desk"]
const HOUSES := ["house_a", "house_b", "house_c", "house_d", "house_e"]
const CARS := 24
const GAP := 0.8
const START_CLEAR := 3.4

const CELL := 25.0
const GRID := Vector2i(150, 102)
## Bodies keep this distance to a wall.
const SKIN := 14.0
const MECH_REACH := 30.0
const CRUSH_DAMAGE := 30.0
const CRUSH_RADIUS := 70.0
## Breaking through a house briefly costs speed. That is what gives the mech its weight.
const SLOW_TIME := 0.28
const SLOW := 0.55

var houses: Array[Dictionary] = []
var grid := PackedInt32Array()
var fallen: Array[int] = []
var destroyed := 0
var slow_left := 0.0


func active() -> bool:
	return not houses.is_empty()


func clear() -> void:
	houses.clear()
	fallen.clear()
	grid.clear()
	destroyed = 0
	slow_left = 0.0


func build(seed_value: int, site := "ruins") -> void:
	clear()
	grid.resize(GRID.x * GRID.y)
	grid.fill(-1)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	if site != "ruins":
		SiteLayouts.fill(self, site, rng)
		return
	for bx in range(-3, 3):
		for bz in range(-2, 2):
			var middle := Vector2((bx + 0.5) * BLOCK.x, (bz + 0.5) * BLOCK.y)
			var inner := BLOCK * 0.5 - Vector2.ONE * (ROAD + 0.55)
			for _try in 16:
				var type: String = HOUSES[rng.randi() % HOUSES.size()]
				var quarter := rng.randi() % 4
				var half := half_of(type, quarter)
				var room := inner - half
				if room.x < 0.0 or room.y < 0.0:
					continue
				place(type, quarter, middle + Vector2(rng.randf_range(-room.x, room.x), rng.randf_range(-room.y, room.y)))
	for _car in CARS:
		var on_x := rng.randf() < 0.5
		var lane := (1.0 if rng.randf() < 0.5 else -1.0) * rng.randf_range(0.7, 1.35)
		var at := Vector2(rng.randf_range(-34, 34), rng.randi_range(-2, 2) * BLOCK.y + lane) if on_x else Vector2(rng.randi_range(-2, 2) * BLOCK.x + lane, rng.randf_range(-22, 22))
		var turned := (0 if on_x else 1) + (2 if lane > 0.0 else 0)
		var type := "car_a" if rng.randf() < 0.6 else "car_b"
		place(type, turned, at)


static func half_of(type: String, quarter: int) -> Vector2:
	var size: Vector2 = TYPES[type]
	return (Vector2(size.y, size.x) if quarter % 2 == 1 else size) * 0.5


func count(type: String) -> int:
	return houses.reduce(func(sum: int, house: Dictionary) -> int: return sum + int(house.type == type), 0)


## Puts something down if there is room. Returns whether it stands.
func place(type: String, quarter: int, metres: Vector2) -> bool:
	var half := half_of(type, quarter)
	if absf(metres.x) < START_CLEAR + half.x and absf(metres.y) < START_CLEAR + half.y:
		return false
	if absf(metres.x) + half.x > 35.0 or absf(metres.y) + half.y > 23.0:
		return false
	var mine := Rect2(metres - half, half * 2.0).grow(GAP)
	for other in houses:
		if mine.intersects(other.rect_m):
			return false
	var id := houses.size()
	houses.append({"type": type, "quarter": quarter, "pos": metres * 50.0, "half": half * 50.0, "rect_m": Rect2(metres - half, half * 2.0), "standing": true, "hit": Vector2.ZERO})
	_mark(id, id)
	return true


func _mark(id: int, value: int) -> void:
	var house := houses[id]
	var reach: Vector2 = house.half + Vector2.ONE * (SKIN + CELL * 0.5)
	var from := _cell(house.pos - reach)
	var to := _cell(house.pos + reach)
	for y in range(from.y, to.y + 1):
		for x in range(from.x, to.x + 1):
			var i := y * GRID.x + x
			if value < 0:
				if grid[i] == id:
					grid[i] = -1
				continue
			# Where two houses stand close together, a cell belongs to the nearer one.
			var centre := (Vector2(x, y) - Vector2(GRID / 2) + Vector2.ONE * 0.5) * CELL
			if grid[i] < 0 or gap_to(house, centre) < gap_to(houses[grid[i]], centre):
				grid[i] = id


static func _cell(pos: Vector2) -> Vector2i:
	return Vector2i((pos / CELL).floor()).clamp(-GRID / 2, GRID / 2 - Vector2i.ONE) + GRID / 2


## Index of the standing house around this spot, or -1.
func near(pos: Vector2) -> int:
	if grid.is_empty():
		return -1
	var c := _cell(pos)
	return grid[c.y * GRID.x + c.x]


static func gap_to(house: Dictionary, pos: Vector2) -> float:
	var d: Vector2 = (pos - house.pos).abs() - house.half
	return Vector2(maxf(d.x, 0.0), maxf(d.y, 0.0)).length()


## Keeps an enemy out of the walls and leads it around the nearest corner to `goal`.
func steer(enemy: Dictionary, goal: Vector2, delta: float) -> void:
	var id := near(enemy.pos)
	if id < 0:
		return
	var house := houses[id]
	var half: Vector2 = house.half + Vector2.ONE * SKIN
	var offset: Vector2 = enemy.pos - house.pos
	var inside := half - offset.abs()
	if inside.x <= 0.0 or inside.y <= 0.0:
		return
	var step: float = enemy.speed * delta
	var axis := 0 if inside.x < inside.y else 1
	var side := signf(offset[axis]) if offset[axis] != 0.0 else 1.0
	enemy.pos[axis] += side * minf(inside[axis], step * 3.0 + 1.0)
	# Behind the house as seen from the goal: walk along the wall to the shorter corner.
	if (goal[axis] - house.pos[axis]) * side < house.half[axis]:
		var along := 1 - axis
		var ends := [house.pos[along] - half[along], house.pos[along] + half[along]]
		var cost_a := absf(enemy.pos[along] - ends[0]) + absf(goal[along] - ends[0])
		var cost_b := absf(enemy.pos[along] - ends[1]) + absf(goal[along] - ends[1])
		enemy.pos[along] += (-1.0 if cost_a < cost_b else 1.0) * step * 1.3


## Brings down everything within `reach` of `pos`. Returns how many houses fell.
func trample(game, pos: Vector2, reach: float, by_player := false) -> int:
	var count := 0
	if grid.is_empty():
		return 0
	for offset: Vector2 in [Vector2.ZERO, Vector2(reach, 0), Vector2(-reach, 0), Vector2(0, reach), Vector2(0, -reach)]:
		var id := near(pos + offset)
		if id >= 0 and gap_to(houses[id], pos) < reach:
			collapse(game, id, pos, by_player)
			count += 1
	return count


func collapse(game, id: int, from: Vector2, by_player: bool) -> void:
	var house := houses[id]
	if not house.standing:
		return
	house.standing = false
	house.hit = from - house.pos
	_mark(id, -1)
	# The neighbours take back the cells they shared with it.
	for other in houses.size():
		if houses[other].standing and ((houses[other].pos - house.pos).abs() - houses[other].half - house.half).max(Vector2.ZERO).length() < 2.0 * (SKIN + CELL):
			_mark(other, other)
	fallen.append(id)
	var is_small: bool = house.type in SMALL
	for enemy: Dictionary in game.enemies:
		if gap_to(house, enemy.pos) < CRUSH_RADIUS and enemy.kind not in CameraFeedback.BOSS_KINDS:
			enemy.hp -= CRUSH_DAMAGE * (0.5 if is_small else 1.0)
			enemy.flash = 0.14
			SwarmPhysics.knock(enemy, enemy.pos - house.pos, 190.0)
	game.play_sfx(&"explosion" if is_small else &"crumble", house.pos)
	if not by_player:
		return
	destroyed += 1
	# People left something behind.
	for i in (1 if is_small else 2):
		game.crystals.append(house.pos + Vector2.from_angle(id * 2.4 + i * PI) * 24.0)
	if not is_small:
		WeaponLogic.drop_kit(game, house.pos, 0.10)
		slow_left = SLOW_TIME
		game.feedback("house")


## Speed factor of the mech in this frame.
func drag(delta: float) -> float:
	slow_left = maxf(0.0, slow_left - delta)
	return SLOW if slow_left > 0.0 else 1.0
