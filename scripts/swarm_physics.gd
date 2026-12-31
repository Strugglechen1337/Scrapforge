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
const CHAMPION_RADIUS := 1.6
## At least twice the largest radius.
const CELL := 104.0
const QUERY_CELL := 120.0
const CELL_OFFSET := 10000
const CELL_STRIDE := 20000
const INTERVAL := 1.0 / 30.0
const PUSH_RATE := 9.0
const MAX_PUSH := 170.0
## Enemies further away are off screen and may overlap.
const ACTIVE_RANGE := 620.0

var clock := 0.0
var _lookup := {}


static func _cell_key(cx: int, cy: int) -> int:
	return (cx + CELL_OFFSET) * CELL_STRIDE + (cy + CELL_OFFSET)


## Builds a spatial hash of all living enemies for fast bullet and splash queries.
func index(enemies: Array[Dictionary]) -> void:
	_lookup.clear()
	for enemy in enemies:
		if enemy.hp <= 0.0:
			continue
		var pos: Vector2 = enemy.pos
		var key := _cell_key(int(floorf(pos.x / QUERY_CELL)), int(floorf(pos.y / QUERY_CELL)))
		var bucket: Variant = _lookup.get(key)
		if bucket == null:
			_lookup[key] = [enemy]
		else:
			bucket.append(enemy)


## Returns candidate enemies within `radius` of `center` using the spatial index (falls back to all if empty).
func query(enemies: Array[Dictionary], center: Vector2, radius: float) -> Array:
	if _lookup.is_empty():
		return enemies
	var min_x := int(floorf((center.x - radius) / QUERY_CELL))
	var max_x := int(floorf((center.x + radius) / QUERY_CELL))
	var min_y := int(floorf((center.y - radius) / QUERY_CELL))
	var max_y := int(floorf((center.y + radius) / QUERY_CELL))
	var result := []
	for cx in range(min_x, max_x + 1):
		for cy in range(min_y, max_y + 1):
			var bucket: Variant = _lookup.get(_cell_key(cx, cy))
			if bucket != null:
				result.append_array(bucket)
	return result


static func knock(enemy: Dictionary, direction: Vector2, strength: float) -> void:
	var share: float = KNOCK_SCALE[enemy.kind] * (ELITE_KNOCK if enemy.get("elite", false) else 1.0)
	if share <= 0.0 or direction == Vector2.ZERO:
		return
	var current: Vector2 = enemy.get("knock", Vector2.ZERO)
	enemy["knock"] = (current + direction.normalized() * strength * share).limit_length(MAX_KNOCK)


static func knock_area(enemies: Array[Dictionary], center: Vector2, radius: float, strength: float, skip := {}) -> void:
	var radius_sq := radius * radius
	for enemy in enemies:
		var offset: Vector2 = enemy.pos - center
		var dist_sq := offset.length_squared()
		if dist_sq < radius_sq and not is_same(enemy, skip):
			knock(enemy, offset, strength * (1.0 - 0.5 * sqrt(dist_sq) / radius))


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
	return BODY_RADIUS[enemy.kind] * (1.0 if not enemy.get("elite", false) else CHAMPION_RADIUS if enemy.has("champion") else ELITE_RADIUS)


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
		var cell_x := int(floorf(pos.x / CELL))
		var cell_y := int(floorf(pos.y / CELL))
		# Only earlier enemies are in the grid, so every pair is checked once.
		for cx in range(cell_x - 1, cell_x + 2):
			for cy in range(cell_y - 1, cell_y + 2):
				var others: Variant = grid.get(_cell_key(cx, cy))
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
		var cell_key := _cell_key(cell_x, cell_y)
		if grid.has(cell_key):
			grid[cell_key].append(index)
		else:
			grid[cell_key] = [index]
	for i in range(active.size()):
		active[i]["push"] = pushes[i].limit_length(MAX_PUSH)
