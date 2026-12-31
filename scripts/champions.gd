class_name Champions
extends RefCounted
## Leaders of the swarm. Every second elite is one: larger, tougher, with something of its own that changes
## how to deal with the crowd around it. Each carries a golden crate, see Prototypes.

const KINDS := {
	"splitter": {"title": "SPALTER", "kind": 1, "text": "Zerfällt in sechs Krabbler"},
	"warden": {"title": "SCHILDHERR", "kind": 1, "text": "Schützt alle in seinem Kreis"},
	"driver": {"title": "EINPEITSCHER", "kind": 2, "text": "Treibt den Schwarm zur Eile"},
	"patcher": {"title": "FLICKWERK", "kind": 1, "text": "Heilt sich, wenn du ihn in Ruhe lässt"},
	"quaker": {"title": "BEBENLÄUFER", "kind": 1, "text": "Raus aus dem roten Kreis!"},
}
const IDS := ["splitter", "warden", "driver", "patcher", "quaker"]
const SIZE := 1.8
const HULL := 5.0
## Weapons grow during a run, so leaders do as well.
const HULL_GROWS := 190.0
const WARD_RADIUS := 210.0
const WARD_KEEPS := 0.4
const DRIVE_RADIUS := 290.0
const DRIVE_PACE := 1.45
const PATCH_REST := 1.6
const PATCH_RATE := 0.05
const PIECES := 6
const QUAKE_EVERY := 4.6
const QUAKE_SIGHT := 210.0
const QUAKE_WARN := 1.05
const QUAKE_RADIUS := 165.0
const QUAKE_DAMAGE := 16.0
const TINT := Color("ffb03a")

## Elites so far. The first leader is the second of them.
var seen := 0
var last := ""
var rng := RandomNumberGenerator.new()
## Leaders alive right now, so nobody has to search the swarm for them.
var alive: Array[Dictionary] = []
var wards: Array[Vector2] = []
var drives: Array[Vector2] = []


func _init(from := 0) -> void:
	rng.seed = from ^ 0x1EADE5


## An elite is about to join. Returns which leader it becomes, "" for an ordinary one.
func next() -> String:
	seen += 1
	if seen % 2 == 1:
		return ""
	var pick := IDS.filter(func(id): return id != last)
	last = pick[rng.randi() % pick.size()]
	return last


static func make(game, id: String, at: Vector2) -> Dictionary:
	var enemy := RunSimulation.make_enemy(KINDS[id].kind, at, true, game.dice)
	enemy["champion"] = id
	enemy.max_hp = roundi(enemy.max_hp / 3.5 * HULL * (1.0 + game.elapsed / HULL_GROWS))
	enemy.hp = enemy.max_hp
	enemy["quake"] = QUAKE_EVERY * 0.5
	return RunSimulation.toughen(game, enemy)


static func announce(game, id: String) -> void:
	RunBanner.say(game, KINDS[id].title, KINDS[id].text + "  ·  trägt einen Prototyp", TINT, true, 2.6)
	game.play_sfx(&"alarm", Vector2.INF, 0.8)


func update(game, delta: float) -> void:
	alive.clear()
	wards.clear()
	drives.clear()
	for enemy: Dictionary in game.enemies:
		if not enemy.has("champion") or enemy.hp <= 0.0:
			continue
		alive.append(enemy)
		match enemy.champion:
			"warden":
				wards.append(enemy.pos)
			"driver":
				drives.append(enemy.pos)
			"patcher":
				_patch(enemy, delta)
			"quaker":
				_quake(game, enemy, delta)


func _patch(enemy: Dictionary, delta: float) -> void:
	if enemy.hp < float(enemy.get("last_hp", enemy.hp)) - 0.01:
		enemy["rest"] = PATCH_REST
	enemy["rest"] = maxf(0.0, float(enemy.get("rest", 0.0)) - delta)
	if enemy.rest <= 0.0:
		enemy.hp = minf(enemy.max_hp, enemy.hp + enemy.max_hp * PATCH_RATE * delta)
	enemy["last_hp"] = enemy.hp


func _quake(game, enemy: Dictionary, delta: float) -> void:
	if enemy.has("warn"):
		enemy.warn -= delta
		if enemy.warn > 0.0:
			return
		enemy.erase("warn")
		enemy.quake = QUAKE_EVERY
		game.world_3d.effects_3d.shock_ring(enemy.pos, QUAKE_RADIUS)
		game.world_3d.impacts.crater(enemy.pos, QUAKE_RADIUS * 0.45)
		game.play_sfx(&"explosion", enemy.pos, 0.6)
		game.feedback("stomp")
		if enemy.pos.distance_to(game.player) < QUAKE_RADIUS:
			game.weapons.damage(game, QUAKE_DAMAGE)
			game.hit_flash = 0.5
		return
	enemy.quake -= delta
	if enemy.quake <= 0.0 and enemy.pos.distance_to(game.player) < QUAKE_SIGHT:
		enemy["warn"] = QUAKE_WARN


## What is left of a hit on somebody who stands under the shield of a leader.
func ward(enemy: Dictionary) -> float:
	if wards.is_empty() or enemy.has("champion") or enemy.kind in CameraFeedback.BOSS_KINDS:
		return 1.0
	for at in wards:
		if enemy.pos.distance_squared_to(at) < WARD_RADIUS * WARD_RADIUS:
			return WARD_KEEPS
	return 1.0


func haste(at: Vector2) -> float:
	for from in drives:
		if at.distance_squared_to(from) < DRIVE_RADIUS * DRIVE_RADIUS:
			return DRIVE_PACE
	return 1.0


## A leader is down: the golden crate, and whatever it leaves behind.
static func fell(game, enemy: Dictionary) -> void:
	game.golden.append(enemy.pos)
	game.motes.reward(enemy.pos, 6)
	game.feedback("brute_death")
	game.world_3d.effects_3d.shock_ring(enemy.pos, 150.0)
	game.progress.stats["champions"] = int(game.progress.stats.get("champions", 0)) + (0 if game.autoplay else 1)
	if game.finds.has("bounty"):
		game.total_scrap += Prototypes.BOUNTY_SCRAP
	if enemy.champion == "splitter":
		for i in PIECES:
			var way := Vector2.from_angle(TAU * i / PIECES)
			var piece := RunSimulation.toughen(game, RunSimulation.make_enemy(0, enemy.pos + way * 30.0, false, game.dice))
			SwarmPhysics.knock(piece, way, 420.0)
			game.reinforcements.append(piece)
