class_name SwarmPhysics
extends RefCounted
## Gives the swarm mass: hits push enemies back and enemies keep their distance.
## Works on the enemy dictionaries of the 2D simulation (50 units = 1 metre).

## Share of a push each enemy kind takes. Bosses do not move.
const KNOCK_SCALE := [1.0, 0.35, 0.7, 0.0, 1.1, 0.0, 0.35, 1.0, 0.2, 0.1, 0.0, 0.0, 0.0]
const ELITE_KNOCK := 0.4
const MAX_KNOCK := 540.0
## A push of speed v moves an enemy v / KNOCK_DECAY units in total.
const KNOCK_DECAY := 9.0
## At this push speed the enemy no longer walks towards the player.
const STAGGER_SPEED := 160.0

const BODY_RADIUS := [20.0, 32.0, 27.0, 0.0, 23.0, 0.0, 31.0, 22.0, 36.0, 0.0, 0.0, 0.0, 0.0]
const ELITE_RADIUS := 1.4
## At least twice the largest radius.
const CELL := 104.0
const INTERVAL := 1.0 / 30.0
const PUSH_RATE := 9.0
const MAX_PUSH := 170.0
## Enemies further away are off screen and may overlap.
const ACTIVE_RANGE := 620.0

var clock := 0.0


static func knock(enemy: Dictionary, direction: Vector2, strength: float) -> void:
	var share: float = KNOCK_SCALE[enemy.kind] * (ELITE_KNOCK if enemy.get("elite", false) else 1.0)
	if share <= 0.0 or direction == Vector2.ZERO:
		return
	var current: Vector2 = enemy.get("knock", Vector2.ZERO)
	enemy["knock"] = (current + direction.normalized() * strength * share).limit_length(MAX_KNOCK)


static func knock_area(enemies: Array[Dictionary], center: Vector2, radius: float, strength: float, skip := {}) -> void:
	for enemy in enemies:
		var offset: Vector2 = enemy.pos - center
		var distance := offset.length()
		if distance < radius and not is_same(enemy, skip):
			knock(enemy, offset, strength * (1.0 - 0.5 * distance / radius))


## Ploughs through the swarm: enemies near `center` are thrown sideways out of the path.
static func plough(enemies: Array[Dictionary], center: Vector2, direction: Vector2, radius: float, strength: float) -> void:
	for enemy in enemies:
		var offset: Vector2 = enemy.pos - center
		if offset.length_squared() < radius * radius:
			var side := direction.orthogonal() * (1.0 if direction.orthogonal().dot(offset) >= 0.0 else -1.0)
			knock(enemy, side + direction * 0.35, strength)


## Applies push and separation. Returns how much of its own speed the enemy keeps (0..1).
static func step(enemy: Dictionary, delta: float) -> float:
	var push: Vector2 = enemy.get("push", Vector2.ZERO)
	if push != Vector2.ZERO:
		enemy.pos += push * delta
	var velocity: Vector2 = enemy.get("knock", Vector2.ZERO)
	if velocity == Vector2.ZERO:
		return 1.0
	# Exact integral of the decaying speed, so the distance does not depend on the frame rate.
	var decay := exp(-KNOCK_DECAY * delta)
	enemy.pos += velocity * (1.0 - decay) / KNOCK_DECAY
	var walk := 1.0 - clampf(velocity.length() / STAGGER_SPEED, 0.0, 1.0)
	velocity *= decay
	enemy["knock"] = velocity if velocity.length_squared() > 16.0 else Vector2.ZERO
	return walk


static func body_radius(enemy: Dictionary) -> float:
	return BODY_RADIUS[enemy.kind] * (ELITE_RADIUS if enemy.get("elite", false) else 1.0)


## Recalculates the separation speed ("push") 30 times per second with a grid.
func separate(enemies: Array[Dictionary], center: Vector2, delta: float) -> void:
	clock -= delta
	if clock > 0.0:
		return
	clock = INTERVAL
	var active: Array[Dictionary] = []
	var points := PackedVector2Array()
	var radii := PackedFloat32Array()
	var pushes := PackedVector2Array()
	var grid := {}
	for enemy in enemies:
		var radius := body_radius(enemy)
		var pos: Vector2 = enemy.pos
		if radius <= 0.0 or absf(pos.x - center.x) > ACTIVE_RANGE or absf(pos.y - center.y) > ACTIVE_RANGE:
			enemy["push"] = Vector2.ZERO
			continue
		var index := active.size()
		active.append(enemy)
		points.append(pos)
		radii.append(radius)
		pushes.append(Vector2.ZERO)
		var cell := Vector2i((pos / CELL).floor())
		# Only earlier enemies are in the grid, so every pair is checked once.
		for cx in range(cell.x - 1, cell.x + 2):
			for cy in range(cell.y - 1, cell.y + 2):
				var others: Variant = grid.get(Vector2i(cx, cy))
				if others == null:
					continue
				for other: int in others:
					var offset := pos - points[other]
					var reach := radius + radii[other]
					var distance_squared := offset.length_squared()
					if distance_squared >= reach * reach:
						continue
					var distance := sqrt(distance_squared)
					var away := offset / distance if distance > 0.01 else Vector2.from_angle(float(index) * 2.4)
					var speed := (reach - distance) * PUSH_RATE
					# The heavier body moves less.
					var share := radii[other] / reach
					pushes[index] += away * speed * share * 2.0
					pushes[other] -= away * speed * (1.0 - share) * 2.0
		if grid.has(cell):
			grid[cell].append(index)
		else:
			grid[cell] = [index]
	for i in range(active.size()):
		active[i]["push"] = pushes[i].limit_length(MAX_PUSH)
