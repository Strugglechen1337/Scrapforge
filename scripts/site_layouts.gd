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
const MOST := {"stand": 6, "cont_d": 7}


static func fill(city: CityBlocks, site: String, rng: RandomNumberGenerator) -> void:
	if site == "yard":
		_fill_yard(city, rng)
	else:
		_fill_hall(city, rng)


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
	if site == "yard":
		return ComicLook.shader_material("yard_ground", {"road_step": YARD_STEP, "road": YARD_ROAD, "tracks": Vector2(TRACKS[0], TRACKS[1]), "lamps": PackedVector2Array(YARD_LAMPS), "craters": PackedVector3Array([
			Vector3(10.6, -5.2, 0.8), Vector3(-9.0, 9.0, 1.0), Vector3(27.4, 8.6, 1.5), Vector3(-29.0, -13.8, 1.3), Vector3(14.0, 18.4, 1.2),
			Vector3(-14.8, -14.6, 1.0), Vector3(31.5, -16.0, 1.4), Vector3(-31.0, 18.0, 1.2), Vector3(48.0, 0.8, 1.6), Vector3(-47.0, -6.0, 1.5)])})
	return ComicLook.shader_material("hall_ground", {"bay": HALL_STEP, "lane": LANE, "fans": PackedVector2Array(FANS), "pools": PackedVector3Array(HALL_POOLS), "craters": PackedVector3Array()})


## Everything around the playfield. `put` takes model, position, yaw and size.
static func edge(site: String, put: Callable, rng: RandomNumberGenerator) -> void:
	if site == "yard":
		_yard_edge(put, rng)
	else:
		_hall_edge(put)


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
	if site != "hall":
		return []
	return [
		[Vector3(-12, 3.4, -23.4), Color("ff9a4a"), 9.0], [Vector3(12, 4.2, -23.4), Color("a8ccff"), 10.0],
		[Vector3(-35.4, 4.0, -9), Color("a8ccff"), 10.0], [Vector3(35.4, 3.4, 9), Color("ff9a4a"), 9.0],
		[Vector3(-35.4, 3.4, 12), Color("ff9a4a"), 9.0], [Vector3(35.4, 4.2, -9), Color("a8ccff"), 10.0]]


## Where steam or smoke rises.
static func vents(site: String) -> PackedVector2Array:
	if site == "yard":
		return PackedVector2Array([Vector2(10.6, -5.2), Vector2(-9.0, 9.0), Vector2(27.4, 8.6), Vector2(-29.0, -13.8), Vector2(-14.8, -14.6), Vector2(31.5, -16.0), Vector2(14.0, 18.4), Vector2(-31.0, 18.0)])
	return PackedVector2Array([Vector2(-7.4, -6.6), Vector2(15.8, 6.4), Vector2(-15.6, 9.6), Vector2(7.6, -11.0), Vector2(29.6, -8.6), Vector2(-30.4, -9.0), Vector2(0, 11.0), Vector2(24, 14.0), Vector2(-24, -4.0)])
