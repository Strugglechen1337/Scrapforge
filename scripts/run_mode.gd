class_name RunMode
extends RefCounted
## What a run is about. The usual one is to last until the boss comes; the others send the player to defend,
## to recover, to escort or to build the mech first. Modes3D shows what stands around, MissionPanel the goal.

const IDS := ["", "fortress", "salvage", "convoy", "scrapyard", "boss_rush", "foot"]
const INFO := {
	"": {"title": "ÜBERLEBEN", "text": "Fünf Minuten im Schwarm, dann kommt der Boss. Der klassische Einsatz.", "won": "ARENA GESICHERT"},
	"fortress": {"title": "FESTUNG", "text": "Verteidige den Reaktor mit vier Geschütztürmen. Sechs Wellen, dann der Boss.", "hint": "Halte den Schwarm vom Reaktor fern", "won": "FESTUNG GEHALTEN", "lost": "REAKTOR ZERSTÖRT"},
	"salvage": {"title": "BERGUNG", "text": "Fünf Mech-Bauteile liegen in den Ruinen. Grab sie aus und schaff sie zum Landungsschiff.", "hint": "Folge der Peilung zu fünf Bauteilen", "won": "BAUTEILE AUSGEFLOGEN"},
	"convoy": {"title": "KONVOI", "text": "Bring den Transporter quer durch die Zone. Er fährt nur, solange du bei ihm bist.", "hint": "Bleib beim Transporter und halte ihn heil", "won": "KONVOI ANGEKOMMEN", "lost": "TRANSPORTER VERLOREN"},
	"scrapyard": {"title": "SCHROTTPLATZ", "text": "Du startest zu Fuß. Finde Beine, Reaktor, Cockpit und eine Waffe und bau dir deinen Mech.", "hint": "Hol die Teile zum Montagestand", "won": "AUS SCHROTT ZUM SIEG"},
	"boss_rush": {"title": "BOSS-RUSH", "text": "Alle fünf Kolosse nacheinander, mit kurzer Pause dazwischen.", "won": "ALLE KOLOSSE BESIEGT"},
	"foot": {"title": "ZU FUSS", "text": "Kein Mech, nur Rüstung und Gewehr. Such dir unterwegs etwas mit Panzerung.", "won": "ARENA GESICHERT"},
}
## Tasks of RunEvents that still fit in. The others have enough to do.
const TASKS := {"fortress": ["hauler", "ring"], "salvage": [], "convoy": [], "scrapyard": ["hauler", "ring", "zone", "rescue", "towers", "outpost"]}
## Only the foot soldiers of the swarm go for the goal. Whatever rams or explodes stays after the player.
const RAIDERS := [0, 1, 2, 4, 8]
const RAID_SHARE := 0.6
## A raider turns round when the player is this close.
const IN_THE_WAY := 130.0
const REPAIR_GREEN := Color("57d16a")

const WAVES := 6
const WAVE_TIME := 33.0
const WAVE_BREAK := 10.0
const CORE_HP := 1500.0
const CORE_HEAL := 0.012
const TOWER_HP := 300.0
const TOWER_FIX := 2.6
const TOWER_NEAR := 105.0

const PARTS := 5
const PART_HOLD := 8.0
const PART_REACH := 125.0
const BEARING_TIME := 24.0
const PAD_HOLD := 14.0
const PAD_REACH := 165.0
const LANDING := 3.4

const TRUCK_HP := 1100.0
const TRUCK_SPEED := 24.0
const TRUCK_NEAR := 400.0
const TRUCK_HEAL := 0.014
const BLOCKS := [0.17, 0.36, 0.56, 0.78]
## The last road block is held by the boss.
const BLOCK_HOLD := 6.0
const BLOCK_REACH := 150.0
const LANE_CELL := 60.0

const FIND_HOLD := 3.6
const FIND_REACH := 105.0
const FRAME_REACH := 150.0
const WELD_TIME := 1.8
const BUILT_BOSS := 170.0
const GUNS := ["minigun", "laser", "rocket", "flamethrower", "plasma", "autocannon"]
const PIECES := {"legs": "BEINE", "reactor": "REAKTOR", "cockpit": "COCKPIT", "gun": "WAFFE"}

var id := ""
var failed := false
## What has to stay whole: pos, way, hull (half length), radius, hp, max_hp. Empty in most modes.
var core := {}
## Places to stand at: what, pos, reach, need, hold, done, age, and a word for the pointer.
var spots: Array[Dictionary] = []
var stage := 0
var clock := 0.0
var wave := 0
var count := 0
## The goal in words, and how far it is.
var line := ""
var share := 0.0
var tint := ScrapUI.CYAN
var path := PackedVector2Array()
var at_path := 0
var gone := 0.0
var length := 1.0
var rolling := false
var frame := Vector2.INF
var carrying := ""
var mounted: Array[String] = []
var gun := ""
var bites := 0
var alarm_at := -99.0


static func info(which: String) -> Dictionary:
	return INFO.get(which, INFO[""])


## Starts a run of this kind from any screen.
static func start(game, which: String) -> void:
	match which:
		"boss_rush":
			game.start_boss_rush()
		"foot":
			game.start_foot_mission()
		_:
			game.start_game()
			if which in ["fortress", "salvage", "convoy", "scrapyard"]:
				game.mission.begin(game, which)


func begin(game, which: String) -> void:
	id = which
	clock = 0.0
	var minutes := {"fortress": 290.0, "salvage": INF, "convoy": INF, "scrapyard": INF}
	game.boss_at = minutes[which]
	match which:
		"fortress":
			_open_ground(game, Vector2(0, -170), 330.0)
			core = {"pos": Vector2(0, -170), "way": Vector2.RIGHT, "hull": 36.0, "radius": 58.0, "hp": CORE_HP, "max_hp": CORE_HP}
			var posts: Array[Vector2] = []
			for off: Vector2 in [Vector2(-265, -150), Vector2(265, -150), Vector2(-265, 160), Vector2(265, 160)]:
				posts.append(core.pos + off)
			game.allies.raise_towers(game, posts)
			for tower in game.allies.towers:
				tower.ours = true
				tower["hp"] = TOWER_HP
				tower["fix"] = 0.0
			game.boss_at = 4.0 + WAVES * (WAVE_TIME + WAVE_BREAK)
			clock = -4.0
		"salvage":
			clock = 6.0
		"convoy":
			_lay_path(game)
			core = {"pos": path[0], "way": (path[1] - path[0]).normalized(), "hull": 84.0, "radius": 56.0, "hp": TRUCK_HP, "max_hp": TRUCK_HP}
			game.player = path[0] + Vector2(150, 90)
			for part: float in BLOCKS:
				spots.append(_spot("block", _along(part * length), BLOCK_REACH, BLOCK_HOLD, "SPERRE"))
		"scrapyard":
			game.pilot.start_on_foot(game)
			frame = Vector2(0, -190)
			_open_ground(game, frame, 190.0)
			for piece: String in ["legs", "reactor", "cockpit"]:
				spots.append(_spot(piece, _far_spot(game, 520.0 + spots.size() * 170.0), FIND_REACH, FIND_HOLD, PIECES[piece]))
			var guns := GUNS.duplicate()
			for i in 3:
				var pick: String = guns.pop_at(game.dice.randi() % guns.size())
				var spot := _spot("gun", _far_spot(game, 620.0 + i * 130.0), FIND_REACH, FIND_HOLD, str(game.definitions[pick].title).to_upper())
				spot["gun"] = pick
				spots.append(spot)
	RunBanner.say(game, INFO[which].title, INFO[which].hint, Color("ffc873"), false, 4.6)
	update(game, 0.0)
	game.build_hud()
	game.world_3d.update_view()


func active() -> bool:
	return id in TASKS


## Nobody bites something while it builds its mech; and there the hulls on the map wait, too.
func hulls_wait() -> bool:
	return id == "scrapyard" and stage == 0


## Its boss comes earlier than usual, so it is not quite as tough.
func boss_hull() -> float:
	return {"convoy": 0.6, "salvage": 0.75}.get(id, 1.0)


## Several bosses in one run: each of them falls faster.
static func many_bosses(game) -> bool:
	return game.mission.id == "boss_rush" or Campaign.node(game.campaign).get("mode", "") == "finale"


func surges() -> bool:
	return id not in ["fortress", "salvage", "convoy"]


func tasks() -> Array:
	return TASKS.get(id, RunEvents.TYPES)


## Tasks between the waves, unless the mission itself keeps the player busy.
func quiet() -> bool:
	return active() and (tasks().is_empty() or (id == "scrapyard" and stage == 0))


func pace() -> float:
	match id:
		"fortress":
			return 0.12 if clock < 0.0 or clock > WAVE_TIME else 1.9 + 0.12 * wave
		"salvage":
			return 1.5 if spots.any(func(spot): return spot.hold > 0.0 and not spot.done) else 0.95
		"convoy":
			return 1.1 if rolling else 1.35
		"scrapyard":
			return 0.62 if stage == 0 else 1.0
	return 1.0


## Whom an enemy is after.
## Does anybody in the swarm look at something other than the player right now?
func distracts(game) -> bool:
	return not core.is_empty() or game.ability.cloaked()


func prey_of(game, enemy: Dictionary) -> Vector2:
	var prey: Vector2 = game.allies.prey_of(game, enemy)
	if game.ability.cloaked() and prey == game.player:
		return game.ability.last_seen
	if core.is_empty() or prey != game.player:
		return prey
	if enemy.kind in CameraFeedback.BOSS_KINDS:
		return core.pos if id == "fortress" and enemy.pos.distance_to(game.player) > 340.0 else prey
	if enemy.kind not in RAIDERS:
		return prey
	if not enemy.has("raid"):
		enemy["raid"] = game.dice.randf() < RAID_SHARE
	if not enemy.raid or enemy.pos.distance_squared_to(prey) < IN_THE_WAY * IN_THE_WAY:
		return prey
	return core.pos


## Distance to the hull of what has to be protected.
func gap(pos: Vector2) -> float:
	return _to_core(pos).length() - core.radius


func _to_core(pos: Vector2) -> Vector2:
	var off: Vector2 = pos - core.pos
	return off - core.way * clampf(off.dot(core.way), -core.hull, core.hull)


## Nobody walks through the reactor or the truck.
func outside(pos: Vector2, radius: float) -> Vector2:
	if core.is_empty():
		return pos
	var off := _to_core(pos)
	var room: float = core.radius + radius - 18.0
	if off.length() >= room:
		return pos
	return pos + (off.normalized() if off.length() > 0.1 else Vector2.DOWN) * (room - off.length())


## A boss fell. Returns true if the run goes on.
func boss_down(game) -> bool:
	if id not in ["salvage", "convoy"]:
		return false
	game.crates.append(game.player + Vector2(90, 60))
	game.play_music("combat")
	return true


func may_go_on() -> bool:
	return id in ["", "boss_rush", "foot", "scrapyard"]


func title(victory: bool) -> String:
	return info(id).won if victory else info(id).get("lost", "") if failed else ""


func update(game, delta: float) -> void:
	if not active() or game.won or failed:
		return
	clock += delta
	for spot in spots:
		spot.age += delta
	match id:
		"fortress":
			_fortress(game, delta)
		"salvage":
			_salvage(game, delta)
		"convoy":
			_convoy(game, delta)
		"scrapyard":
			_scrapyard(game, delta)
	if not core.is_empty():
		_siege(game, delta)


# -- fortress ---------------------------------------------------------------------------------------

func _fortress(game, delta: float) -> void:
	tint = ScrapUI.CYAN
	share = core.hp / core.max_hp
	if game.boss_spawned:
		line = "HALTE DEN KERN, ZERSTÖRE DEN BOSS"
	elif clock < 0.0:
		line = "DIE ERSTE WELLE KOMMT GLEICH"
	else:
		if clock >= WAVE_TIME + WAVE_BREAK:
			clock = 0.0
			wave += 1
		if count <= wave and wave < WAVES:
			count = wave + 1
			RunBanner.say(game, "WELLE %d VON %d" % [count, WAVES], "", RunBanner.RED, true)
			game.play_sfx(&"alarm")
		line = "WELLE %d VON %d" % [mini(wave + 1, WAVES), WAVES] if clock <= WAVE_TIME else "PAUSE: REPARIERE KERN UND TÜRME"
	for tower: Dictionary in game.allies.towers:
		if not tower.has("hp"):
			continue
		var near: bool = tower.pos.distance_to(game.player) < TOWER_NEAR and not game.pilot.falling()
		if tower.get("down", false):
			tower.fix = minf(1.0, tower.fix + delta / TOWER_FIX) if near else maxf(0.0, tower.fix - delta * 0.2)
			if tower.fix >= 1.0:
				tower.down = false
				tower.hp = TOWER_HP
				game.play_sfx(&"upgrade", tower.pos)
				game.world_3d.effects_3d.shock_ring(tower.pos, 150.0, true)
			continue
		var biting := 0
		for enemy in game.enemies:
			if enemy.pos.distance_squared_to(tower.pos) < 4200.0:
				biting += 1
		tower.hp = minf(TOWER_HP, tower.hp + (TOWER_HP * 0.10 * delta if near else 0.0)) - RunSimulation.TOUCH_DPS * minf(1.0 + 0.3 * (biting - 1), 4.0) * delta * float(biting > 0)
		if tower.hp <= 0.0:
			tower["down"] = true
			tower.fix = 0.0
			game.world_3d.effects_3d.explode(tower.pos, 1)
			game.play_sfx(&"explosion", tower.pos)


## The swarm at the walls.
func _siege(game, delta: float) -> void:
	bites = 0
	var bitten := 0.0
	for enemy in game.enemies:
		var off := _to_core(enemy.pos)
		var far := off.length()
		if far > core.radius + 36.0:
			continue
		if enemy.kind in CameraFeedback.BOSS_KINDS:
			bitten += 26.0
			continue
		if far < core.radius and enemy.get("phase", "") != "charge":
			enemy.pos += (off / far if far > 0.1 else Vector2.DOWN) * minf(core.radius - far, 260.0 * delta + 1.0)
		if enemy.kind in RAIDERS:
			bites += 1
	if bites > 0:
		bitten += RunSimulation.TOUCH_DPS * minf(1.0 + 0.2 * (bites - 1), 4.2)
	for shot in game.enemy_shots:
		if shot.life > 0.0 and _to_core(shot.pos).length() < core.radius:
			shot.life = 0.0
			core.hp -= 7.0
	core.hp -= bitten * delta * (0.75 + 0.25 * Difficulty.bite(game))
	if gap(game.player) < 95.0 and not game.pilot.falling():
		var heal: float = CORE_HEAL if id == "fortress" else TRUCK_HEAL
		core.hp = minf(core.max_hp, core.hp + core.max_hp * heal * (2.6 if bites == 0 else 1.0) * delta)
	if core.hp < core.max_hp * 0.35 and game.elapsed - alarm_at > 14.0:
		alarm_at = game.elapsed
		RunBanner.say(game, "REAKTOR KRITISCH" if id == "fortress" else "TRANSPORTER BRENNT", "Stell dich daneben, um ihn zu reparieren", RunBanner.RED, true)
		game.play_sfx(&"alarm")
	if core.hp <= 0.0:
		core.hp = 0.0
		failed = true
		game.world_3d.effects_3d.shell_impact(core.pos, 220.0, "inferno")
		game.world_3d.effects_3d.explode(core.pos, 1)
		game.play_sfx(&"explosion", core.pos)
		game.feedback("boss_death")


# -- salvage ----------------------------------------------------------------------------------------

func _salvage(game, delta: float) -> void:
	tint = ScrapUI.CYAN
	if stage == 0:
		var open := _open()
		if open.is_empty():
			if count >= PARTS:
				stage = 1
				clock = 0.0
				var pad: Vector2 = game.events._clearing(game, game.events._spot(game, 520.0, 130.0), 130.0)
				_open_ground(game, pad, 170.0)
				spots.append(_spot("pad", pad, PAD_REACH, PAD_HOLD, "LANDEZONE"))
				game.boss_at = game.elapsed + 5.0
				RunBanner.say(game, "LANDUNGSSCHIFF IM ANFLUG", "Halte die Landezone, bis alles verladen ist", ScrapUI.CYAN, false, 3.4)
				game.play_sfx(&"level_up")
				return
			line = "PEILUNG LÄUFT  ·  %d VON %d GEBORGEN" % [count, PARTS]
			share = clampf(clock / BEARING_TIME, 0.0, 1.0)
			tint = Color("ffc873")
			if clock >= BEARING_TIME:
				var kinds := ["part_reactor", "part_legs", "part_cockpit", "part_gun", "part_reactor"]
				spots.append(_spot(kinds[count], _far_spot(game, 760.0), PART_REACH, PART_HOLD, "BAUTEIL"))
				game.play_sfx(&"alarm")
			return
		var part: Dictionary = open[0]
		if _hold(game, part, delta):
			count += 1
			clock = 0.0
			game.crates.append(part.pos + Vector2(0, 70))
			game.motes.reward(part.pos, 8 + int(game.elapsed / 30.0))
		line = "BAUTEIL %d VON %d AUSGRABEN" % [mini(count + 1, PARTS), PARTS]
		share = part.hold
		return
	var pad: Dictionary = spots[-1]
	if stage == 1:
		line = "HALTE DIE LANDEZONE"
		if pad.age > LANDING and _hold(game, pad, delta):
			stage = 2
			clock = 0.0
			game.play_sfx(&"level_up")
			game.world_3d.effects_3d.shock_ring(pad.pos, 240.0, true)
			SwarmPhysics.knock_area(game.enemies, pad.pos, 420.0, 700.0)
		share = pad.hold
		return
	line = "ABFLUG"
	share = 1.0
	game.pilot.safe = maxf(game.pilot.safe, 0.5)
	game.hp = maxf(game.hp, 1.0)
	if clock > 1.9:
		game.won = true


# -- convoy -----------------------------------------------------------------------------------------

func _convoy(game, delta: float) -> void:
	share = gone / length
	tint = ScrapUI.CYAN
	var block := {}
	for i in spots.size():
		if not spots[i].done:
			block = spots[i]
			break
	var barred := false
	if not block.is_empty() and block.pos.distance_to(core.pos) < 190.0:
		barred = true
		if block == spots[-1] and not game.boss_spawned:
			game.boss_at = minf(game.boss_at, game.elapsed)
		if block == spots[-1] and (game.boss_at <= game.elapsed and (not game.boss_spawned or game.enemies.any(func(e): return e.kind in CameraFeedback.BOSS_KINDS))):
			line = "DER BOSS VERSPERRT DEN WEG"
		else:
			line = "RÄUME DIE STRASSENSPERRE"
			if _hold(game, block, delta):
				game.crates.append(block.pos + Vector2(0, 80))
				game.motes.reward(block.pos, 8 + int(game.elapsed / 30.0))
				game.world_3d.effects_3d.explode(block.pos, 1)
				game.play_sfx(&"explosion", block.pos)
	var close: bool = game.player.distance_to(core.pos) < TRUCK_NEAR
	rolling = close and not barred
	if not barred:
		line = "ESKORTIERE DEN TRANSPORTER" if close else "ZURÜCK ZUM TRANSPORTER"
		if not close:
			tint = Color("ffc873")
	if rolling:
		gone = minf(length, gone + TRUCK_SPEED * delta)
		core.pos = _along(gone)
		var way := _along(gone + 70.0) - _along(gone - 40.0)
		if way.length() > 1.0:
			core.way = Vector2.from_angle(lerp_angle(core.way.angle(), way.angle(), 1.0 - exp(-2.2 * delta)))
		game.city.trample(game, core.pos + core.way * 60.0, 52.0)
		if gone >= length - 1.0:
			game.won = true


## A way across the map around everything that stands there.
func _lay_path(game) -> void:
	var grid := AStarGrid2D.new()
	grid.region = Rect2i(-26, -17, 53, 35)
	grid.cell_size = Vector2.ONE * LANE_CELL
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for house in game.city.houses:
		if not house.standing:
			continue
		var reach: Vector2 = house.half + Vector2.ONE * 78.0
		var low := Vector2i(((house.pos - reach) / LANE_CELL).ceil())
		var high := Vector2i(((house.pos + reach) / LANE_CELL).floor())
		for x in range(low.x, high.x + 1):
			for y in range(low.y, high.y + 1):
				if grid.is_in_boundsv(Vector2i(x, y)):
					# Cars and crates may be run over if there is no other way.
					grid.set_point_weight_scale(Vector2i(x, y), 9.0)
	var from := Vector2i(-25, game.dice.randi_range(-9, 9))
	var to := Vector2i(25, game.dice.randi_range(-9, 9))
	var raw := grid.get_point_path(from, to)
	# Cut the corners of the grid.
	for _round in 3:
		var soft := PackedVector2Array([raw[0]])
		for i in range(1, raw.size() - 1):
			soft.append((raw[i - 1] + raw[i] * 2.0 + raw[i + 1]) / 4.0)
		soft.append(raw[-1])
		raw = soft
	path = raw
	length = 0.0
	for i in range(1, path.size()):
		length += path[i].distance_to(path[i - 1])


func _along(far: float) -> Vector2:
	far = clampf(far, 0.0, length)
	for i in range(1, path.size()):
		var step := path[i].distance_to(path[i - 1])
		if far <= step:
			return path[i - 1].lerp(path[i], far / maxf(step, 0.01))
		far -= step
	return path[-1]


# -- scrapyard --------------------------------------------------------------------------------------

func _scrapyard(game, delta: float) -> void:
	tint = ScrapUI.CYAN
	if stage == 1:
		line = "BESIEGE DEN BOSS" if game.boss_spawned else "HALTE DURCH, BIS DER BOSS KOMMT"
		share = clampf(1.0 - (game.boss_at - game.elapsed) / BUILT_BOSS, 0.0, 1.0)
		return
	if not carrying.is_empty():
		line = "BRING %s ZUM MONTAGESTAND" % ("DIE " + PIECES[carrying] if carrying in ["legs", "gun"] else ("DEN " if carrying == "reactor" else "DAS ") + PIECES[carrying])
		if game.player.distance_to(frame) < FRAME_REACH and not game.pilot.falling():
			clock += delta
			share = clock / WELD_TIME
			if clock >= WELD_TIME:
				_mount(game)
		else:
			clock = 0.0
			share = mounted.size() / 4.0
		return
	line = "FINDE DIE TEILE  ·  %d VON 4 MONTIERT" % mounted.size()
	share = mounted.size() / 4.0
	for spot in _open():
		if _hold(game, spot, delta):
			carrying = spot.what
			clock = 0.0
			if spot.what == "gun":
				gun = spot.gun
				# One gun fits on the frame, the others stay where they are.
				for other in spots:
					other.done = other.done or other.what == "gun"
			game.play_sfx(&"level_up", spot.pos)
			return
		if spot.hold > 0.0:
			share = spot.hold


func _mount(game) -> void:
	mounted.append(carrying)
	carrying = ""
	clock = 0.0
	game.play_sfx(&"upgrade", frame)
	game.world_3d.effects_3d.shock_ring(frame, 150.0, true)
	game.motes.reward(frame + Vector2(0, 90), 6)
	if mounted.size() < 4:
		return
	stage = 1
	spots.clear()
	game.boss_at = game.elapsed + BUILT_BOSS
	game.next_elite_at = game.elapsed + 25.0
	game.events.next_at = game.elapsed + 30.0
	game.pilot.climb_in(game, gun, frame)
	RunBanner.say(game, "MECH EINSATZBEREIT", "Halte durch, bis der Boss kommt", UpgradeScreen.GAIN, false, 3.2)


# -- shared -----------------------------------------------------------------------------------------

func _spot(what: String, pos: Vector2, reach: float, need: float, word: String) -> Dictionary:
	return {"what": what, "pos": pos, "reach": reach, "need": need, "word": word, "hold": 0.0, "done": false, "age": 0.0, "guards": 0.0}


func _open() -> Array[Dictionary]:
	return spots.filter(func(spot: Dictionary) -> bool: return not spot.done)


## Counts the seconds somebody stands at a spot; the swarm hears it. Returns true once it is done.
func _hold(game, spot: Dictionary, delta: float) -> bool:
	if game.player.distance_to(spot.pos) > spot.reach or game.pilot.falling():
		return false
	spot.hold = minf(1.0, spot.hold + delta / spot.need)
	spot.guards -= delta
	if spot.guards <= 0.0 and spot.need > 3.0:
		spot.guards = 2.4
		var side: float = game.dice.randf() * TAU
		for i in 2 + int(game.elapsed / 60.0):
			var at: Vector2 = spot.pos + Vector2.from_angle(side + game.dice.randf_range(-0.6, 0.6)) * 560.0
			game.enemies.append(RunSimulation.toughen(game, RunSimulation.make_enemy(0 if i % 4 != 3 else 1, game.city.outside(at.clamp(Vector2(-1750, -1150), Vector2(1750, 1150)), 16.0), false, game.dice)))
	if spot.hold >= 1.0:
		spot.done = true
		game.play_sfx(&"upgrade", spot.pos)
		return true
	return false


## A place far enough away that has room around it, never close to another one.
func _far_spot(game, far: float) -> Vector2:
	var turn: float = game.dice.randf() * TAU
	var best := Vector2.ZERO
	var most := -INF
	for i in 24:
		var at: Vector2 = game.player + Vector2.from_angle(turn + TAU * i / 12.0) * far * (1.0 if i < 12 else 0.75)
		if absf(at.x) > 1560.0 or absf(at.y) > 980.0:
			continue
		var room := INF
		for house in game.city.houses:
			if house.standing:
				room = minf(room, CityBlocks.gap_to(house, at))
		for spot in spots:
			room = minf(room, spot.pos.distance_to(at) * 0.25)
		if minf(room, 90.0) > most:
			most = minf(room, 90.0)
			best = at
	return best


## Whatever stands there has been cleared away before the run began.
func _open_ground(game, at: Vector2, radius: float) -> void:
	for i: int in game.city.houses.size():
		var house: Dictionary = game.city.houses[i]
		if house.standing and CityBlocks.gap_to(house, at) < radius:
			game.city.collapse(game, i, at, false)


## What the arrows at the edge of the screen point to.
func targets(game) -> Array:
	var out := []
	match id:
		"fortress":
			out.append([core.pos, REPAIR_GREEN if core.hp > core.max_hp * 0.35 else RunBanner.RED])
		"salvage":
			for spot in _open():
				out.append([spot.pos, ScrapUI.CYAN])
		"convoy":
			out.append([core.pos, REPAIR_GREEN if core.hp > core.max_hp * 0.35 else RunBanner.RED])
		"scrapyard":
			if stage == 0:
				if carrying.is_empty():
					for spot in _open():
						if spot.what != "gun" or not mounted.has("gun"):
							out.append([spot.pos, Color("ffc873") if spot.what == "gun" else ScrapUI.CYAN])
				else:
					out.append([frame, UpgradeScreen.GAIN])
	return out


## Rings on the floor.
func mark(game, markers: FloorMarkers3D) -> void:
	if not active():
		return
	for spot in _open():
		if spot.what != "block" or spot.pos.distance_to(core.pos) < 600.0:
			markers.circle(spot.pos, spot.reach, spot.hold, ScrapUI.CYAN)
	if frame.is_finite() and stage == 0:
		markers.circle(frame, FRAME_REACH, clock / WELD_TIME if not carrying.is_empty() else 0.0, FloorMarkers3D.REPAIR)
	if not core.is_empty():
		if gap(game.player) < 260.0:
			markers.circle(core.pos, core.radius + core.hull + 95.0, 0.0, FloorMarkers3D.REPAIR)
	for tower in game.allies.towers:
		if tower.get("down", false):
			markers.circle(tower.pos, TOWER_NEAR, tower.fix, FloorMarkers3D.REPAIR)
