class_name ComboMeter
extends RefCounted
## Kills in quick succession build a combo and heat up the weapons. At full heat they overheat:
## for a few seconds everything fires much faster. A broken combo lets the heat go.

const WINDOW := 2.6
## The longer the combo, the faster the next kill has to come.
const WINDOW_MIN := 0.55
const WINDOW_STEP := 0.01
const HEAT_PER_KILL := 1.0 / 100.0
const COOLING := 0.03
const COOLING_IDLE := 0.25
const OVERHEAT_TIME := 5.0
const FIRE_RATE := 1.4
const DASH_RECHARGE := 2.0
const NOVA_RADIUS := 165.0
const NOVA_DAMAGE := 28.0
const NOVA_PUSH := 420.0
## Reaching one of these drops extra experience.
const STEPS := [25, 50, 100, 200, 350, 500, 750, 1000]
## Smaller combos are not shown.
const SHOWN_FROM := 5
const REACTOR_DAMAGE := 8.0

var count := 0
var best := 0
var time_left := 0.0
var heat := 0.0
var overheat := 0.0
var full := OVERHEAT_TIME
## How much faster everything fires because of a find.
var gear := 1.0
## Fades after each kill, for the display.
var pulse := 0.0


func window() -> float:
	return maxf(WINDOW_MIN, WINDOW - count * WINDOW_STEP)


func hot() -> bool:
	return overheat > 0.0


## How much faster the weapons fire.
func rate() -> float:
	return (FIRE_RATE if hot() else 1.0) * gear


func visible() -> bool:
	return count >= SHOWN_FROM or hot()


## `heating` is off for kills by the nuclear strike: they count, but cost the weapons nothing.
func kill(game, heating := true) -> void:
	count += 1
	best = maxi(best, count)
	time_left = window()
	pulse = 1.0
	if count in STEPS:
		game.motes.reward(game.player + Vector2(0, 60), maxi(3, count / 10))
		game.play_sfx(&"level_up", game.player, 1.3)
	if not heating or hot():
		return
	add_heat(game, HEAT_PER_KILL * Mutations.factor(game.progress.mutations, "heat"))


## Adds heat to the gauge and unleashes an Overheat Nova once full.
func add_heat(game, amount: float) -> void:
	if hot() or amount <= 0.0:
		return
	heat += amount * (Prototypes.HEAT_GAIN if game.finds.has("heat") else 1.0)
	if heat >= 1.0:
		heat = 1.0
		full = OVERHEAT_TIME + game.progress.perk("overheat") + (Prototypes.HEAT_TIME if game.finds.has("heat") else 0.0)
		overheat = full
		_overheat_nova(game)
		game.play_sfx(&"alarm", game.player, 1.3)
		if Mutations.has(game, "reactor"):
			game.hp = maxf(1.0, game.hp - REACTOR_DAMAGE)
			game.hit_flash = 0.4


func _overheat_nova(game) -> void:
	var dmg: float = NOVA_DAMAGE * (1.0 + (game.level - 1) * 0.08) * game.progress.damage_multiplier()
	var r_sq := NOVA_RADIUS * NOVA_RADIUS
	var shown := 0
	for enemy: Dictionary in game.enemies:
		if enemy.hp <= 0.0 or enemy.pos.distance_squared_to(game.player) >= r_sq:
			continue
		DamageReport.hit(game, enemy, dmg, "overheat")
		enemy.flash = 0.2
		if shown < 4:
			shown += 1
			if is_instance_valid(game.world_3d):
				game.world_3d.effects_3d.damage(enemy.pos, int(dmg), true)
	SwarmPhysics.knock_area(game.enemies, game.player, NOVA_RADIUS, NOVA_PUSH)
	if is_instance_valid(game.world_3d):
		game.world_3d.effects_3d.shock_ring(game.player, NOVA_RADIUS)
	game.play_sfx(&"explosion", game.player, 1.15)
	if not game.autoplay:
		RunBanner.say(game, "ÜBERHITZT!", "+40 % FEUERRATE  ·  SCHUB ×2", ScrapUI.ORANGE, false, 1.8)


func update(delta: float) -> void:
	pulse = maxf(0.0, pulse - delta * 5.0)
	time_left = maxf(0.0, time_left - delta)
	if time_left <= 0.0:
		count = 0
	if hot():
		overheat = maxf(0.0, overheat - delta)
		heat = overheat / full
	else:
		heat = maxf(0.0, heat - delta * (COOLING if count > 0 else COOLING_IDLE))
