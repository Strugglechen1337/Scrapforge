class_name PilotRun
extends RefCounted
## A mech that is shot to pieces is not the end: for a few seconds the pilot can bail out and fight on
## foot. Tanks and other mechs stand around on the map, waiting for somebody who climbs in.
## Mech, pilot and tank each keep their own upgrades, level and experience.

enum {SEATED, FALLING, FOOT, TANK}

## Seconds to press the button, and how slow the world runs meanwhile.
const WINDOW := 3.2
const SLOWED := 0.22
const LEAP := 0.72
const LEAP_FAR := 165.0
## Nothing hurts for this long after climbing out or in.
const SAFE := 1.7
const BLAST_RADIUS := 300.0
const BLAST_DAMAGE := 240.0
## Hulls on the map.
const REACH := 74.0
const ENTER := 1.0
const FIRST_HULL := 14.0
const NEXT_HULL := Vector2(34.0, 50.0)
const MAX_HULLS := 2
## Tanks are something special: one at a time, and not another one for this many seconds.
const TANK_REST := 110.0
const HULL_NEAR := 480.0
const HULL_FAR := 950.0

var phase := SEATED
var window := 0.0
## 1 to 0 while the pilot flies out of the cockpit.
var leap := 0.0
var leap_from := Vector2.ZERO
var leap_to := Vector2.ZERO
var safe := 0.0
var mech := {}
var foot := {}
## The mech that burned out, and which one it was.
var wreck := {}
var hulls: Array[Dictionary] = []
var next_hull := 0.0
var tank_rest := 0.0
var drive := TankDrive.new()
## Body kept over the screen between the victory and the endless fight.
var body := ""
var clocks := {}
## No other gun fires while a big one is in the hands.
var busy := 0.0
var ejections := 0
var found := 0
var legend := 0


func on_foot() -> bool:
	return phase == FOOT


func driving() -> bool:
	return phase == TANK


func falling() -> bool:
	return phase == FALLING


## Begin an operation on foot without destroying a mech first.
func start_on_foot(game) -> void:
	foot = _recruit(game)
	phase = FOOT
	_wear(game, foot)
	game.hp = game.max_hp()
	next_hull = FIRST_HULL
	game.build_hud()


func untouchable() -> bool:
	return phase == FALLING or safe > 0.0 or leap > 0.0


## Radius of what the player sits in, compared with a mech.
func bulk() -> float:
	return 0.62 if phase == FOOT else (1.3 if phase == TANK else 1.0)


## The cards of the next level-up.
func pool(game) -> Array:
	match phase:
		FOOT:
			return PilotCatalog.FOOT_POOL
		TANK:
			return PilotCatalog.tank_pool(game.progress.body())
	return game.IDS


## What the mech of this run has learned, wherever the player sits now.
func mech_state(game) -> UpgradeState:
	return mech.state if mech.has("state") and phase != SEATED else game.state


## The hull is gone. Returns whether there is a way out.
func fall(game) -> void:
	if phase == FOOT:
		game.show_end(false)
		return
	if phase == FALLING or game.works.rise(game) or game.finds.rise(game):
		return
	_keep(game)
	if not mech.has("state"):
		mech = {"state": UpgradeState.new(), "level": 1, "xp": 0}
	mech["was_tank"] = phase == TANK
	phase = FALLING
	window = WINDOW
	game.hp = 0.0
	game.move_dir = Vector2.ZERO
	game.move_vel = Vector2.ZERO
	game.feedback("mech_down")
	game.play_sfx(&"explosion", game.player)
	game.world_3d.effects_3d.explode(game.player, 1)
	game.build_hud()


## Stores level, experience and upgrades of what is left behind.
func _keep(game) -> void:
	var set := {"state": game.state, "level": game.level, "xp": game.xp, "hp": game.hp}
	if phase == FOOT:
		foot = set
	elif phase == SEATED:
		mech = set


## The seconds in the falling mech. They run in real time while everything else crawls.
func count_down(game, delta: float) -> void:
	window -= delta
	if game.autoplay and window < WINDOW - 1.0:
		eject(game)
		return
	if window <= 0.0:
		# Nobody pressed the button: the seat fires by itself, at the last moment and not without a scratch.
		eject(game, true)


func eject(game, late := false) -> bool:
	if phase != FALLING:
		return false
	ejections += 1
	game.progress.stats["ejections"] += 1
	var blast: float = BLAST_DAMAGE * game.progress.damage_multiplier() * RunSimulation.threat(game)
	wreck = {"body": game.progress.body(), "pos": game.player, "tank": mech.get("was_tank", false), "yaw": game.world_3d.actor().rotation.y}
	for enemy in game.enemies:
		var gap: float = enemy.pos.distance_to(game.player)
		if gap < BLAST_RADIUS:
			DamageReport.hit(game, enemy, blast * (1.0 - 0.6 * gap / BLAST_RADIUS), "eject")
			enemy.flash = 0.15
	SwarmPhysics.knock_area(game.enemies, game.player, BLAST_RADIUS * 1.15, 620.0)
	game.enemy_shots.clear()
	game.city.blast(game, game.player, BLAST_RADIUS * 0.6, blast)
	game.world_3d.effects_3d.shell_impact(game.player, BLAST_RADIUS * 0.75, "inferno")
	game.world_3d.impacts.crater(game.player, 110.0)
	game.play_sfx(&"explosion", game.player)
	game.play_sfx(&"dash", game.player)
	game.feedback("boss_death")
	leap = 1.0
	leap_from = game.player
	leap_to = _way_out(game)
	if foot.is_empty():
		foot = _recruit(game)
	phase = FOOT
	game.progress.worn = "pilot"
	_wear(game, foot)
	game.hp = game.max_hp() * 0.35 if late else maxf(foot.hp, game.max_hp() * 0.6)
	safe = SAFE + LEAP
	if hulls.is_empty():
		next_hull = FIRST_HULL
	return true


## Away from the crowd, inside the map.
func _way_out(game) -> Vector2:
	var best := leap_from
	var score := -INF
	for i in 16:
		var spot: Vector2 = leap_from + Vector2.from_angle(TAU * i / 16.0) * LEAP_FAR
		var inside := spot.clamp(Vector2(-1750, -1150), Vector2(1750, 1150))
		var value := -inside.distance_to(spot) * 3.0
		for enemy in game.enemies:
			value -= 100.0 / maxf(enemy.pos.distance_to(inside), 25.0)
		if value > score:
			score = value
			best = inside
	return best


## The first time out of the cockpit. A pilot from a far advanced mech knows some tricks.
func _recruit(game) -> Dictionary:
	var state := UpgradeState.new()
	state.pool = PilotCatalog.FOOT_POOL
	state.upgrade(PilotCatalog.get_def(game.progress.selected_pilot).start_weapon)
	var tricks: int = game.level / 4 + int(game.progress.pilot_level("training"))
	for i in mini(tricks, 9):
		var known: Array = PilotCatalog.FOOT_POOL.filter(func(id): return state.can_upgrade(id) and (state.level(id) > 0 or id not in PilotCatalog.GUNS))
		if not known.is_empty():
			state.upgrade(known[game.dice.randi_range(0, known.size() - 1)])
	game.progress.worn = "pilot"
	game.state = state
	return {"state": state, "level": 1, "xp": 0, "hp": game.max_hp()}


func _wear(game, set: Dictionary) -> void:
	game.state = set.state
	game.level = set.level
	game.xp = set.xp
	clocks.clear()
	busy = 0.0
	game.fire_clock = 0.3
	game.move_vel = Vector2.ZERO
	game.dash.time_left = 0.0
	game.world_3d.change_body()
	game.build_hud()


func update(game, delta: float) -> void:
	safe = maxf(0.0, safe - delta)
	busy = maxf(0.0, busy - delta)
	if leap > 0.0:
		leap = maxf(0.0, leap - delta / LEAP)
		var done := 1.0 - leap
		game.player = leap_from.lerp(leap_to, done * (2.0 - done))
		if leap <= 0.0:
			game.world_3d.actor().land()
			game.world_3d.effects_3d.step_dust(Vector3(game.player.x / 50.0, 0.0, game.player.y / 50.0))
		return
	if phase != FOOT and phase != TANK:
		return
	if not game.mission.hulls_wait():
		_scatter(game, delta)
	if game.ride.riding():
		return
	for hull in hulls:
		if hull.pos.distance_to(game.player) < REACH and not (phase == TANK and game.progress.body() == hull.id):
			hull.entering += delta / ENTER
			if hull.entering >= 1.0:
				board(game, hull)
				return
		else:
			hull.entering = maxf(0.0, hull.entering - delta * 2.0)


## Now and then another hull turns up somewhere in the ruins.
func _scatter(game, delta: float) -> void:
	tank_rest = maxf(0.0, tank_rest - delta)
	next_hull -= delta * (1.0 if phase == FOOT else 0.35)
	if next_hull > 0.0:
		return
	next_hull = game.dice.randf_range(NEXT_HULL.x, NEXT_HULL.y) * (1.0 - 0.07 * game.progress.pilot_level("salvage"))
	if hulls.size() >= MAX_HULLS:
		# The one that is furthest away gives its place up, but never a legend.
		var far := {}
		for hull in hulls:
			if hull.id not in PilotCatalog.LEGENDARY and hull.pos.distance_to(game.player) > 900.0 and (far.is_empty() or hull.pos.distance_to(game.player) > far.pos.distance_to(game.player)):
				far = hull
		if far.is_empty():
			return
		hulls.erase(far)
	var id := PilotCatalog.draw_hull(game.progress.pilot_level("salvage") * 2.0, game.dice.randf(), tank_rest <= 0.0 and phase == FOOT)
	if PilotCatalog.is_tank(id):
		tank_rest = TANK_REST
	place(game, id)


func place(game, id: String, at := Vector2.INF) -> Dictionary:
	if not at.is_finite():
		at = game.player + Vector2(HULL_NEAR, 0)
		for i in 40:
			var spot: Vector2 = game.player + Vector2.from_angle(game.dice.randf() * TAU) * game.dice.randf_range(HULL_NEAR, HULL_FAR)
			if absf(spot.x) > 1650.0 or absf(spot.y) > 1050.0 or game.city.near(spot) >= 0:
				continue
			if hulls.any(func(hull): return hull.pos.distance_to(spot) < 320.0):
				continue
			at = spot
			break
	var hull := {"id": id, "pos": at.clamp(Vector2(-1650, -1050), Vector2(1650, 1050)), "yaw": game.dice.randf() * TAU, "entering": 0.0}
	hulls.append(hull)
	if id in PilotCatalog.LEGENDARY:
		game.play_sfx(&"level_up", hull.pos, 0.7)
	return hull


## The hull the arrow at the edge of the screen shows: a legend first, then the nearest.
func beacon(game) -> Dictionary:
	var best := {}
	var near := INF
	for hull in hulls:
		var gap: float = hull.pos.distance_to(game.player) * (0.2 if hull.id in PilotCatalog.LEGENDARY else 1.0)
		if gap < near:
			near = gap
			best = hull
	return best


func board(game, hull: Dictionary) -> void:
	hulls.erase(hull)
	_keep(game)
	found += 1
	game.progress.stats["hulls"] += 1
	var id: String = hull.id
	game.player = hull.pos
	game.progress.worn = id
	body = ""
	if PilotCatalog.is_tank(id):
		var state := UpgradeState.new()
		state.pool = PilotCatalog.tank_pool(id)
		# Who learned to fight on foot also knows how to lay a gun.
		for i in clampi(1 + int(foot.level) / 5, 1, 4):
			state.upgrade(PilotCatalog.TANK_GUNS[id])
		if foot.level >= 6:
			state.upgrade("coax")
		phase = TANK
		drive.start(Vector2(sin(hull.yaw), cos(hull.yaw)))
		_wear(game, {"state": state, "level": 1, "xp": 0})
		game.hp = game.max_hp()
	else:
		var own: Dictionary = mech if mech.has("state") else {"state": UpgradeState.new(), "level": 1, "xp": 0}
		phase = SEATED
		if id == "salvaged":
			# Its gatling and its launcher are still on it.
			for weapon in ["minigun", "rocket"]:
				if own.state.can_upgrade(weapon):
					own.state.upgrade(weapon)
		else:
			legend += 1
			game.progress.stats["legends"] += 1
		mech = own
		_wear(game, own)
		game.hp = game.max_hp() * (0.75 if id == "salvaged" else 1.0)
		wreck = {}
		hulls.clear()
	safe = SAFE
	SwarmPhysics.knock_area(game.enemies, game.player, 190.0, 420.0)
	game.world_3d.effects_3d.shock_ring(game.player, 190.0, true)
	if not ComicLook.lite():
		game.world_3d.effects_3d.blow(game.player, "shock", 2.6, 0.9)
	game.world_3d.effects_3d.burst(game.player, "level_up")
	game.play_sfx(&"level_up", game.player, 0.85)
	game.feedback("stomp")


## The mech that was put together on the map: the chosen one from the hangar with a gun that was found.
func climb_in(game, gun: String, at: Vector2) -> void:
	_keep(game)
	var state := UpgradeState.new()
	for i in 3:
		state.upgrade(gun)
	state.upgrade("armor")
	mech = {"state": state, "level": 1, "xp": 0}
	phase = SEATED
	game.progress.worn = ""
	game.player = at
	hulls.clear()
	_wear(game, mech)
	game.hp = game.max_hp()
	safe = SAFE
	SwarmPhysics.knock_area(game.enemies, at, 260.0, 520.0)
	game.world_3d.effects_3d.shock_ring(at, 230.0, true)
	game.world_3d.effects_3d.burst(at, "level_up")
	game.play_sfx(&"level_up", at, 0.85)
	game.feedback("stomp")


## The own mech runs again, with everything it has learned, but far from whole.
func climb_back(game, hull: float) -> void:
	_keep(game)
	var own: String = wreck.body
	game.player = wreck.pos
	phase = SEATED
	game.progress.worn = "" if own == game.progress.selected_chassis else own
	body = ""
	hulls.clear()
	wreck = {}
	_wear(game, mech)
	game.hp = game.max_hp() * hull
	safe = SAFE
	SwarmPhysics.knock_area(game.enemies, game.player, 230.0, 480.0)
	game.world_3d.effects_3d.shock_ring(game.player, 210.0, true)
	game.world_3d.effects_3d.burst(game.player, "level_up")
	game.play_sfx(&"level_up", game.player, 0.85)
	game.feedback("stomp")


## How the player moves on tracks. Returns the way of this step.
func roll(game, delta: float) -> Vector2:
	var def := ChassisCatalog.get_def(game.progress.body())
	var top: float = def.base_speed * game.progress.speed_multiplier() + ModuleStats.speed_bonus(game.state)
	if not def.get("hover", false):
		top *= game.city.drag(delta)
	return drive.step(def, game.move_dir, top, delta)


## Whoever stands in the way of a tank is run over.
func crush(game, delta: float) -> void:
	var def := ChassisCatalog.get_def(game.progress.body())
	var pace: float = drive.velocity.length() / maxf(def.base_speed, 1.0)
	if pace < 0.25 and not game.dash.active():
		return
	var way: Vector2 = game.dash.direction if game.dash.active() else drive.velocity.normalized()
	var hit: float = def.ram * (1.0 + 0.18 * game.state.level("engine")) * game.progress.damage_multiplier() * RunSimulation.threat(game) * (2.5 if game.dash.active() else pace)
	for enemy in game.enemies:
		var offset: Vector2 = enemy.pos - game.player
		if offset.length() < 74.0 and offset.dot(way) > -20.0:
			DamageReport.hit(game, enemy, hit * delta, "crush")
			enemy.flash = maxf(enemy.get("flash", 0.0), 0.05)
	SwarmPhysics.plough(game.enemies, game.player, way, 66.0, 190.0)
