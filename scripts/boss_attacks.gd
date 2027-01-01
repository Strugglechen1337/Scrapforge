class_name BossAttacks
extends RefCounted
## What each boss does. Every attack is announced on the floor (floor_markers_3d.gd) first.
## An announced attack is the boss's "act" with "act_time" counting down from "act_total";
## enemy_swarm_3d.gd moves the machine to match.

const APOCALYPSE := 3
const GOLIATH := 5
const REAPER := 10
const HELLBRINGER := 11
const IRON_SWARM := 12
const NAMES := {
	APOCALYPSE: "APOCALYPSE", GOLIATH: "TITAN-GOLIATH", REAPER: "VOID REAPER",
	HELLBRINGER: "HELLBRINGER", IRON_SWARM: "IRON SWARM",
}

## What is new below the last layer of armour.
const LAST_WORDS := {
	APOCALYPSE: "Das Dauerfeuer schwenkt zurück", GOLIATH: "Zwei Druckwellen nacheinander", REAPER: "Die Railgun schießt zweimal",
	HELLBRINGER: "Das Feuer bleibt am Boden", IRON_SWARM: "Sechs Salven auf einmal",
}

## How many come to help when a layer of armour is gone.
const GUARD := 10

const JUMP_RADIUS := 100.0
const JUMP_TIME := 1.1

const RAIL_WINDUP := 1.35
const RAIL_SECOND := 1.0
## The lane stops following the player this long before the shot.
const RAIL_LOCK := 0.5
const RAIL_LENGTH := 1300.0
const RAIL_WIDTH := 56.0
const RAIL_DAMAGE := 26.0
const MISSILE_RADIUS := 72.0

## Muzzles on the models, see tools/blender/concept/titans.py.
const RAIL_MUZZLE := Vector3(0, 0, 2.0)
const ARM_MUZZLE := Vector3(0.1, -0.56, 1.2)

const FLAME_WINDUP := 0.8
const FLAME_TIME := 1.9
const FLAME_LENGTH := 270.0
const FLAME_COVER := 0.90
const FLAME_TURN := 0.55
const FLAME_DPS := 17.0
const EMBER_RADIUS := 78.0
const FIRE_RADIUS := 58.0
const FIRE_TIME := 3.2
const FIRE_DPS := 9.0

const LAUNCH_TIME := 1.6

## Apocalypse: both gatlings sweep across the field.
const SWEEP_WINDUP := 1.0
const SWEEP_TIME := 2.3
const SWEEP_ARC := 1.9
const SWEEP_LENGTH := 620.0
const SWEEP_EVERY := 0.085
## Titan-Goliath: a charge that a house can stop, and a wave along the floor after every jump.
const CHARGE_WINDUP := 1.05
const CHARGE_LOCK := 0.45
const CHARGE_LENGTH := 540.0
const CHARGE_SPEED := 640.0
const CHARGE_WIDTH := 110.0
const CHARGE_DAMAGE := 20.0
const CHARGE_REACH := 78.0
const WAVE_SPEED := 300.0
const WAVE_REACH := 430.0
const WAVE_HALF := 15.0
const WAVE_DAMAGE := 12.0

## A spent boss vents: for so long its core lies open and everything hits harder.
const VENT := 1.8
const VENT_STUNNED := 3.2
const OPEN_BONUS := 2.0
## The last layer of armour is gone below this, and every boss gets one more trick.
const STAGES := [0.70, 0.35]
const MAX_DRONES := 24
const VOLLEY_TIME := 2.2


## Runs one boss for a frame. Returns true while it stands still for an attack.
static func step(game, boss: Dictionary, diff: Vector2, delta: float) -> bool:
	_step_stages(game, boss, delta)
	if boss.get("intro", 0.0) > 0.0:
		return true
	_step_waves(game, boss, delta)
	if boss.get("act", "") == "open":
		boss.act_time -= delta
		if boss.act_time <= 0.0:
			_end(boss)
		return true
	match boss.kind:
		APOCALYPSE:
			return _step_apocalypse(game, boss, diff, delta)
		GOLIATH:
			return _step_goliath(game, boss, diff, delta)
		REAPER:
			return _step_reaper(game, boss, diff, delta)
		HELLBRINGER:
			return _step_hellbringer(game, boss, diff, delta)
		IRON_SWARM:
			return _step_swarm(game, boss, diff, delta)
	return false


## Is its core open right now?
static func open(boss: Dictionary) -> bool:
	var act: String = boss.get("act", "")
	return act == "open" or act == "rest" or act == "launch"


static func last_phase(boss: Dictionary) -> bool:
	return int(boss.get("stage_lost", 0)) >= 2


## Entrance and the armour that breaks off at 70 % and 35 %.
static func _step_stages(game, boss: Dictionary, delta: float) -> void:
	if boss.get("intro", 0.0) > 0.0:
		boss.intro = maxf(0.0, boss.intro - delta)
		if boss.intro <= 0.0:
			_slam(game, boss.pos, 2)
	var health: float = float(boss.hp) / maxf(float(boss.max_hp), 1.0)
	var lost := int(boss.get("stage_lost", 0))
	if lost < STAGES.size() and health < STAGES[lost]:
		boss["stage_lost"] = lost + 1
		_slam(game, boss.pos, 1)
		SwarmPhysics.knock_area(game.enemies, boss.pos, 260.0, 380.0)
		_call_guard(game, boss)
		if lost == 1 and health > 0.0:
			RunBanner.say(game, "LETZTE PHASE", LAST_WORDS[boss.kind], RunBanner.RED, true, 2.0)


## Every lost layer of armour calls a ring of brutes and one elite.
static func _call_guard(game, boss: Dictionary) -> void:
	for i in GUARD:
		var kind := CameraFeedback.KIND_BRUTE if i % 2 == 0 else 0
		var spot: Vector2 = boss.pos + Vector2.from_angle(TAU * i / GUARD) * 190.0
		game.reinforcements.append(RunSimulation.toughen(game, RunSimulation.make_enemy(kind, spot, i == 0)))


static func _slam(game, at: Vector2, size: int) -> void:
	if ComicLook.lite():
		game.world_3d.effects_3d.burst(at, "explosion")
	else:
		game.world_3d.effects_3d.explode(at, size)
	game.play_sfx(&"explosion", at)
	game.feedback("boss_slam")


## A clock of the boss. Returns true once each time `interval` has passed.
static func _due(boss: Dictionary, clock: String, interval: float, delta: float, first := -1.0) -> bool:
	boss[clock] = float(boss.get(clock, first if first >= 0.0 else interval)) - delta
	if boss[clock] > 0.0:
		return false
	# Damaged bosses attack faster.
	boss[clock] = interval * (1.0 - 0.14 * int(boss.get("stage_lost", 0)))
	return true


static func _begin(boss: Dictionary, act: String, time: float) -> void:
	boss["act"] = act
	boss["act_time"] = time
	boss["act_total"] = time


static func _end(boss: Dictionary) -> void:
	boss["act"] = ""
	boss.erase("heading")


# -- Apocalypse and Titan-Goliath: volleys and the jump, then each its own ------------------------
static func _step_jump(game, boss: Dictionary, delta: float) -> bool:
	boss.jump_clock = boss.get("jump_clock", 6.0) - delta
	if boss.jump_clock <= 0.0 and boss.get("jump_warning", 0.0) <= 0.0:
		boss.jump_target = game.player
		boss.jump_warning = JUMP_TIME
		boss.jump_clock = 8.0
	if boss.get("jump_warning", 0.0) <= 0.0:
		return false
	boss.jump_warning -= delta
	if boss.jump_warning > 0.0:
		return false
	boss.pos = boss.jump_target
	_slam(game, boss.pos, 2)
	if boss.pos.distance_to(game.player) < JUMP_RADIUS:
		game.weapons.damage(game, 25)
	return true


static func _step_apocalypse(game, boss: Dictionary, diff: Vector2, delta: float) -> bool:
	match boss.get("act", ""):
		"sweep_aim":
			boss.act_time -= delta
			if boss.act_time <= 0.0:
				_begin(boss, "sweep", SWEEP_TIME * (2.0 if last_phase(boss) else 1.0))
				boss["rounds"] = 0
			return true
		"sweep":
			boss.act_time -= delta
			var gone: float = boss.act_total - maxf(boss.act_time, 0.0)
			boss["heading"] = boss.sweep_from.rotated(boss.sweep_side * SWEEP_ARC * pingpong(gone / SWEEP_TIME, 1.0))
			# One shot after the other out of the two guns, however long the frame was.
			while boss.rounds < int(gone / SWEEP_EVERY):
				boss.rounds += 1
				var arm: Vector2 = boss.heading.orthogonal() * (34.0 if boss.rounds % 2 == 0 else -34.0)
				game.enemy_shots.append({"pos": boss.pos + boss.heading * 62.0 + arm, "vel": boss.heading * 620.0, "life": (SWEEP_LENGTH - 62.0) / 620.0})
				if boss.rounds % 2 == 0:
					game.play_sfx(&"minigun", boss.pos, 0.72)
				var gun := "barrels_l" if boss.rounds % 2 == 0 else "barrels_r"
				game.world_3d.effects_3d.muzzle(boss.pos, boss.heading, "minigun", game.world_3d.swarm.boss_point(APOCALYPSE, gun, Vector3(0, 0, 0.9)))
			if boss.act_time <= 0.0:
				_begin(boss, "open", VENT)
			return true
	if _due(boss, "attack", 3.2, delta, 2.0):
		for spread in [-0.5, -0.25, 0.0, 0.25, 0.5]:
			RunSimulation.shoot_enemy(game, boss.pos, diff.rotated(spread), 280.0)
	var airborne := _step_jump(game, boss, delta)
	if boss.get("jump_warning", 0.0) > 0.0 or airborne:
		return airborne
	if _due(boss, "sweep_clock", 7.5, delta, 3.4) and diff.length() < SWEEP_LENGTH:
		_begin(boss, "sweep_aim", SWEEP_WINDUP)
		# From one side across the mech to the other, next time the other way round.
		boss["sweep_side"] = -float(boss.get("sweep_side", -1.0))
		boss["sweep_from"] = diff.normalized().rotated(-boss.sweep_side * SWEEP_ARC * 0.5)
		boss["heading"] = boss.sweep_from
		game.play_sfx(&"laser", boss.pos, 0.6)
		return true
	return false


static func _step_goliath(game, boss: Dictionary, diff: Vector2, delta: float) -> bool:
	match boss.get("act", ""):
		"charge_aim":
			boss.act_time -= delta
			if boss.act_time > CHARGE_LOCK:
				boss["heading"] = diff.normalized()
			if boss.act_time <= 0.0:
				_begin(boss, "charge", CHARGE_LENGTH / CHARGE_SPEED)
				boss["rammed"] = false
				game.play_sfx(&"dash", boss.pos, 0.55)
			return true
		"charge":
			boss.act_time -= delta
			boss.pos += boss.heading * CHARGE_SPEED * delta
			SwarmPhysics.knock_area(game.enemies, boss.pos, 95.0, 260.0)
			if not boss.rammed and boss.pos.distance_to(game.player) < CHARGE_REACH:
				boss.rammed = true
				game.weapons.damage(game, CHARGE_DAMAGE)
				game.hit_flash = 0.6
				game.feedback("boss_slam")
			if game.city.active() and game.city.trample(game, boss.pos + boss.heading * 30.0, RunSimulation.BOSS_REACH) > 0:
				_slam(game, boss.pos + boss.heading * 50.0, 1)
				_begin(boss, "open", VENT_STUNNED)
				RunBanner.say(game, "FESTGERAMMT", "Der Kern liegt offen", ScrapUI.ORANGE, false, 1.6)
			elif boss.act_time <= 0.0:
				_begin(boss, "open", VENT)
			return true
	if _due(boss, "attack", 2.6, delta, 2.0):
		for k in range(8):
			RunSimulation.shoot_enemy(game, boss.pos, Vector2.from_angle(TAU * float(k) / 8.0), 260.0)
	if _step_jump(game, boss, delta):
		_wave(boss, 0.0)
		if last_phase(boss):
			# Late enough that a dash through the first one is ready again for the second.
			_wave(boss, 1.5)
		return true
	if boss.get("jump_warning", 0.0) > 0.0:
		return false
	if _due(boss, "charge_clock", 6.5, delta, 3.0) and diff.length() > 1.0:
		_begin(boss, "charge_aim", CHARGE_WINDUP)
		boss["heading"] = diff.normalized()
		game.play_sfx(&"alarm", boss.pos, 0.6)
		return true
	return false


static func _wave(boss: Dictionary, wait: float) -> void:
	if not boss.has("waves"):
		boss["waves"] = []
	boss.waves.append({"at": boss.pos, "reach": JUMP_RADIUS - wait * WAVE_SPEED, "done": false, "late": wait > 0.0})


static func _step_waves(game, boss: Dictionary, delta: float) -> void:
	if not boss.has("waves"):
		return
	for wave: Dictionary in boss.waves:
		var before: float = wave.reach
		wave.reach += WAVE_SPEED * delta
		if wave.late and wave.reach >= JUMP_RADIUS:
			wave.late = false
			_slam(game, wave.at, 1)
		if wave.done or wave.reach < JUMP_RADIUS:
			continue
		var gap: float = wave.at.distance_to(game.player)
		if gap > before - WAVE_HALF and gap < wave.reach + WAVE_HALF:
			wave.done = true
			game.weapons.damage(game, WAVE_DAMAGE)
			if not game.dash.active():
				game.hit_flash = 0.5
				game.feedback("player_shot")
	boss.waves = boss.waves.filter(func(wave): return wave.reach < WAVE_REACH)


# -- Void Reaper: a rail shot through everything, missiles, bolts --------------------------------
static func _step_reaper(game, boss: Dictionary, diff: Vector2, delta: float) -> bool:
	if boss.get("act", "") == "rail":
		boss.act_time -= delta
		if boss.act_time > RAIL_LOCK:
			boss["heading"] = diff.normalized()
		if boss.act_time <= 0.0:
			_fire_rail(game, boss)
			boss["again"] = last_phase(boss) and not boss.get("again", false)
			_begin(boss, "rest", 0.5 if boss.again else VENT)
		return true
	if boss.get("act", "") == "rest":
		boss.act_time -= delta
		if boss.act_time <= 0.0:
			if boss.get("again", false):
				_begin(boss, "rail", RAIL_SECOND)
				game.play_sfx(&"laser", boss.pos, 0.55)
			else:
				_end(boss)
		return true
	if _due(boss, "missile_clock", 6.4, delta, 4.6):
		for i in range(5):
			var spot: Vector2 = game.player + game.move_dir * 90.0 if i == 0 else game.player + Vector2.from_angle(game.dice.randf() * TAU) * game.dice.randf_range(70.0, 210.0)
			WeaponLogic.lob(game, boss.pos, 4.2, spot, 1.25 + i * 0.16, {"hostile": true, "damage": 13.0, "crit": false, "radius": MISSILE_RADIUS})
		game.play_sfx(&"rocket", boss.pos, 0.8)
	if _due(boss, "attack", 2.3, delta):
		for spread in [-0.12, 0.0, 0.12]:
			RunSimulation.shoot_enemy(game, boss.pos + diff.normalized() * 60.0, diff.rotated(spread), 330.0)
	if _due(boss, "rail_clock", 4.8, delta, 2.6):
		_begin(boss, "rail", RAIL_WINDUP)
		boss["heading"] = diff.normalized()
		game.play_sfx(&"laser", boss.pos, 0.45)
		return true
	return false


static func _fire_rail(game, boss: Dictionary) -> void:
	var way: Vector2 = boss.heading
	var offset: Vector2 = game.player - boss.pos
	if offset.dot(way) > -20.0 and offset.dot(way) < RAIL_LENGTH and absf(offset.cross(way)) < RAIL_WIDTH * 0.5 + 12.0:
		game.weapons.damage(game, RAIL_DAMAGE)
		game.hit_flash = 0.6
	# Nothing stops the slug, houses fall.
	if game.city.active():
		for i in range(1, int(RAIL_LENGTH / 50.0)):
			game.city.trample(game, boss.pos + way * i * 50.0, RAIL_WIDTH * 0.5)
	game.world_3d.effects_3d.rail(boss.pos, way, RAIL_LENGTH, game.world_3d.swarm.boss_point(REAPER, "rail", RAIL_MUZZLE))
	game.play_sfx(&"railgun", boss.pos, 0.72)
	game.feedback("boss_slam")


# -- Hellbringer: flame cone, fire mortars that leave the floor burning ---------------------------
static func _step_hellbringer(game, boss: Dictionary, diff: Vector2, delta: float) -> bool:
	if _due(boss, "ember_clock", 5.6, delta, 3.0):
		for i in range(5):
			var spot: Vector2 = game.player if i == 0 else game.player + Vector2.from_angle(TAU * i / 4.0 + game.dice.randf() * 0.9) * game.dice.randf_range(120.0, 230.0)
			WeaponLogic.lob(game, boss.pos, 4.6, spot, 1.35 + i * 0.12, {"hostile": true, "damage": 14.0, "crit": false, "radius": EMBER_RADIUS, "burns": true})
		game.play_sfx(&"mortar", boss.pos, 0.75)
	match boss.get("act", ""):
		"aim":
			boss.act_time -= delta
			if boss.act_time <= 0.0:
				_begin(boss, "flame", FLAME_TIME)
			return true
		"flame":
			boss.act_time -= delta
			var turn := clampf(boss.heading.angle_to(diff), -FLAME_TURN * delta, FLAME_TURN * delta)
			boss["heading"] = boss.heading.rotated(turn)
			game.weapons.flame_sound()
			var swarm: EnemySwarm3D = game.world_3d.swarm
			var muzzles: Array[Vector3] = [swarm.boss_point(HELLBRINGER, "arm_l", ARM_MUZZLE), swarm.boss_point(HELLBRINGER, "arm_r", ARM_MUZZLE * Vector3(-1, 1, 1))]
			game.world_3d.effects_3d.boss_flames(muzzles, boss.heading)
			if diff.length() < FLAME_LENGTH and diff.normalized().dot(boss.heading) > FLAME_COVER:
				game.weapons.damage(game, FLAME_DPS * delta)
				game.hit_flash = maxf(game.hit_flash, 0.35)
			if boss.act_time <= 0.0:
				if last_phase(boss):
					for i in range(4):
						ignite(game, boss.pos + boss.heading * (75.0 + i * 62.0))
				_begin(boss, "open", VENT)
				boss["flame_clock"] = 2.6
			return true
	boss["flame_clock"] = float(boss.get("flame_clock", 1.0)) - delta
	if boss.flame_clock <= 0.0 and diff.length() < FLAME_LENGTH * 0.85:
		_begin(boss, "aim", FLAME_WINDUP)
		boss["heading"] = diff.normalized()
		return true
	return false


# -- Iron Swarm: drones from the bay, turning salvos of the four turrets --------------------------
static func _step_swarm(game, boss: Dictionary, diff: Vector2, delta: float) -> bool:
	match boss.get("act", ""):
		"launch":
			var before := int(boss.act_time / 0.28)
			boss.act_time -= delta
			if int(maxf(boss.act_time, 0.0) / 0.28) < before:
				_launch_drone(game, boss, diff)
			if boss.act_time <= 0.0:
				_end(boss)
			return true
		"volley":
			var before := int(boss.act_time / 0.22)
			boss.act_time -= delta
			if int(maxf(boss.act_time, 0.0) / 0.22) < before:
				var turn: float = (boss.act_total - boss.act_time) * 0.75
				var arms := 6 if last_phase(boss) else 4
				for i in range(arms):
					RunSimulation.shoot_enemy(game, boss.pos, boss.volley.rotated(turn + TAU * i / arms), 215.0)
				game.play_sfx(&"turret", boss.pos, 0.85)
			if boss.act_time <= 0.0:
				_end(boss)
			return false
	if _due(boss, "launch_clock", 7.5, delta, 1.2):
		_begin(boss, "launch", LAUNCH_TIME)
		boss["heading"] = diff.normalized()
		return true
	if _due(boss, "attack", 5.0, delta):
		_begin(boss, "volley", VOLLEY_TIME)
		boss["volley"] = diff.normalized().rotated(PI / 4.0)
	return false


static func _launch_drone(game, boss: Dictionary, diff: Vector2) -> void:
	if game.enemies.filter(func(e): return e.kind == 4).size() >= MAX_DRONES or game.enemies.size() >= RunSimulation.MAX_WAVE_ENEMIES:
		return
	var way := diff.normalized().rotated(game.dice.randf_range(-0.7, 0.7))
	var drone := RunSimulation.make_enemy(4, boss.pos + way * 55.0)
	drone["knock"] = way * 380.0
	# Appended after the loop over the enemies, see RunSimulation.update_enemies.
	game.reinforcements.append(drone)
	game.play_sfx(&"dash", boss.pos, 1.4)


# -- Burning floor --------------------------------------------------------------------------------
static func ignite(game, at: Vector2) -> void:
	game.fires.append({"pos": at, "left": FIRE_TIME})
	game.world_3d.effects_3d.fire_patch(at, FIRE_TIME)


static func update_fires(game, delta: float) -> void:
	for fire in game.fires:
		fire.left -= delta
		if fire.pos.distance_to(game.player) < FIRE_RADIUS:
			game.weapons.damage(game, FIRE_DPS * delta)
			game.hit_flash = maxf(game.hit_flash, 0.3)
	game.fires = game.fires.filter(func(f): return f.left > 0.0)
