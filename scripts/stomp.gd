class_name Stomp
extends RefCounted
## Every thruster dash ends in a stomp: the mech comes down hard, hurts what stands close and throws it back.

const RADIUS := 118.0
const DAMAGE := 14.0
## Grows with the level of the run, so it still matters late.
const LEVEL_STEP := 0.06
const PUSH := 380.0


static func damage(game) -> float:
	return DAMAGE * (1.0 + (game.level - 1) * LEVEL_STEP) * game.progress.damage_multiplier() * (1.0 + game.progress.perk("stomp") + game.progress.part_sum("stomp")) * (2.0 if game.finds.has("anvil") else 1.0)


static func land(game, size := 1.0) -> void:
	var radius := RADIUS * size * (1.35 if game.finds.has("anvil") else 1.0)
	var hit := damage(game) * size
	var shown := 0
	for enemy: Dictionary in game.enemies:
		if enemy.pos.distance_to(game.player) >= radius:
			continue
		DamageReport.hit(game, enemy, hit, "stomp")
		enemy.flash = 0.15
		if shown < 4:
			shown += 1
			game.world_3d.effects_3d.damage(enemy.pos, int(hit), false)
	SwarmPhysics.knock_area(game.enemies, game.player, radius, PUSH)
	game.city.blast(game, game.player, radius * 0.8, hit)
	game.world_3d.impacts.crater(game.player, radius * 0.5)
	game.world_3d.effects_3d.shock_ring(game.player, radius)
	game.world_3d.actor().land()
	game.play_sfx(&"explosion", game.player, 0.62)
	game.feedback("stomp")
