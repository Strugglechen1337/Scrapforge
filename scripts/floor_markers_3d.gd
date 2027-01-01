class_name FloorMarkers3D
extends Node3D
## Warnings and goals painted with light on the floor: blast circles, ram lanes and the zone.
## Red means danger, cyan means reward. Also carries the crate of the current event.

const HAULER_SIZE := 1.05
const MAX_MARKS := 40
const DANGER := Color("ff2a2a")
const AIM := Color("1f8f9c")
const REPAIR := Color("2f9e4a")
const CODE := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color = vec3(1.0, 0.16, 0.16);
uniform float fill = 0.0;
uniform bool lane = false;
uniform float metres = 1.0;
uniform float thick = 1.0;
void fragment() {
	float a;
	if (lane) {
		float side = abs(UV.x - 0.5) * 2.0;
		float along = 1.0 - UV.y;
		float edge = smoothstep(0.80, 0.92, side) * (1.0 - smoothstep(0.94, 1.0, side));
		float arrow = step(0.72, fract(along * metres * 0.75 + abs(UV.x - 0.5) * 0.9 )) * (1.0 - smoothstep(0.6, 0.8, side));
		a = edge * 0.9 + arrow * 0.30 + step(along, fill) * 0.22 * (1.0 - smoothstep(0.85, 0.95, side));
		a *= smoothstep(0.0, 0.08, along) * smoothstep(0.0, 0.15, 1.0 - along);
	} else {
		vec2 p = (UV - 0.5) * 2.0;
		float r = length(p);
		float w = 0.05 * thick / metres;
		float edge = smoothstep(1.0 - w * 2.6, 1.0 - w * 1.6, r) * (1.0 - smoothstep(1.0 - w * 0.6, 1.0, r));
		float dash = 0.35 + 0.65 * step(0.25, fract(atan(p.y, p.x) / 6.28318 * floor(metres * 8.0) + TIME * 0.12));
		float inner = (1.0 - smoothstep(fill - 0.03, fill + 0.001, r)) * step(0.001, fill);
		a = edge * dash + inner * (0.10 + 0.22 * r * r);
	}
	ALBEDO = tint * 1.7;
	ALPHA = clamp(a, 0.0, 1.0);
}
"""

var marks: Array[MeshInstance3D] = []
var used := 0
var cargo: MeshInstance3D


func _ready() -> void:
	var shader := Shader.new()
	shader.code = CODE
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	quad.orientation = PlaneMesh.FACE_Y
	for i in range(MAX_MARKS):
		var mark := MeshInstance3D.new()
		mark.mesh = quad
		var material := ShaderMaterial.new()
		material.shader = shader
		mark.material_override = material
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.visible = i == 0
		mark.scale = Vector3.ONE * 0.001
		add_child(mark)
		marks.append(mark)
	cargo = MeshInstance3D.new()
	cargo.mesh = ComicLook.mesh("cargo")
	cargo.material_override = ComicLook.shader_material("comic", {"paint": Color("75777a"), "accent": Color("5a4130"), "rust": 0.3, "detail": 1.4})
	if not OS.has_feature("mobile"):
		var glow := OmniLight3D.new()
		glow.light_color = ScrapUI.CYAN
		glow.light_energy = 5.0
		glow.omni_range = 4.0
		glow.position = Vector3(0.3, 1.9, 0.5)
		cargo.add_child(glow)
	add_child(cargo)
	cargo.visible = false


func circle(at: Vector2, radius: float, fill: float, tint: Color, thick := 1.0) -> void:
	_mark(at, Vector3(radius / 25.0, 1.0, radius / 25.0), 0.0, fill, tint, false, radius / 50.0, thick)


## A lane from `at` in direction `heading`.
func lane(at: Vector2, heading: Vector2, length: float, width: float, fill: float, tint := DANGER) -> void:
	_mark(at + heading * length * 0.5, Vector3(width / 50.0, 1.0, length / 50.0), atan2(-heading.x, -heading.y), fill, tint, true, length / 50.0)


func _mark(at: Vector2, size: Vector3, yaw: float, fill: float, tint: Color, is_lane: bool, metres: float, thick := 1.0) -> void:
	if used >= MAX_MARKS:
		return
	var mark := marks[used]
	used += 1
	mark.visible = true
	mark.transform = Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(size), Vector3(at.x / 50.0, 0.045, at.y / 50.0))
	var material: ShaderMaterial = mark.material_override
	material.set_shader_parameter("tint", tint)
	material.set_shader_parameter("fill", fill)
	material.set_shader_parameter("lane", is_lane)
	material.set_shader_parameter("metres", metres)
	material.set_shader_parameter("thick", thick)


func update(game) -> void:
	used = 0
	cargo.visible = false
	var events: RunEvents = game.events
	if events.type == "zone":
		circle(events.target, RunEvents.ZONE_RADIUS, events.progress, ScrapUI.CYAN)
		cargo.visible = true
		cargo.scale = Vector3.ONE * 1.5
		cargo.position = Vector3(events.target.x / 50.0, 0.08, events.target.y / 50.0)
		cargo.rotation.y = 0.4
	_mark_allies(game)
	game.mission.mark(game, self)
	game.field.mark(game, self)
	if game.ride.offered():
		circle(game.ride.at, WreckRide.REACH, game.ride.entering, ScrapUI.CYAN)
	elif game.ride.riding():
		circle(game.player, WreckRide.CRUSH_RADIUS + 14.0, 0.0, ScrapUI.ORANGE)
	for hull in game.pilot.hulls:
		circle(hull.pos, PilotRun.REACH, hull.entering, BodyStage3D.GOLD if hull.id in PilotCatalog.LEGENDARY else ScrapUI.CYAN)
	if game.pilot.falling():
		circle(game.player, 70.0, game.pilot.window / PilotRun.WINDOW, DANGER)
	# Bosses first: their warnings must never be the ones that no longer fit.
	for bullet in game.bullets:
		if bullet.get("hostile", false):
			circle(bullet.pos + bullet.vel * bullet.life, bullet.radius, 1.0 - bullet.life / bullet.flight, DANGER)
	for enemy in game.enemies:
		if enemy.kind in CameraFeedback.BOSS_KINDS:
			_mark_boss(enemy)
	for leader in game.champions.alive:
		if leader.has("warn"):
			circle(leader.pos, Champions.QUAKE_RADIUS, 1.0 - leader.warn / Champions.QUAKE_WARN, DANGER)
		elif leader.champion == "warden":
			circle(leader.pos, Champions.WARD_RADIUS, 0.0, ScrapUI.VIOLET)
		elif leader.champion == "driver":
			circle(leader.pos, Champions.DRIVE_RADIUS, 0.0, Champions.TINT)
	for spot in game.golden:
		circle(spot, 52.0, 0.0, BodyStage3D.GOLD)
	_mark_hazards(game.hazards, game.player.y)
	for enemy in game.enemies:
		match enemy.kind:
			EnemyTraits.RAMMER:
				if enemy.get("phase", "") == "windup":
					lane(enemy.pos, enemy.heading, EnemyTraits.RAM_SPEED * EnemyTraits.RAM_TIME, EnemyTraits.RAM_WIDTH * 2.0, 1.0 - enemy.phase_time / EnemyTraits.RAM_WINDUP)
			EnemyTraits.BOMBER:
				if enemy.has("fuse"):
					circle(enemy.pos, EnemyTraits.BLAST_RADIUS, 1.0 - enemy.fuse / EnemyTraits.FUSE_TIME, DANGER)
			EnemyTraits.HAULER:
				circle(enemy.pos, 58.0, 0.0, ScrapUI.CYAN)
				cargo.visible = true
				cargo.scale = Vector3.ONE * HAULER_SIZE
				# On the deck behind the head.
				var heading: Vector2 = enemy.get("heading", Vector2.DOWN)
				cargo.rotation.y = atan2(heading.x, heading.y)
				cargo.position = Vector3(enemy.pos.x / 50.0, 1.09 * HAULER_SIZE + sin(game.elapsed * 5.0) * 0.02, enemy.pos.y / 50.0) - cargo.basis.z * 0.22
	if game.manual_aim and game.mode == "playing" and not game.ride.riding() and not game.pilot.falling():
		lane(game.player + game.aim_dir * 62.0, game.aim_dir, 230.0, 30.0, 0.0, AIM)
	for i in range(used, marks.size()):
		marks[i].visible = false


func _mark_hazards(hazards: ArenaHazards, game_y: float) -> void:
	if not hazards.warned():
		return
	match hazards.kind():
		"train":
			if not hazards.running() or absf(hazards.head) < 1800.0:
				lane(Vector2(-hazards.way * 1800.0, hazards.track), Vector2(hazards.way, 0.0), 3600.0, ArenaHazards.TRAIN_HALF * 2.0, clampf(hazards.time / ArenaHazards.TRAIN_WARN, 0.0, 1.0))
		"metal":
			for pool in hazards.pools:
				if pool.age > 0.0 and pool.age < ArenaHazards.POUR_WARN:
					circle(pool.pos, ArenaHazards.POUR_RADIUS, pool.age / ArenaHazards.POUR_WARN, DANGER)
		"strike":
			for pool in hazards.pools:
				if not pool.blown and pool.age > -0.9:
					circle(pool.pos, ArenaHazards.BOMB_RADIUS, clampf(pool.age / ArenaHazards.BOMB_WARN, 0.0, 1.0), DANGER)
		"rise":
			for pool in hazards.pools:
				if not pool.blown and pool.age > 0.0:
					circle(pool.pos, ArenaHazards.GRAVE_RADIUS, pool.age / ArenaHazards.GRAVE_WARN, DANGER)
		"leak":
			for pool in hazards.pools:
				if pool.age > 0.0 and pool.age < ArenaHazards.GAS_WARN:
					circle(pool.pos, ArenaHazards.GAS_RADIUS, pool.age / ArenaHazards.GAS_WARN, DANGER)
		"laser":
			if not hazards.running():
				lane(Vector2(hazards.beam, game_y - 700.0), Vector2.DOWN, 1400.0, ArenaHazards.BEAM_WIDE * 3.0, clampf(hazards.time / ArenaHazards.BEAM_WARN, 0.0, 1.0))


func _mark_allies(game) -> void:
	var allies: RunAllies = game.allies
	if game.events.type == "rescue":
		circle(allies.camp, RunAllies.CAMP_REACH, game.events.progress, ScrapUI.CYAN)
	for man in allies.soldiers:
		if man.state == "with":
			circle(man.pos, 21.0, 0.0, ScrapUI.CYAN)
	for tower in allies.open_towers():
		circle(tower.pos, RunAllies.TOWER_REACH, tower.hold, ScrapUI.CYAN)
	if not allies.post.is_empty() and allies.post.pos.distance_to(game.player) < 900.0:
		circle(allies.post.pos, allies.post.reach, 0.0 if allies.post.ours else allies.post.hold, REPAIR if allies.post.ours else ScrapUI.CYAN)


func _mark_boss(boss: Dictionary) -> void:
	if boss.get("jump_warning", 0.0) > 0.0:
		circle(boss.jump_target, BossAttacks.JUMP_RADIUS, 1.0 - boss.jump_warning / BossAttacks.JUMP_TIME, DANGER)
	for wave: Dictionary in boss.get("waves", []):
		if wave.reach >= BossAttacks.JUMP_RADIUS:
			circle(wave.at, wave.reach, 0.0, DANGER, 5.0)
	var done: float = 1.0 - boss.get("act_time", 0.0) / boss.get("act_total", 1.0)
	match boss.get("act", ""):
		"sweep_aim":
			# Where it starts, and how far it will go.
			lane(boss.pos, boss.heading, BossAttacks.SWEEP_LENGTH, 90.0, done)
			for i in range(1, 4):
				lane(boss.pos, boss.heading.rotated(boss.sweep_side * BossAttacks.SWEEP_ARC * i / 3.0), BossAttacks.SWEEP_LENGTH, 50.0, 0.0, DANGER.darkened(0.25 + i * 0.15))
		"charge_aim":
			lane(boss.pos, boss.heading, BossAttacks.CHARGE_LENGTH, BossAttacks.CHARGE_WIDTH, done)
		"rail":
			lane(boss.pos, boss.heading, BossAttacks.RAIL_LENGTH, BossAttacks.RAIL_WIDTH, done)
		"aim":
			lane(boss.pos, boss.heading, BossAttacks.FLAME_LENGTH, 190.0, done)
