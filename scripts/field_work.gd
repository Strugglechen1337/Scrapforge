class_name FieldWork
extends RefCounted
## What a pilot can do with bare hands: take over heavy machines of the enemy, patch up the own wreck
## and search houses. It is enough to stand next to it for a moment.

const HACK_REACH := 92.0
const HACK_TIME := 1.7
## These can be taken over.
const HACKABLE := [1, 2, 6, 8]
const MOST := 3
const SERVES := 40.0
const HACK_SIGHT := 460.0
const HACK_POWER := 9.0
const WRECK_REACH := 105.0
## Every further repair takes longer and brings back less.
const FIX_TIME := [5.0, 8.0, 11.0]
const FIX_HULL := [0.5, 0.35, 0.25]
const SEARCH_REACH := 50.0
const SEARCH_TIME := 2.2
const WORDS := {"hack": "HACKEN", "fix": "MECH REPARIEREN", "search": "DURCHSUCHEN"}

## What is being done right now: kind "hack", "fix", "search" or "", where, and how far it is.
var task := ""
var at := Vector2.ZERO
var share := 0.0
var goal: Variant = null
var fixed := 0
var searched := {}
var hacked := 0
## Machines of the enemy that fight for the pilot.
var turned: Array[Dictionary] = []


func update(game, delta: float) -> void:
	_lead(game, delta)
	if not game.pilot.on_foot() or game.ride.riding() or game.pilot.leap > 0.0:
		task = ""
		share = 0.0
		return
	var before := task
	var was: Variant = goal
	var need := _choose(game)
	if task == "" or task != before or not is_same(was, goal):
		share = 0.0
	if task == "":
		return
	share += delta / need
	if share >= 1.0:
		share = 0.0
		match task:
			"hack":
				_take_over(game, goal)
			"fix":
				_climb_back(game)
			"search":
				_search(game, goal)
		task = ""
		goal = null


## Sets task, goal and place. Returns how long it takes.
func _choose(game) -> float:
	task = ""
	var wreck: Dictionary = game.pilot.wreck
	if can_fix(game) and wreck.pos.distance_to(game.player) < WRECK_REACH:
		task = "fix"
		goal = "wreck"
		at = wreck.pos
		return FIX_TIME[mini(fixed, 2)]
	if turned.size() < MOST:
		var best := HACK_REACH
		var prey := {}
		for enemy: Dictionary in game.enemies:
			if enemy.kind in HACKABLE and enemy.hp > 0.0:
				var far: float = enemy.pos.distance_to(game.player) - (22.0 if task == "" and is_same(enemy, goal) else 0.0)
				if far < best:
					best = far
					prey = enemy
		if not prey.is_empty():
			task = "hack"
			goal = prey
			at = prey.pos
			return HACK_TIME * (1.6 if prey.get("elite", false) else 1.0)
	if game.city.active():
		for id: int in game.city.houses.size():
			var house: Dictionary = game.city.houses[id]
			if house.standing and house.type in CityBlocks.HOUSES and not searched.has(id) and CityBlocks.gap_to(house, game.player) < SEARCH_REACH:
				task = "search"
				goal = id
				at = house.pos
				return SEARCH_TIME
	goal = null
	return 1.0


static func can_fix(game) -> bool:
	return game.pilot.on_foot() and not game.pilot.wreck.is_empty() and not game.pilot.wreck.tank


func _take_over(game, enemy: Dictionary) -> void:
	hacked += 1
	game.enemies.erase(enemy)
	enemy["served"] = 0.0
	enemy["wait"] = 0.3
	enemy.erase("phase")
	enemy.erase("knock")
	turned.append(enemy)
	game.progress.stats["hacks"] = int(game.progress.stats.get("hacks", 0)) + 1
	game.world_3d.effects_3d.shock_ring(enemy.pos, 120.0, true)
	game.play_sfx(&"upgrade", enemy.pos)
	RunBanner.say(game, "ÜBERNOMMEN!", "Die Maschine kämpft jetzt für dich", ScrapUI.CYAN, false, 1.4)


func _climb_back(game) -> void:
	var left: float = FIX_HULL[mini(fixed, 2)]
	fixed += 1
	game.pilot.climb_back(game, left)


func _search(game, id: int) -> void:
	searched[id] = true
	var roll: float = game.dice.randf()
	var spot: Vector2 = game.player
	var found := "SCHROTT GEFUNDEN"
	if roll < 0.34 and not Mutations.has(game, "rust"):
		game.kits.append(spot)
		found = "VERBANDSKASTEN GEFUNDEN"
	elif roll < 0.52:
		game.crates.append(spot)
		found = "KISTE GEFUNDEN"
	else:
		game.motes.reward(spot, 14 + int(game.elapsed / 20.0))
	game.play_sfx(&"level_up", spot, 1.2)
	RunBanner.say(game, found, "", Color("ffc873"), false, 1.1)


## The taken machines stay near the pilot and go for whatever comes close.
func _lead(game, delta: float) -> void:
	for i in turned.size():
		var one := turned[i]
		one.served += delta
		one.flash = 0.0
		one["shine"] = -0.8
		one["speed"] = maxf(one.speed, 95.0)
		var prey: Dictionary = game.allies._nearest(game, one.pos, HACK_SIGHT)
		var place: Vector2 = game.player + Vector2.from_angle(TAU * i / maxi(turned.size(), 1) + 0.6) * 95.0
		var go: Vector2 = place - one.pos
		var way := go
		if not prey.is_empty() and one.pos.distance_to(game.player) < 420.0:
			way = prey.pos - one.pos
			go = way if way.length() > (190.0 if one.kind in [1, 2] else 44.0) else Vector2.ZERO
			one.wait -= delta
			if one.wait <= 0.0:
				_fight(game, one, prey, way)
		if go.length() > 12.0:
			one.pos += go.normalized() * minf(one.speed * delta, go.length())
			if game.city.active():
				one.pos = game.city.outside(one.pos, 16.0)
		if way.length() > 1.0:
			one["heading"] = way.normalized()
		if one.served >= SERVES:
			_burst(game, one)
	turned = turned.filter(func(one): return one.served < SERVES)


func _fight(game, one: Dictionary, prey: Dictionary, way: Vector2) -> void:
	var power: float = (HACK_POWER + 0.05 * game.elapsed) * game.progress.damage_multiplier() * (2.0 if one.get("elite", false) else 1.0)
	if one.kind in [1, 2]:
		one.wait = 0.32
		var from: Vector2 = one.pos + way.normalized() * 24.0
		var bullet := {"pos": from, "y": 0.9, "vel": way.normalized() * 760.0, "life": 0.7, "damage": power, "by": "hacked", "crit": false, "visual": "turret"}
		WeaponLogic.guide(bullet, prey)
		game.bullets.append(bullet)
		game.play_sfx(&"turret", one.pos, 1.2)
	elif way.length() < 62.0:
		one.wait = 0.4
		DamageReport.hit(game, prey, power * 2.6, "hacked")
		prey.flash = 0.14
		SwarmPhysics.knock(prey, way, 260.0)
		game.world_3d.effects_3d.hit(prey.pos, way.normalized())


## At the end the overloaded core takes some of the others along.
func _burst(game, one: Dictionary) -> void:
	for enemy: Dictionary in game.enemies:
		if enemy.pos.distance_to(one.pos) < 130.0:
			DamageReport.hit(game, enemy, 60.0 * game.progress.damage_multiplier(), "hacked")
			enemy.flash = 0.15
	game.world_3d.effects_3d.explode(one.pos, 1)
	game.play_sfx(&"explosion", one.pos)


## Rings on the floor.
func mark(game, floor: FloorMarkers3D) -> void:
	for one in turned:
		floor.circle(one.pos, 34.0, 1.0 - one.served / SERVES, ScrapUI.CYAN)
	if can_fix(game):
		floor.circle(game.pilot.wreck.pos, WRECK_REACH, share if task == "fix" else 0.0, FloorMarkers3D.REPAIR)
	if task == "hack":
		floor.circle(at, 46.0, share, ScrapUI.CYAN)
	elif task == "search":
		floor.circle(game.player, 46.0, share, Color("ffc873"))
	for charge in game.ability.charges:
		floor.circle(charge.pos, RunAbility.CHARGE_RADIUS, 1.0 - charge.left / RunAbility.FUSE, FloorMarkers3D.DANGER)
	if game.ability.cloaked():
		floor.circle(game.player, 40.0, game.ability.left / float(RunAbility.KINDS.cloak.time), ScrapUI.CYAN)


## Says above the pilot what is going on.
class Hint extends Control:
	var game: Node

	func _init(owner: Node) -> void:
		game = owner
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _process(_delta: float) -> void:
		visible = game.mode == "playing" and game.field.task != ""
		if visible:
			queue_redraw()

	func _draw() -> void:
		if game.field.task == "":
			return
		var camera: Camera3D = game.world_3d.camera
		var spot := get_global_transform_with_canvas().affine_inverse() * camera.unproject_position(Vector3(game.player.x / 50.0, 2.3, game.player.y / 50.0))
		var face := ScrapUI.font(700, 0)
		var word := "%s  %d %%" % [tr(WORDS[game.field.task]), int(game.field.share * 100.0)]
		var at := spot + Vector2(-140, 0)
		draw_string_outline(face, at, word, HORIZONTAL_ALIGNMENT_CENTER, 280, 19, 6, Color(0.02, 0.03, 0.04, 0.9))
		draw_string(face, at, word, HORIZONTAL_ALIGNMENT_CENTER, 280, 19, Color.WHITE)
		draw_rect(Rect2(spot + Vector2(-60, 7), Vector2(120, 8)), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(spot + Vector2(-58, 9), Vector2(116 * game.field.share, 4)), ScrapUI.CYAN)
