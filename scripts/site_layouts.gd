class_name SiteLayouts
extends RefCounted
## What stands where in the freight yard and the factory hall. The ruined city lays itself out in CityBlocks.
## All numbers are metres. The grounds are painted by yard_ground.gdshader and hall_ground.gdshader.

const YARD_STEP := 22.0
const YARD_ROAD := 2.1
const TRACKS := [-9.0, 13.0]
const HALL_STEP := Vector2(24.0, 18.0)
const LANE := 1.55
const FAN_ROOM := 2.0

const YARD_LAMPS: Array[Vector2] = [
	Vector2(-4.0, -3.4), Vector2(4.0, 3.4), Vector2(18.2, -3.2), Vector2(25.8, 3.2),
	Vector2(-25.8, -3.2), Vector2(-18.2, 3.2), Vector2(3.4, -18.0), Vector2(-3.4, 19.6)]
const FANS: Array[Vector2] = [
	Vector2(-7.4, -6.6), Vector2(15.8, 6.4), Vector2(-15.6, 9.6), Vector2(7.6, -11.0), Vector2(29.6, -8.6), Vector2(-30.4, -9.0)]
## x, z, warmth (0 cold ceiling lamp, 1 fire)
const HALL_POOLS: Array[Vector3] = [
	Vector3(-3.0, -2.0, 0.0), Vector3(-16.0, -11.0, 0.9), Vector3(14.0, -9.0, 0.0), Vector3(12.0, 8.5, 0.8), Vector3(-13.0, 7.0, 0.0),
	Vector3(31.0, -3.0, 0.85), Vector3(-31.0, 0.5, 0.0), Vector3(1.0, 20.0, 0.9), Vector3(29.0, 18.0, 0.0), Vector3(-28.0, -20.0, 0.15)]

const YARD_GOODS := ["cont_a", "cont_a", "cont_b", "cont_b", "cont_c", "cont_d", "crates", "crates", "forklift"]
const HALL_GOODS := ["cases_a", "cases_a", "cases_a", "cases_b", "cases_b", "generator", "generator", "stand", "robot_arm", "robot_arm", "gripper", "desk"]
## Heavy models only a few times.
const MOST := {"stand": 6, "cont_d": 7, "reactor_pod": 5, "ice_hut": 9, "ice_dish": 5, "barracks": 10, "dead_torso": 9, "dead_hand": 6, "vat": 7, "army_tank": 9}
## The later arenas share one plan: lots between roads, `goods` on the lots and `walls` around them.
## "style" picks the ground in site_ground.gdshader.
const SITES := {
	"reactor": {"style": 0, "step": Vector2(22.0, 23.0), "road": 2.1, "per": 27.0, "margin": 1.9,
		"goods": ["drums", "drums", "drums", "pump", "pump", "transformer", "transformer", "reactor_pod", "generator", "cont_c", "crates"]},
	"ice": {"style": 1, "step": Vector2(24.0, 21.0), "road": 2.0, "per": 29.0, "margin": 0.4,
		"goods": ["ice_block", "ice_block", "ice_block", "ice_block", "ice_hut", "ice_dish", "crates", "cont_c", "jeep", "drums"]},
	"base": {"style": 2, "step": Vector2(24.0, 22.0), "road": 2.3, "per": 28.0, "margin": 0.4,
		"goods": ["sandbags", "sandbags", "sandbags", "barracks", "barracks", "fuel_truck", "army_tank", "army_tank", "crates", "jeep", "cases_a", "drums"]},
	"factory": {"style": 3, "step": Vector2(20.0, 20.0), "road": 1.7, "per": 25.0, "margin": 0.4,
		"goods": ["press", "press", "belt", "belt", "belt", "vat", "robot_arm", "robot_arm", "generator", "cases_a", "cases_b"]},
	"graveyard": {"style": 4, "step": Vector2(23.0, 21.0), "road": 2.1, "per": 26.0, "margin": 0.2,
		"goods": ["scrap_heap", "scrap_heap", "scrap_heap", "dead_torso", "dead_head", "dead_head", "dead_hand", "dead_leg", "dead_leg", "car_a", "bus"]},
}
const CRATERS: Array[Vector3] = [
	Vector3(8.6, -6.2, 0.9), Vector3(-9.0, 8.0, 1.1), Vector3(27.4, 8.6, 1.5), Vector3(-29.0, -13.8, 1.3), Vector3(14.0, 17.4, 1.2),
	Vector3(-14.8, -14.6, 1.0), Vector3(31.5, -16.0, 1.4), Vector3(-31.0, 17.0, 1.2), Vector3(48.0, 0.8, 1.6), Vector3(-47.0, -6.0, 1.5)]


static func fill(city: CityBlocks, site: String, rng: RandomNumberGenerator) -> void:
	if SITES.has(site):
		_fill_site(city, SITES[site], rng)
	elif site == "yard":
		_fill_yard(city, rng)
	else:
		_fill_hall(city, rng)


static func _fill_site(city: CityBlocks, plan: Dictionary, rng: RandomNumberGenerator) -> void:
	var step: Vector2 = plan.step
	var gap: float = plan.road + plan.margin
	for bx in range(-2, 2):
		for bz in range(-2, 2):
			var from := (Vector2(bx, bz) * step + Vector2.ONE * gap).max(Vector2(-35, -23))
			var to := (Vector2(bx + 1, bz + 1) * step - Vector2.ONE * gap).min(Vector2(35, 23))
			if to.x - from.x > 2.0 and to.y - from.y > 2.0:
				_scatter(city, rng, plan.goods, Rect2(from, to - from), plan.per, 0.6, [])


static func _fill_yard(city: CityBlocks, rng: RandomNumberGenerator) -> void:
	for lamp in YARD_LAMPS:
		city.place("lamp", rng.randi() % 4, lamp)
	# One portal crane per track, wagons on the rest of the rails.
	var cranes := [[TRACKS[0], 9.0 + rng.randf_range(-2.0, 3.0)], [TRACKS[1], -11.0 + rng.randf_range(-3.0, 3.0)]]
	for crane: Array in cranes:
		city.place("crane", 0 if rng.randf() < 0.5 else 2, Vector2(crane[1], crane[0]))
	for track: float in TRACKS:
		for x: float in [-30.0, -16.0, -6.2, 6.2, 16.0, 30.0]:
			if rng.randf() < 0.62:
				city.place("wagon_load" if rng.randf() < 0.5 else "wagon", 2 * (rng.randi() % 2), Vector2(x + rng.randf_range(-1.5, 1.5), track))
	for x_range: Vector2 in [Vector2(-35, -24.5), Vector2(-19.5, -2.5), Vector2(2.5, 19.5), Vector2(24.5, 35)]:
		for z_range: Vector2 in [Vector2(-23, -10.2), Vector2(-7.8, -2.5), Vector2(2.5, 11.8), Vector2(14.2, 23)]:
			_scatter(city, rng, YARD_GOODS, Rect2(x_range.x, z_range.x, x_range.y - x_range.x, z_range.y - z_range.x), 30.0, 0.75, [])


static func _fill_hall(city: CityBlocks, rng: RandomNumberGenerator) -> void:
	for x_range: Vector2 in [Vector2(-35, -26.2), Vector2(-21.8, -2.2), Vector2(2.2, 21.8), Vector2(26.2, 35)]:
		for z_range: Vector2 in [Vector2(-23.2, -20.2), Vector2(-15.8, -2.2), Vector2(2.2, 15.8), Vector2(20.2, 23.2)]:
			_scatter(city, rng, HALL_GOODS, Rect2(x_range.x, z_range.x, x_range.y - x_range.x, z_range.y - z_range.x), 24.0, 0.6, FANS)


## Fills an area with one object per `per` square metres, as far as they fit.
static func _scatter(city: CityBlocks, rng: RandomNumberGenerator, goods: Array, area: Rect2, per: float, straight: float, keep_free: Array) -> void:
	var wanted := roundi(area.get_area() / per)
	for _try in wanted * 5:
		if wanted <= 0:
			return
		var type: String = goods[rng.randi() % goods.size()]
		if city.count(type) >= MOST.get(type, 30):
			continue
		var quarter := (0 if rng.randf() < straight else 1) + 2 * (rng.randi() % 2)
		var half := CityBlocks.half_of(type, quarter)
		var room := area.grow_individual(-half.x, -half.y, -half.x, -half.y)
		if room.size.x <= 0.0 or room.size.y <= 0.0:
			continue
		var at := room.position + Vector2(rng.randf(), rng.randf()) * room.size
		var blocked := false
		for spot: Vector2 in keep_free:
			var gap := (spot - at).abs() - half
			blocked = blocked or (gap.x < FAN_ROOM and gap.y < FAN_ROOM)
		if not blocked and city.place(type, quarter, at):
			wanted -= 1


## Ground material of a site.
static func ground(site: String) -> ShaderMaterial:
	if SITES.has(site):
		var plan: Dictionary = SITES[site]
		return ComicLook.shader_material("site_ground", {"style": plan.style, "grid": plan.step, "road": plan.road, "craters": PackedVector3Array(CRATERS if site != "factory" else [])})
	if site == "yard":
		return ComicLook.shader_material("yard_ground", {"road_step": YARD_STEP, "road": YARD_ROAD, "tracks": Vector2(TRACKS[0], TRACKS[1]), "lamps": PackedVector2Array(YARD_LAMPS), "craters": PackedVector3Array([
			Vector3(10.6, -5.2, 0.8), Vector3(-9.0, 9.0, 1.0), Vector3(27.4, 8.6, 1.5), Vector3(-29.0, -13.8, 1.3), Vector3(14.0, 18.4, 1.2),
			Vector3(-14.8, -14.6, 1.0), Vector3(31.5, -16.0, 1.4), Vector3(-31.0, 18.0, 1.2), Vector3(48.0, 0.8, 1.6), Vector3(-47.0, -6.0, 1.5)])})
	return ComicLook.shader_material("hall_ground", {"bay": HALL_STEP, "lane": LANE, "fans": PackedVector2Array(FANS), "pools": PackedVector3Array(HALL_POOLS), "craters": PackedVector3Array()})


## Everything around the playfield. `put` takes model, position, yaw and size.
static func edge(site: String, put: Callable, rng: RandomNumberGenerator) -> void:
	if SITES.has(site):
		_site_edge(site, put, rng)
	elif site == "yard":
		_yard_edge(put, rng)
	else:
		_hall_edge(put)


## A closed row along all four sides, low towards the camera, and the big things behind it.
static func _site_edge(site: String, put: Callable, rng: RandomNumberGenerator) -> void:
	var walls: Array = {"reactor": ["yard_wall", "yard_low", 4.0], "ice": ["ice_cliff", "ice_low", 4.0], "base": ["yard_wall", "yard_low", 4.0],
		"factory": ["rock_wall", "hall_low", 6.0], "graveyard": ["scrap_wall", "", 4.0]}[site]
	var wide: float = walls[2]
	var jitter := 0.5 if site in ["ice", "graveyard"] else 0.0
	for i in range(-ceili(40.0 / wide), ceili(40.0 / wide) + 1):
		var x := i * wide
		put.call(walls[0], Vector3(x, 0, -26.2 - rng.randf() * jitter), 0.0, rng.randf_range(1.0, 1.0 + jitter * 0.35))
		if walls[1] != "":
			put.call(walls[1], Vector3(x, 0, 25.8), PI if site == "factory" else 0.0)
	for side: float in [-1.0, 1.0]:
		for i in range(-ceili(24.0 / wide), ceili(24.0 / wide) + 1):
			put.call(walls[0], Vector3(side * (38.2 + rng.randf() * jitter), 0, i * wide), -side * PI * 0.5, rng.randf_range(1.0, 1.0 + jitter * 0.35))
	match site:
		"reactor":
			for entry: Array in [[-27.0, -34.5, 1.15], [-14.5, -36.0, 1.0], [30.0, -35.0, 1.2]]:
				put.call("cooling_tower", Vector3(entry[0], 0, entry[1]), rng.randf_range(0, TAU), entry[2])
			put.call("reactor_dome", Vector3(4.0, 0, -33.0), 0.0, 1.1)
			put.call("reactor_dome", Vector3(-45.5, 0, 3.0), 0.0)
			put.call("cooling_tower", Vector3(46.5, 0, -8.0), 1.0)
			for at: Vector3 in [Vector3(15.5, 0, -31.0), Vector3(20.5, 0, -31.4), Vector3(44.0, 0, 9.0), Vector3(-43.5, 0, -14.0)]:
				put.call("tank", at, rng.randf_range(0, TAU))
			for x: float in [-33.0, -11.0, 11.0, 33.0]:
				put.call("yard_tower", Vector3(x, 0, -26.2), 0.0)
		"base":
			for x: float in [-24.0, 0.0, 24.0]:
				put.call("watchtower", Vector3(x + 3.4, 0, -28.6), 0.0)
			for z: float in [-12.0, 12.0]:
				put.call("watchtower", Vector3(-40.6, 0, z), PI * 0.5)
				put.call("watchtower", Vector3(40.6, 0, z), -PI * 0.5)
			for i in 9:
				put.call("barracks", Vector3(-36.0 + i * 8.6, 0, -34.0), PI * 0.5, 1.7)
			put.call("tower_crane", Vector3(14.0, 0, -30.6), 0.5)
			put.call("shed", Vector3(-12.0, 0, -30.8), 0.0, 1.2)
		"ice":
			for i in 11:
				put.call("ice_cliff", Vector3(-40.0 + i * 8.0, 0, -32.0 - rng.randf_range(0, 2)), 0.0, rng.randf_range(1.5, 2.1))
			for at: Vector3 in [Vector3(-20, 0, -24.4), Vector3(9, 0, -24.4), Vector3(36.2, 0, -6), Vector3(-36.2, 0, 10)]:
				put.call("ice_block", at, rng.randf_range(0, TAU), rng.randf_range(1.0, 1.3))
			for i in 26:
				put.call("ice_low", Vector3(rng.randf_range(-34, 34), -0.12, rng.randf_range(-22, 22)), rng.randf_range(0, TAU), rng.randf_range(0.22, 0.4))
		"graveyard":
			for entry: Array in [[-24.0, 0.2, 1.0], [2.0, -0.15, 1.2], [27.0, 0.1, 1.05]]:
				put.call("dead_titan", Vector3(entry[0], 0, -30.6), entry[1], entry[2])
			put.call("dead_titan", Vector3(-41.6, 0, -4.0), PI * 0.5)
			put.call("dead_titan", Vector3(41.6, 0, 8.0), -PI * 0.5)
			for i in 20:
				put.call("scrap_heap", Vector3(-38.0 + i * 4.0, 0, 25.8), rng.randf_range(0, TAU), rng.randf_range(0.7, 1.1))
			for x: float in [-13.0, 15.0]:
				put.call("tower_crane", Vector3(x, 0, -31.0), rng.randf_range(-0.6, 0.6))
			for i in 40:
				put.call("rubble_a" if i % 3 else "rubble_b", Vector3(rng.randf_range(-34, 34), -0.03, rng.randf_range(-22, 22)), rng.randf_range(0, TAU), rng.randf_range(0.3, 0.6))


static func _yard_edge(put: Callable, rng: RandomNumberGenerator) -> void:
	# North wall: towers and walkways at the roads, four modules of four metres in between.
	for road in 3:
		var x := (road - 1) * YARD_STEP
		put.call("yard_bridge", Vector3(x, 0, -26), 0.0)
		for side: float in [-1.0, 1.0]:
			put.call("yard_tower", Vector3(x + side * 3.0, 0, -26), 0.0)
			put.call("yard_tower", Vector3(x + side * 3.0, 0, 26.4), PI, 0.55)
	for start: float in [-41.0, -19.0, 3.0, 25.0]:
		for i in 4:
			put.call("yard_wall", Vector3(start + 2.0 + i * 4.0, 0, -26), 0.0)
			put.call("yard_low", Vector3(start + 2.0 + i * 4.0, 0, 26.4), 0.0)
	for side: float in [-1.0, 1.0]:
		var turn := -side * PI * 0.5
		var x := side * 38.0
		put.call("yard_bridge", Vector3(x, 0, 0), turn)
		for end: float in [-1.0, 1.0]:
			put.call("yard_tower", Vector3(x, 0, end * 3.0), turn)
			for i in 6:
				var z := end * (5.0 + i * 4.0)
				put.call("yard_tunnel" if z in TRACKS else "yard_wall", Vector3(x, 0, z), turn)
	# Behind the walls.
	put.call("tower_crane", Vector3(-31.0, 0, -29.6), 0.35)
	put.call("tower_crane", Vector3(13.0, 0, -30.4), PI - 0.5, 1.05)
	put.call("tower_crane", Vector3(42.6, 0, 9.0), PI * 0.5)
	for x: float in [-13.0, 28.0]:
		put.call("shed", Vector3(x, 0, -30.6), 0.0, 1.2)
	put.call("shed", Vector3(-42.6, 0, -11.0), PI * 0.5, 1.1)
	put.call("shed", Vector3(42.8, 0, -13.0), -PI * 0.5, 1.1)
	for at: Vector3 in [Vector3(5.5, 0, -31.0), Vector3(37.0, 0, -31.5), Vector3(-39.0, 0, -32.0), Vector3(-42.8, 0, 9.5), Vector3(43.4, 0, -21.0), Vector3(-43.4, 0, 18.0), Vector3(43.6, 0, 19.0)]:
		put.call("tank", at, rng.randf_range(0, TAU), rng.randf_range(0.95, 1.15))
	for i in 12:
		var x := -40.0 + i * 7.3
		if absf(fposmod(x + YARD_STEP * 0.5, YARD_STEP) - YARD_STEP * 0.5) > 4.0:
			put.call(["cont_a", "cont_b", "cont_d"][i % 3], Vector3(x, 0, -36.0 - rng.randf_range(0, 2)), 0.0, 1.15)
	for side: float in [-1.0, 1.0]:
		for i in 6:
			put.call(["cont_b", "cont_d", "cont_a"][i % 3], Vector3(side * (47.0 + rng.randf_range(0, 1.5)), 0, -22.0 + i * 8.6), PI * 0.5, 1.15)
	# Small things that lost their owner.
	for i in 40:
		put.call("rubble_a" if i % 3 else "rubble_b", Vector3(rng.randf_range(-34, 34), -0.03, rng.randf_range(-22, 22)), rng.randf_range(0, TAU), rng.randf_range(0.2, 0.42))


static func _hall_edge(put: Callable) -> void:
	for i in 13:
		var x := (i - 6) * 6.0
		put.call("hall_gate" if absf(fposmod(x + 12.0, 24.0) - 12.0) < 0.1 else "hall_wall", Vector3(x, 0, -26.6), 0.0)
		put.call("hall_low", Vector3(x, 0, 25.6), PI)
	for side: float in [-1.0, 1.0]:
		for i in 9:
			var z := (i - 4) * 6.0
			put.call("hall_gate" if absf(z) in [0.0, 18.0] else "hall_wall", Vector3(side * 38.6, 0, z), -side * PI * 0.5)


## Lamps with a real light, as [position, colour, range].
static func lights(site: String) -> Array:
	if site == "factory":
		var out := []
		for x: float in [-28.0, -10.0, 10.0, 28.0]:
			out.append([Vector3(x, 3.4, -23.6), Color("ff8038"), 10.0])
		for z: float in [-12.0, 9.0]:
			out.append([Vector3(-35.4, 3.4, z), Color("ff8038"), 9.0])
			out.append([Vector3(35.4, 3.4, z), Color("ff8038"), 9.0])
		return out
	if site != "hall":
		return []
	return [
		[Vector3(-12, 3.4, -23.4), Color("ff9a4a"), 9.0], [Vector3(12, 4.2, -23.4), Color("a8ccff"), 10.0],
		[Vector3(-35.4, 4.0, -9), Color("a8ccff"), 10.0], [Vector3(35.4, 3.4, 9), Color("ff9a4a"), 9.0],
		[Vector3(-35.4, 3.4, 12), Color("ff9a4a"), 9.0], [Vector3(35.4, 4.2, -9), Color("a8ccff"), 10.0]]


## Where steam or smoke rises.
static func vents(site: String) -> PackedVector2Array:
	if SITES.has(site):
		var out := PackedVector2Array()
		for crater in CRATERS:
			out.append(Vector2(crater.x, crater.y))
		return out
	if site == "yard":
		return PackedVector2Array([Vector2(10.6, -5.2), Vector2(-9.0, 9.0), Vector2(27.4, 8.6), Vector2(-29.0, -13.8), Vector2(-14.8, -14.6), Vector2(31.5, -16.0), Vector2(14.0, 18.4), Vector2(-31.0, 18.0)])
	return PackedVector2Array([Vector2(-7.4, -6.6), Vector2(15.8, 6.4), Vector2(-15.6, 9.6), Vector2(7.6, -11.0), Vector2(29.6, -8.6), Vector2(-30.4, -9.0), Vector2(0, 11.0), Vector2(24, 14.0), Vector2(-24, -4.0)])
