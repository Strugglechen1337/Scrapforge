class_name WeaponMastery
extends RefCounted
## Whoever fights with a weapon gets better with it. All hull it ever took from enemies counts, evolutions
## count for the weapon they came from. Every rank brings a little damage for this weapon and a paint for it.

const WEAPONS := ["minigun", "autocannon", "railgun", "laser", "plasma", "flamethrower", "cryo", "disc", "rocket", "mortar", "turret", "tesla", "drone", "mines", "saw"]
const RANKS := [
	{"title": "BRONZE", "need": 15000, "tint": Color("d08a4e")},
	{"title": "STAHL", "need": 50000, "tint": Color("b9c6d2")},
	{"title": "GOLD", "need": 130000, "tint": Color("ffcf4a")},
	{"title": "GLUT", "need": 300000, "tint": Color("ff7a3c")},
	{"title": "PLASMA", "need": 650000, "tint": Color("6fe9ff")},
]
const PER_RANK := 0.02
## What a paint changes on the material of a weapon.
const PAINTS := [
	{"paint": Color("a56a36"), "camo": Color("6b3f1f"), "camo_light": Color("cf9458"), "camo_amount": 0.35, "accent": Color("4c5a4a")},
	{"paint": Color("9aa6b1"), "camo": Color("5f6b76"), "camo_light": Color("cfd8e0"), "camo_amount": 0.25, "accent": Color("c23a2a"), "rust": 0.05},
	{"paint": Color("e0a52c"), "camo": Color("a56d12"), "camo_light": Color("ffe08a"), "camo_amount": 0.30, "accent": Color("26282c"), "rust": 0.0},
	{"paint": Color("26221f"), "camo": Color("e2521a"), "camo_light": Color("ffa53a"), "camo_amount": 0.80, "accent": Color("ff7a1e"), "rust": 0.05},
	{"paint": Color("20285c"), "camo": Color("6a35c8"), "camo_light": Color("4fe6ff"), "camo_amount": 0.80, "accent": Color("4fe6ff"), "rust": 0.0},
]


static func rank_for(damage: float) -> int:
	var out := 0
	for rank: Dictionary in RANKS:
		if damage >= rank.need:
			out += 1
	return out


static func rank(progress: ProgressState, id: String) -> int:
	return rank_for(float(progress.mastery.get(id, 0.0)))


## How far it is from this rank to the next, 0 to 1.
static func way(progress: ProgressState, id: String) -> float:
	var now := rank(progress, id)
	if now >= RANKS.size():
		return 1.0
	var from: float = RANKS[now - 1].need if now > 0 else 0.0
	return clampf((float(progress.mastery.get(id, 0.0)) - from) / (RANKS[now].need - from), 0.0, 1.0)


## Weapon -> factor on its damage for one run. In the missions everybody plays alike it does not count.
static func skill(progress: ProgressState) -> Dictionary:
	var out := {}
	if not progress.on_loan():
		for id: String in WEAPONS:
			if rank(progress, id) > 0:
				out[id] = 1.0 + rank(progress, id) * PER_RANK
	return out


## The paint a weapon wears, 0 for the colours of the mech. The newest one unless another was picked.
static func paint(progress: ProgressState, id: String) -> int:
	return clampi(int(progress.weapon_paint.get(id, RANKS.size())), 0, rank(progress, id))


static func next_paint(progress: ProgressState, id: String) -> void:
	progress.weapon_paint[id] = (paint(progress, id) + 1) % (rank(progress, id) + 1)


static func paints(progress: ProgressState) -> Dictionary:
	var out := {}
	for id: String in WEAPONS:
		if paint(progress, id) > 0:
			out[id] = paint(progress, id)
	return out


## Material set for a weapon in one of the paints.
static func gear(skin: Resource, evolved: bool, number: int) -> Dictionary:
	var set := ComicLook.gear(skin, evolved)
	if number > 0:
		for mat: ShaderMaterial in set.values():
			for key: String in PAINTS[number - 1]:
				# An evolution keeps its violet marks.
				if key != "accent" or not evolved:
					mat.set_shader_parameter(key, PAINTS[number - 1][key])
	return set


## Adds what a run did beyond what is `booked` already. Returns the ranks reached as [weapon, rank].
static func earn(progress: ProgressState, dealt: Dictionary, booked: Dictionary) -> Array:
	var out := []
	for id: String in WEAPONS:
		var more := float(dealt.get(id, 0.0)) - float(booked.get(id, 0.0))
		if more <= 0.0:
			continue
		var before := rank(progress, id)
		progress.mastery[id] = float(progress.mastery.get(id, 0.0)) + more
		if rank(progress, id) > before:
			out.append([id, rank(progress, id)])
	return out
