class_name Prototypes
extends RefCounted
## Finds from golden crates. Every one of them changes a rule for the rest of the run, so two runs with the
## same mech play differently. Leaders of the swarm carry them, see Champions.

const IDS := ["shard", "first", "mercy", "glass", "stance", "wind", "rod", "collector", "eater", "heart", "emergency", "frost", "double", "trail", "warp", "anvil", "harvest", "luck", "bounty", "heat"]
## What a find is about, with the colour of its line on the card.
const KINDS := {"attack": ["ANGRIFF", Color("ff9a4a")], "guard": ["ÜBERLEBEN", Color("7be06a")], "move": ["SCHUB", Color("7ff4ff")], "loot": ["BEUTE", Color("ffd76a")]}
const DEFS := {
	"shard": {"title": "SPLITTERKERN", "kind": "attack", "text": "Jeder fünfte zerstörte Gegner explodiert und reißt andere mit."},
	"first": {"title": "ERSTSCHLAG", "kind": "attack", "text": "+60 % Schaden auf Gegner, die noch unversehrt sind."},
	"mercy": {"title": "GNADENSCHUSS", "kind": "attack", "text": "Gegner unter 18 % Hülle zerfallen sofort. Bosse nicht."},
	"glass": {"title": "GLASKANONE", "kind": "attack", "text": "+45 % Schaden, aber 30 % weniger Hülle."},
	"stance": {"title": "STELLUNG", "kind": "attack", "text": "Wer stehen bleibt, macht nach einem Moment 40 % mehr Schaden."},
	"wind": {"title": "FAHRTWIND", "kind": "attack", "text": "In Bewegung feuern alle Waffen 25 % schneller."},
	"rod": {"title": "BLITZABLEITER", "kind": "attack", "text": "Alle 2,5 Sekunden springt ein Blitz durch vier Gegner."},
	"collector": {"title": "WAFFENNARR", "kind": "attack", "text": "+4 % Schaden für jedes Modul, das eingebaut ist."},
	"eater": {"title": "SCHROTTFRESSER", "kind": "guard", "text": "Je 10 Abschüsse heilen die Hülle um 2 Punkte."},
	"heart": {"title": "ZWEITES HERZ", "kind": "guard", "text": "Einmal steht dein Mech wieder auf, statt zu fallen."},
	"emergency": {"title": "NOTSTROM", "kind": "guard", "text": "Je weniger Hülle, desto mehr Schaden: bis zu 60 %."},
	"frost": {"title": "FROSTKERN", "kind": "guard", "text": "Jeder achte Treffer kühlt sein Ziel und bremst es."},
	"double": {"title": "DOPPELSCHUB", "kind": "move", "text": "Zwei Schübe direkt nacheinander."},
	"trail": {"title": "MINENSPUR", "kind": "move", "text": "Jeder Schub legt drei Minen hinter dich."},
	"warp": {"title": "ZEITDEHNER", "kind": "move", "text": "Durch einen Treffer geschoben? Die Gegner stehen fast still."},
	"anvil": {"title": "AMBOSS", "kind": "move", "text": "Der Stampfer nach dem Schub trifft doppelt so hart und weiter."},
	"harvest": {"title": "ERNTEFELD", "kind": "loot", "text": "Je 15 gesammelte Erfahrung löst dein Mech eine Druckwelle aus."},
	"luck": {"title": "GLÜCKSWÜRFEL", "kind": "loot", "text": "Zwei Neuwürfe mehr, und Glückstreffer kommen viel öfter."},
	"bounty": {"title": "KOPFGELD", "kind": "loot", "text": "Anführer kommen öfter und bringen je 25 Schrott mehr."},
	"heat": {"title": "HITZESTAU", "kind": "loot", "text": "Waffen heizen schneller auf und bleiben 3 Sekunden länger überhitzt."},
}
const CHOICES := 3
const FIRST_BONUS := 0.6
const MERCY := 0.18
const GLASS_POWER := 0.45
const GLASS_HULL := 0.7
const STANCE_POWER := 0.4
const STANCE_AFTER := 0.5
const EMERGENCY_POWER := 0.6
const COLLECTOR_STEP := 0.04
const WIND_RATE := 1.25
const SHARD_CHANCE := 0.2
const SHARD_RADIUS := 95.0
const SHARD_DAMAGE := 16.0
## Who falls to a splinter passes it on far less often. Otherwise one spark would clear the whole square.
const SHARD_CHAIN := 0.35
## So many explosions are shown and heard at once; the rest only does its work.
const SHARDS_SHOWN := 3
const ROD_EVERY := 2.5
const ROD_JUMPS := 4
const ROD_DAMAGE := 20.0
const FROST_CHANCE := 0.125
## A steady beam hits in every frame. It counts as a new hit after this time.
const FROST_AGAIN := 0.35
const FROST_SLOW := 0.45
const EATER_KILLS := 10
const EATER_HEAL := 2.0
const TRAIL_MINES := 3
const TRAIL_DAMAGE := 34.0
const TRAIL_RADIUS := 78.0
const WARP_TIME := 1.8
const WARP_PACE := 0.22
const HARVEST_EVERY := 15
const HARVEST_RADIUS := 175.0
const HARVEST_DAMAGE := 24.0
const HEART_HULL := 0.45
const HEAT_TIME := 3.0
const HEAT_GAIN := 1.35
const BOUNTY_GAP := 0.65
const BOUNTY_SCRAP := 25
const LUCK_REROLLS := 2
## How often a card brings two levels at once.
const LUCKY := 0.12
const LUCKY_MORE := 0.3
## What a golden crate holds once there is nothing left to find.
const EMPTY_SCRAP := 40

## In the order they were found.
var owned: Array[String] = []
## Own dice, so that the waves of a daily mission do not depend on what somebody picked.
var rng := RandomNumberGenerator.new()
## The three on offer, kept while the screen is open.
var offer: Array = []
## Cards of the current level-up that bring two levels.
var lucky: Array = []
var still := 0.0
var rod_in := ROD_EVERY
var slowed := 0.0
var gathered := 0
var eaten := 0
var counted := 0
var risen := false
var _bursts: Array[Vector2] = []


func _init(from := 0) -> void:
	rng.seed = from ^ 0x5C4A9F


func has(id: String) -> bool:
	return id in owned


static func power(game) -> float:
	return game.progress.damage_multiplier() * RunSimulation.threat(game) * (1.0 + game.elapsed / 240.0)


## Rolls what a golden crate offers. Finds that are already on board do not come again.
func roll() -> Array:
	var left := IDS.filter(func(id): return id not in owned)
	offer = []
	while offer.size() < CHOICES and not left.is_empty():
		offer.append(left.pop_at(rng.randi() % left.size()))
	return offer


func take(game, id: String) -> void:
	if has(id):
		return
	owned.append(id)
	offer = []
	match id:
		"glass":
			game.hp = minf(game.hp, game.max_hp())
		"luck":
			game.rerolls += LUCK_REROLLS
		"double":
			game.dash.stock = 2
			game.dash.spare = 1
		"bounty":
			game.next_elite_at = minf(game.next_elite_at, game.elapsed + RunSimulation.ELITE_GAP * BOUNTY_GAP)
	if not game.autoplay and id not in game.progress.finds:
		game.progress.finds.append(id)
	game.hud_module_sig = ""


## Which of the cards bring two levels this time.
func roll_lucky(state: UpgradeState, ids: Array) -> void:
	lucky = ids.filter(func(id): return not UpgradeState.EVOLUTIONS.has(id) and state.level(id) <= 3 and rng.randf() < (LUCKY_MORE if has("luck") else LUCKY))


## Share that comes on top of all damage right now.
func boost(game) -> float:
	var sum := 0.0
	if has("glass"):
		sum += GLASS_POWER
	if has("stance") and still >= STANCE_AFTER:
		sum += STANCE_POWER
	if has("emergency"):
		sum += EMERGENCY_POWER * clampf(1.0 - game.hp / maxf(game.max_hp(), 1.0), 0.0, 1.0)
	if has("collector"):
		sum += COLLECTOR_STEP * game.state.levels.values().filter(func(level): return level > 0).size()
	return sum


func hull() -> float:
	return GLASS_HULL if has("glass") else 1.0


func foe_pace() -> float:
	return WARP_PACE if slowed > 0.0 else 1.0


## Called for every hit before it lands.
func amplify(game, enemy: Dictionary, amount: float) -> float:
	if owned.is_empty() or amount <= 0.0:
		return amount
	if has("first") and enemy.hp >= enemy.max_hp:
		amount *= 1.0 + FIRST_BONUS
	if has("frost") and game.elapsed >= float(enemy.get("frost_at", 0.0)):
		enemy["frost_at"] = game.elapsed + FROST_AGAIN
		if rng.randf() < FROST_CHANCE:
			SpecialWeapons.chill(enemy, FROST_SLOW)
	return amount


## Called after a hit. Returns whether what is left of the enemy falls apart.
func finishes(enemy: Dictionary) -> bool:
	return has("mercy") and enemy.hp > 0.0 and enemy.hp < enemy.max_hp * MERCY and enemy.kind not in CameraFeedback.BOSS_KINDS


func killed(enemy: Dictionary) -> void:
	if has("shard") and enemy.kind not in CameraFeedback.BOSS_KINDS and rng.randf() < SHARD_CHANCE * (SHARD_CHAIN if enemy.get("splinter", false) else 1.0):
		_bursts.append(enemy.pos)


func dodged() -> void:
	if has("warp"):
		slowed = WARP_TIME


func dashed(game) -> void:
	if not has("trail"):
		return
	var way: Vector2 = game.dash.direction
	for i in TRAIL_MINES:
		var spot: Vector2 = game.player + way * (14.0 + 54.0 * i)
		game.special.mines.append({"by": "find", "pos": spot, "from": game.player, "age": 0.0, "damage": TRAIL_DAMAGE * power(game), "crit": false, "radius": TRAIL_RADIUS})
	game.play_sfx(&"mine", game.player)


func collected(game, amount: int) -> void:
	if not has("harvest"):
		return
	gathered += amount
	if gathered >= HARVEST_EVERY:
		gathered %= HARVEST_EVERY
		_wave(game, HARVEST_RADIUS, HARVEST_DAMAGE * power(game), 380.0)


func update(game, delta: float) -> void:
	still = still + delta if game.move_dir == Vector2.ZERO and not game.dash.active() else 0.0
	slowed = maxf(0.0, slowed - delta)
	game.combo.gear = WIND_RATE if has("wind") and game.move_dir != Vector2.ZERO else 1.0
	if has("eater"):
		eaten += game.kills - counted
		if eaten >= EATER_KILLS:
			if game.hp > 0.0 and not Mutations.has(game, "rust"):
				game.hp = minf(maxf(game.hp, game.max_hp()), game.hp + EATER_HEAL * (eaten / EATER_KILLS))
			eaten %= EATER_KILLS
	counted = game.kills
	_explode(game)
	if has("rod") and not game.pilot.falling():
		rod_in -= delta
		if rod_in <= 0.0:
			rod_in = ROD_EVERY if _bolt(game) else 0.3


## What fell in the last frame goes off now, so a chain runs through the swarm instead of vanishing at once.
func _explode(game) -> void:
	if _bursts.is_empty():
		return
	var hit := SHARD_DAMAGE * power(game)
	var now := _bursts
	_bursts = []
	for i in now.size():
		var at: Vector2 = now[i]
		for enemy: Dictionary in game.enemies:
			if enemy.hp > 0.0 and enemy.pos.distance_squared_to(at) < SHARD_RADIUS * SHARD_RADIUS:
				DamageReport.hit(game, enemy, hit, "find")
				enemy.flash = 0.15
				if enemy.hp <= 0.0:
					enemy["splinter"] = true
		if i < SHARDS_SHOWN:
			game.world_3d.effects_3d.burst(at, "explosion")
			game.play_sfx(&"explosion", at, 1.25)


func _bolt(game) -> bool:
	var struck: Array = []
	var from := Vector3(game.player.x / 50.0, 2.4, game.player.y / 50.0)
	var at: Vector2 = game.player
	for i in ROD_JUMPS:
		var next := SpecialWeapons._nearest(game, at, 380.0 if i == 0 else 180.0, struck)
		if next.is_empty():
			break
		struck.append(next)
		DamageReport.hit(game, next, ROD_DAMAGE * power(game), "find")
		next.flash = 0.15
		var to := Vector3(next.pos.x / 50.0, WeaponLogic.target_height(next), next.pos.y / 50.0)
		game.world_3d.bolts.strike(from, to)
		from = to
		at = next.pos
	if not struck.is_empty():
		game.play_sfx(&"zap", game.player, 1.1)
	return not struck.is_empty()


func _wave(game, radius: float, hit: float, push: float) -> void:
	for enemy: Dictionary in game.enemies:
		if enemy.hp > 0.0 and enemy.pos.distance_squared_to(game.player) < radius * radius:
			DamageReport.hit(game, enemy, hit, "find")
			enemy.flash = 0.15
	SwarmPhysics.knock_area(game.enemies, game.player, radius, push)
	game.world_3d.effects_3d.shock_ring(game.player, radius, true)
	game.play_sfx(&"explosion", game.player, 1.4)


## The hull is gone. Once, the mech gets up again.
func rise(game) -> bool:
	if risen or not has("heart") or game.pilot.phase == PilotRun.FOOT:
		return false
	risen = true
	game.hp = game.max_hp() * HEART_HULL
	game.pilot.safe = 2.4
	_wave(game, 290.0, 120.0 * power(game), 620.0)
	game.feedback("boss_death")
	game.play_sfx(&"evolution", game.player)
	RunBanner.say(game, "ZWEITES HERZ!", "Dein Mech steht wieder auf", MechParts.GOLD, true, 2.0)
	game.hud_module_sig = ""
	return true


## Has this one done what it can do?
func spent(id: String) -> bool:
	return id == "heart" and risen
