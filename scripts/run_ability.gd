class_name RunAbility
extends RefCounted
## The one big button besides the thrusters. What it does depends on who is in control: Rex plants an
## explosive charge, Nova disappears, and a mech fires the special part that was built into it.

const KINDS := {
	"charge": {"title": "SPRENGLADUNG", "word": "LADUNG", "rest": 13.0, "time": 0.0, "glyph": "bomb"},
	"cloak": {"title": "TARNFELD", "word": "TARNEN", "rest": 17.0, "time": 4.5, "glyph": "swarm"},
	"emp": {"title": "EMP-WELLE", "word": "EMP", "rest": 22.0, "time": 0.0, "glyph": "burst"},
	"slowmo": {"title": "ZEITLUPE", "word": "ZEIT", "rest": 27.0, "time": 5.0, "glyph": "pause"},
	"artillery": {"title": "ARTILLERIE", "word": "SCHLAG", "rest": 24.0, "time": 0.0, "glyph": "flame"},
}
const FUSE := 1.1
const CHARGE_RADIUS := 185.0
const CHARGE_DAMAGE := 150.0
const EMP_RADIUS := 360.0
const EMP_DAMAGE := 45.0
const EMP_STUN := 3.6
const SLOWED := 0.38
const SHELLS := 7
const SHELL_DAMAGE := 95.0
const SHELL_RADIUS := 105.0
const SHELL_SIGHT := 620.0

## Kind -> seconds until it is ready again.
var rest := {}
var active := ""
var left := 0.0
## Where the swarm believes the pilot to be.
var last_seen := Vector2.ZERO
var charges: Array[Dictionary] = []


## What the button does right now, "" if nothing.
static func kind(game) -> String:
	if game.ride.riding() or game.pilot.falling():
		return ""
	match game.pilot.phase:
		PilotRun.FOOT:
			return PilotCatalog.get_def(game.progress.selected_pilot).ability
		PilotRun.SEATED:
			return game.progress.special()
	return ""


## 0 right after the use, 1 when it is ready.
func ready_share(which: String) -> float:
	return 1.0 - clampf(float(rest.get(which, 0.0)) / float(KINDS[which].rest), 0.0, 1.0) if which != "" else 0.0


func cloaked() -> bool:
	return active == "cloak"


## How fast the swarm lives.
func foe_pace() -> float:
	return SLOWED if active == "slowmo" else 1.0


func try_use(game) -> bool:
	var which := kind(game)
	if which == "" or game.mode != "playing" or game.pilot.leap > 0.0 or float(rest.get(which, 0.0)) > 0.0:
		return false
	rest[which] = float(KINDS[which].rest)
	active = which if KINDS[which].time > 0.0 else ""
	left = KINDS[which].time
	var fx: CombatEffects3D = game.world_3d.effects_3d
	match which:
		"charge":
			charges.append({"pos": game.player + game.facing * 26.0, "left": FUSE})
			game.play_sfx(&"mine", game.player)
		"cloak":
			last_seen = game.player
			fx.shock_ring(game.player, 110.0, true)
			game.play_sfx(&"dash", game.player, 1.5)
		"emp":
			_emp(game)
		"slowmo":
			fx.shock_ring(game.player, 260.0, true)
			game.play_sfx(&"frost", game.player, 0.6)
		"artillery":
			_call_shells(game)
	return true


func update(game, delta: float) -> void:
	for which: String in rest:
		rest[which] = maxf(0.0, rest[which] - delta * (1.0 + game.progress.part_sum("ability")))
	if active != "":
		left -= delta
		if left <= 0.0 or active != kind(game):
			active = ""
	if cloaked():
		game.pilot.safe = maxf(game.pilot.safe, 0.1)
	for charge in charges:
		charge.left -= delta
		if charge.left <= 0.0:
			_blow(game, charge.pos)
	charges = charges.filter(func(charge): return charge.left > 0.0)


func _power(game) -> float:
	return game.progress.damage_multiplier() * RunSimulation.threat(game) * (1.0 + game.elapsed / 300.0)


func _blow(game, at: Vector2) -> void:
	var hit := CHARGE_DAMAGE * _power(game)
	for enemy: Dictionary in game.enemies:
		var far: float = enemy.pos.distance_to(at)
		if far < CHARGE_RADIUS:
			DamageReport.hit(game, enemy, hit * (1.0 - 0.4 * far / CHARGE_RADIUS), "charge")
			enemy.flash = 0.15
	SwarmPhysics.knock_area(game.enemies, at, CHARGE_RADIUS * 1.2, 560.0)
	game.city.blast(game, at, CHARGE_RADIUS * 0.7, hit)
	game.world_3d.impacts.crater(at, 80.0)
	game.world_3d.effects_3d.shell_impact(at, CHARGE_RADIUS * 0.8, "inferno")
	game.play_sfx(&"explosion", at)
	game.feedback("heavy_hit")


func _emp(game) -> void:
	var hit := EMP_DAMAGE * _power(game)
	for enemy: Dictionary in game.enemies:
		if enemy.pos.distance_to(game.player) > EMP_RADIUS:
			continue
		DamageReport.hit(game, enemy, hit * (3.0 if enemy.kind in CameraFeedback.BOSS_KINDS else 1.0), "emp")
		enemy.flash = 0.15
		SpecialWeapons.chill(enemy, 1.0)
		if enemy.has("chill"):
			enemy.chill = EMP_STUN
	game.enemy_shots = game.enemy_shots.filter(func(shot): return shot.pos.distance_to(game.player) > EMP_RADIUS)
	game.world_3d.effects_3d.shock_ring(game.player, EMP_RADIUS, true)
	if not ComicLook.lite():
		game.world_3d.effects_3d.blow(game.player, "shock", 3.6, 0.9)
	game.play_sfx(&"zap", game.player, 0.6)
	game.feedback("stomp")


## Shells on the places where most of the swarm stands.
func _call_shells(game) -> void:
	var near: Array = game.enemies.filter(func(e): return e.pos.distance_to(game.player) < SHELL_SIGHT)
	for i in SHELLS:
		var spot: Vector2 = game.player + Vector2.from_angle(TAU * i / SHELLS) * 220.0
		if not near.is_empty():
			var prey: Dictionary = near[game.dice.randi() % near.size()]
			for enemy: Dictionary in near:
				if enemy.kind in CameraFeedback.BOSS_KINDS and i % 2 == 0:
					prey = enemy
			spot = prey.pos + Vector2.from_angle(game.dice.randf() * TAU) * 30.0
		WeaponLogic.lob(game, spot + Vector2(-160, 260), 9.0, spot, 0.7 + 0.16 * i, {"damage": SHELL_DAMAGE * _power(game), "crit": false, "radius": SHELL_RADIUS, "by": "artillery"})
	game.play_sfx(&"alarm", game.player, 1.2)


## The button: a ring that fills up, a picture, and the word below. Shared by glass and desktop.
static func draw_button(on: CanvasItem, game, center: Vector2, radius: float, words: String) -> void:
	var which := kind(game)
	if which == "":
		return
	var ability: RunAbility = game.ability
	var share := ability.ready_share(which)
	var ready := share >= 1.0
	var running := ability.active == which
	on.draw_circle(center, radius, Color(0.05, 0.045, 0.04, 0.78), true, -1.0, true)
	if ready or running:
		on.draw_circle(center, radius * 0.8, Color(ScrapUI.CYAN, 0.55 if running else 0.26), true, -1.0, true)
	on.draw_arc(center, radius, 0, TAU, 48, Color(0.02, 0.025, 0.035, 0.85), 5.0, true)
	var part := ability.left / float(KINDS[which].time) if running else share
	on.draw_arc(center, radius - 6.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(part, 0.001, 1.0), 48, ScrapUI.CYAN if ready or running else Color("4f7f8a"), 6.0, true)
	var tint := Color.WHITE if ready or running else Color("8a99a4")
	var face := ScrapUI.font(700, 0)
	var size := roundi(radius * 0.36)
	var word := on.tr(KINDS[which].word) if ready or running else str(ceili(ability.rest[which]))
	if not ready and not running:
		size = roundi(radius * 0.66)
	var middle := center + Vector2(-radius, size * 0.36)
	on.draw_string_outline(face, middle, word, HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, size, 5, Color(0.02, 0.025, 0.035, 0.9))
	on.draw_string(face, middle, word, HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, size, tint)
	if words != "":
		var below := center + Vector2(-radius, radius * 0.66)
		on.draw_string_outline(face, below, words, HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, 13, 4, Color(0.02, 0.025, 0.035, 0.9))
		on.draw_string(face, below, words, HORIZONTAL_ALIGNMENT_CENTER, radius * 2.0, 13, Color("ffdca6"))


## The gauge on the desktop, left of the thrusters.
class Gauge extends Control:
	var game: Node

	func _init(owner: Node) -> void:
		game = owner
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		custom_minimum_size = Vector2(84, 84)

	func _process(_delta: float) -> void:
		visible = not game.touch_controls.shown and RunAbility.kind(game) != ""
		if visible:
			queue_redraw()

	func _draw() -> void:
		RunAbility.draw_button(self, game, Vector2(42, 42), 40.0, InputHints.pick("[Q]", "[Y]", ""))
