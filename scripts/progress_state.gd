extends RefCounted
class_name ProgressState

const PROGRESS_PATH := "user://progress.cfg"
const UPGRADE_IDS := ["hull", "damage", "speed", "scrap", "magnet"]
## Scrap for every step. The first ones come quickly, the last ones are worth a whole evening.
const MECH_COSTS := [60, 200, 500, 1100, 2200]
const LAB_COSTS := [150, 400, 900, 1800, 3200]
const PILOT_COSTS := [50, 150, 400, 900, 1700]
const RESERVE_COSTS := [300, 1000, 2500]
## The last two steps of everything want more than scrap: a victory on this level of Difficulty or a harder one.
const GATES := [1, 2]
const UPGRADES := {
	"hull": {
		"title": "HÜLLEN-PANZERUNG",
		"desc": "+15 Max-Hülle pro Stufe",
		"max_level": 5,
		"costs": MECH_COSTS,
	},
	"damage": {
		"title": "WAFFEN-KALIBRIERUNG",
		"desc": "+8 % Schaden pro Stufe",
		"max_level": 5,
		"costs": MECH_COSTS,
	},
	"speed": {
		"title": "SERVOMOTOREN",
		"desc": "+6 % Tempo pro Stufe",
		"max_level": 5,
		"costs": MECH_COSTS,
	},
	"scrap": {
		"title": "SCHROTT-RECYCLER",
		"desc": "+20 % Schrott-Ausbeute pro Stufe",
		"max_level": 5,
		"costs": MECH_COSTS,
	},
	"magnet": {
		"title": "MAGNETFELD-KERN",
		"desc": "+15 Sammelradius pro Stufe",
		"max_level": 5,
		"costs": MECH_COSTS,
	},
}

## What the laboratory works on. More expensive, for scrap that is left over.
const LAB_IDS := ["plates", "nanobots", "hunter", "analysis", "reserve"]
const LAB := {
	"plates": {"title": "VERBUNDPLATTEN", "desc": "-2 % erlittener Schaden pro Stufe", "max_level": 5, "costs": LAB_COSTS},
	"nanobots": {"title": "NANOBOTS", "desc": "+0,12 Hülle pro Sekunde und Stufe", "max_level": 5, "costs": LAB_COSTS},
	"hunter": {"title": "BOSSJÄGER", "desc": "+6 % Schaden gegen Bosse pro Stufe", "max_level": 5, "costs": LAB_COSTS},
	"analysis": {"title": "KAMPFANALYSE", "desc": "+5 % Erfahrung pro Stufe", "max_level": 5, "costs": LAB_COSTS},
	"reserve": {"title": "ERSATZTEILLAGER", "desc": "1× mehr neu würfeln pro Stufe", "max_level": 3, "costs": RESERVE_COSTS},
}

## Stages of the base. "cost" and "bosses" are what the step to this stage takes.
const BASE := [
	{},
	{"title": "FELDSTÜTZPUNKT", "cost": 0, "bosses": 0, "perk": {}, "text": ""},
	{"title": "INDUSTRIE-HANGAR", "cost": 1200, "bosses": 0, "perk": {"hull": 15.0}, "text": "+15 HÜLLE  ·  MECH ASSAULT"},
	{"title": "FESTUNGSBASIS", "cost": 5000, "bosses": 1, "perk": {"damage": 0.10}, "text": "+10 % SCHADEN  ·  MECH ARTILLERY"},
]
const BASE_MAX := 3

var base_stage := 1
## Index into Difficulty.LEVELS.
var difficulty := 0
var nickname := ""  # Spitzname aus dem Hauptmenü
var scrap: int = 0
## Worth of the scrap of a run that is still going on. Only counts if the app never came back to it.
var unfinished := 0
## What load_from() found of such a run and paid out.
var rescued := 0
var levels: Dictionary = {}
var selected_chassis: String = "colossus"
var selected_arena: String = "ruins"
## Kind of mission for the next run, see RunMode.
var selected_mode := ""
## What the player sits in right now, if it is not the mech from the hangar. Never saved.
var worn := ""
## Extra share of damage from the modules of the current run. Never saved.
var boost := 0.0
var selected_pilot := "rex"
## Outfit per pilot.
var outfits := {}
## Training of both pilots, bought in the hangar.
var pilot_levels := {}
const PILOT_UPGRADE_IDS := ["suit", "aim", "training", "salvage"]
const PILOT_UPGRADES := {
	"suit": {"title": "KAMPFANZUG", "desc": "+12 Leben zu Fuß pro Stufe", "max_level": 5, "costs": PILOT_COSTS},
	"aim": {"title": "SCHIESSTRAINING", "desc": "+8 % Schaden zu Fuß pro Stufe", "max_level": 5, "costs": PILOT_COSTS},
	"training": {"title": "FELDERFAHRUNG", "desc": "Steigt mit 1 Upgrade mehr aus", "max_level": 5, "costs": PILOT_COSTS},
	"salvage": {"title": "SPÜRNASE", "desc": "Mehr Hüllen, öfter legendäre", "max_level": 5, "costs": PILOT_COSTS},
}
## Prototypes that were on board at least once.
var finds: Array[String] = []
var stats: Dictionary = {
	"total_kills": 0,
	"runs_completed": 0,
	"bosses_defeated": 0,
	"evolutions_unlocked": 0,
	"best_combo": 0,
	"best_endless": 0,
	"mutation_wins": 0,
	"wrecks": 0,
	"ejections": 0,
	"hulls": 0,
	"legends": 0,
	"champions": 0,
	"wins_0": 0,
	"wins_1": 0,
	"wins_2": 0,
	"enemy_0": 0, "enemy_1": 0, "enemy_2": 0, "enemy_3": 0, "enemy_4": 0,
	"enemy_5": 0, "enemy_6": 0, "enemy_7": 0, "enemy_8": 0, "enemy_9": 0,
	"enemy_10": 0, "enemy_11": 0, "enemy_12": 0,
	"mode_": 0, "mode_fortress": 0, "mode_salvage": 0, "mode_convoy": 0, "mode_scrapyard": 0, "mode_boss_rush": 0, "mode_foot": 0,
}
## What was really paid for the steps the player owns, so a reset gives back exactly that.
var paid := {}
## The highest step ever owned. Those can be bought again whatever GATES says.
var reached := {}
## Prices of the steps before the costs were lists: first step and what each further one added.
const OLD_COSTS := {
	"hull": [20, 15], "damage": [25, 20], "speed": [20, 15], "scrap": [25, 20], "magnet": [15, 15],
	"plates": [60, 50], "nanobots": [60, 50], "hunter": [60, 50], "analysis": [70, 55], "reserve": [90, 90],
	"suit": [15, 15], "aim": [20, 15], "training": [25, 25], "salvage": [25, 25],
}
## Every real run and every boss raises the rank of the mech that fought by one, for good.
const MAX_RANK := 40
const RANK_HULL := 2.0
const RANK_DAMAGE := 0.01
## Runs shorter than this many seconds bring no rank.
const RANK_TIME := 60.0
## Rank per chassis; `rank` is the one of the selected mech.
var ranks := {}
var rank: int:
	get:
		return 0 if on_loan() else rank_of(selected_chassis)
	set(value):
		ranks[selected_chassis] = clampi(value, 0, MAX_RANK)
## Parts from the kit and which one sits where, see MechParts.
var parts: Array[String] = []
## Missions of the campaign that are won, see Campaign.
var campaign_done: Array[String] = []
## Weapon -> hull it ever took, and the paint picked for it, see WeaponMastery.
var mastery := {}
var weapon_paint := {}
## Best result in the mission of the week.
var weekly_log := {"day": "", "best": 0, "tries": 0, "won": false, "paid": false}
var fitted := {}
## Handicaps of the next run, see Mutations.
var mutations: Array[String] = []
var unlocked_goals: Array[String] = []
## Explanations that were already shown, see Tips.
var tips: Array[String] = []
## The mission of the day: which day was played last, the best points, runs, and whether it was won.
var daily_log := {"day": "", "best": 0, "tries": 0, "won": false, "paid": false}
## The player's own choices while a mission of the day has taken their place. Nothing bought in the
## hangar counts as long as this is filled, but everything is still saved.
var held := {}


## The special part in the mech that the ability button fires, "" without one.
func special() -> String:
	return part("special")


## The part in one place of the mech, "" if there is none or somebody sits in something else.
func part(slot: String) -> String:
	return "" if on_loan() or worn != "" else str(fitted.get(slot, ""))


## Sum of one number over all parts, see MechParts.DEFS.
func part_sum(key: String) -> float:
	if fitted.is_empty() or on_loan() or worn != "":
		return 0.0
	var out := 0.0
	for slot: String in fitted:
		if fitted[slot] != "":
			out += float(MechParts.DEFS[fitted[slot]].get(key, 0.0))
	return out


func buy_part(id: String) -> bool:
	var price := int(MechParts.DEFS[id].get("price", -1))
	if id in parts or price < 0 or scrap < price:
		return false
	scrap -= price
	parts.append(id)
	fitted[MechParts.DEFS[id].slot] = id
	return true


func on_loan() -> bool:
	return held.has("chassis")


## Machine, pilot, ground and rules of the mission instead of the own ones.
func borrow(mission: Dictionary) -> void:
	if held.is_empty():
		held = {"chassis": selected_chassis, "arena": selected_arena, "pilot": selected_pilot, "difficulty": difficulty, "mutations": mutations}
	selected_chassis = mission.chassis
	selected_arena = mission.arena
	selected_pilot = mission.pilot
	difficulty = DailyRun.DIFFICULTY
	var rules: Array[String] = []
	rules.assign(mission.mutations)
	mutations = rules


## Only the ground and how hard it is, for the campaign. Machine and upgrades stay the own ones.
func enter(arena: String, hard: int) -> void:
	if held.is_empty():
		held = {"arena": selected_arena, "difficulty": difficulty, "mutations": mutations, "pilot": selected_pilot}
	selected_arena = arena
	# The story is told about him.
	selected_pilot = "rex"
	difficulty = hard
	mutations = [] as Array[String]


func give_back() -> void:
	if held.is_empty():
		return
	selected_chassis = held.get("chassis", selected_chassis)
	selected_arena = held.arena
	selected_pilot = held.get("pilot", selected_pilot)
	difficulty = held.difficulty
	mutations = held.mutations
	held = {}


## The own choice, no matter what is being played right now.
func _own(key: String, value: Variant) -> Variant:
	return held.get(key, value)


static func _read_log(cfg: ConfigFile, section: String) -> Dictionary:
	return {
		"day": str(cfg.get_value(section, "day", "")), "best": maxi(0, int(cfg.get_value(section, "best", 0))),
		"tries": maxi(0, int(cfg.get_value(section, "tries", 0))), "won": bool(cfg.get_value(section, "won", false)), "paid": bool(cfg.get_value(section, "paid", false)),
	}


## The same for the mission of the week. Only a victory pays, once a week.
func record_weekly(week: String, points: int, won: bool) -> Dictionary:
	if weekly_log.day != week:
		weekly_log = {"day": week, "best": 0, "tries": 0, "won": false, "paid": false}
	var record: bool = points > weekly_log.best
	weekly_log.best = maxi(weekly_log.best, points)
	weekly_log.tries += 1
	weekly_log.won = weekly_log.won or won
	var reward := 0
	if won and not weekly_log.paid:
		weekly_log.paid = true
		reward = DailyRun.WEEK_REWARD
		scrap += reward
	return {"record": record, "best": weekly_log.best, "reward": reward}


## Result of one run of the mission of the day. The reward comes once a day.
func record_daily(day: String, points: int, won: bool, lasted: bool) -> Dictionary:
	if daily_log.day != day:
		daily_log = {"day": day, "best": 0, "tries": 0, "won": false, "paid": false}
	var record: bool = points > daily_log.best
	daily_log.best = maxi(daily_log.best, points)
	daily_log.tries += 1
	daily_log.won = daily_log.won or won
	var reward := 0
	if (won or lasted) and not daily_log.paid:
		daily_log.paid = true
		reward = DailyRun.REWARD
		scrap += reward
	return {"record": record, "best": daily_log.best, "reward": reward}


func body() -> String:
	return worn if not worn.is_empty() else selected_chassis


func outfit(pilot := "") -> String:
	var id := str(outfits.get(pilot if not pilot.is_empty() else selected_pilot, "standard"))
	return id if is_livery_unlocked(id) else "standard"


func pilot_level(id: String) -> int:
	return 0 if on_loan() else int(pilot_levels.get(id, 0))


func pilot_cost(id: String) -> int:
	return _step_cost(PILOT_UPGRADES[id], pilot_level(id))


func can_train(id: String) -> bool:
	return PILOT_UPGRADES.has(id) and pilot_level(id) < step_limit(id) and scrap >= pilot_cost(id)


func train(id: String) -> bool:
	if not can_train(id):
		return false
	_pay(id, pilot_cost(id), pilot_level(id) + 1)
	pilot_levels[id] = pilot_level(id) + 1
	return true


static func _step_cost(cfg: Dictionary, owned: int) -> int:
	var costs: Array = cfg["costs"]
	return int(costs[mini(owned, costs.size() - 1)])


func _pay(id: String, price: int, step: int) -> void:
	scrap -= price
	paid[id] = int(paid.get(id, 0)) + price
	reached[id] = maxi(int(reached.get(id, 0)), step)


## Has the player won on this level of Difficulty or on a harder one?
func has_won(on: int) -> bool:
	for i in range(on, Difficulty.LEVELS.size()):
		if int(stats["wins_%d" % i]) > 0:
			return true
	return false


## How far an upgrade can be bought right now.
func step_limit(id: String) -> int:
	var top := int((PILOT_UPGRADES[id] if PILOT_UPGRADES.has(id) else upgrade_info(id))["max_level"])
	var limit := top - GATES.size()
	for on: int in GATES:
		if has_won(on):
			limit += 1
	return clampi(maxi(limit, int(reached.get(id, 0))), 0, top)


## Level of Difficulty that has to be won for the next step, -1 if none is in the way.
func gate_of(id: String) -> int:
	var owned := pilot_level(id) if PILOT_UPGRADES.has(id) else level(id)
	var top := int((PILOT_UPGRADES[id] if PILOT_UPGRADES.has(id) else upgrade_info(id))["max_level"])
	if owned >= top or owned < step_limit(id):
		return -1
	return GATES[clampi(owned - (top - GATES.size()), 0, GATES.size() - 1)]


## Paint for the mech and the matching outfit are won together.
func is_livery_unlocked(id: String) -> bool:
	return not UnlockCatalog.LIVERIES.has(id) or UnlockCatalog.LIVERIES[id] in unlocked_goals


func is_chassis_unlocked(id: String) -> bool:
	match id:
		"vanguard":
			return "chassis_vanguard" in unlocked_goals
		"bastion_mech":
			return "chassis_bastion" in unlocked_goals
		"assault":
			return base_stage >= 2
		"artillery":
			return base_stage >= 3
		_:
			return true


func is_arena_unlocked(id: String) -> bool:
	return not UnlockCatalog.GOALS.has("arena_" + id) or "arena_" + id in unlocked_goals


## What a run brought after its victory was already recorded.
func record_more(run_kills: int, bosses: int, evo_count: int) -> Array[String]:
	stats["total_kills"] = int(stats.get("total_kills", 0)) + maxi(0, run_kills)
	stats["bosses_defeated"] = int(stats.get("bosses_defeated", 0)) + maxi(0, bosses)
	stats["evolutions_unlocked"] = int(stats.get("evolutions_unlocked", 0)) + maxi(0, evo_count)
	return _reward_goals()


## Permanent bonus from reached goals and from the base.
func perk(key: String) -> float:
	return 0.0 if on_loan() else _own_perk(key)


func _own_perk(key: String) -> float:
	var out := UnlockCatalog.perk(key, unlocked_goals)
	for i in range(1, base_stage + 1):
		out += float(BASE[i].perk.get(key, 0.0))
	return out


func can_extend_base() -> bool:
	return base_stage < BASE_MAX and scrap >= BASE[base_stage + 1].cost and int(stats["bosses_defeated"]) >= BASE[base_stage + 1].bosses


func extend_base() -> bool:
	if not can_extend_base():
		return false
	base_stage += 1
	scrap -= BASE[base_stage].cost
	return true


## Short form for the button of a locked mech, with how far the player is.
func unlock_progress(id: String) -> String:
	match id:
		"vanguard":
			return "%d/50 ABSCHÜSSE" % mini(50, int(stats["total_kills"]))
		"bastion_mech":
			return "1 EVOLUTION"
		"assault":
			return "BASIS STUFE 2"
		"artillery":
			return "BASIS STUFE 3"
	return ""


## How a locked mech is won.
static func unlock_hint(id: String) -> String:
	match id:
		"vanguard":
			return "50 Abschüsse"
		"bastion_mech":
			return "1 Waffen-Evolution"
		"assault":
			return "Basis Stufe 2"
		"artillery":
			return "Basis Stufe 3"
	return ""


func rank_of(chassis: String) -> int:
	return int(ranks.get(chassis, 0))


## Returns how many ranks the mech really gained.
func raise_rank(steps: int) -> int:
	# The machine of the mission of the day is only borrowed.
	if on_loan():
		return 0
	var before := rank
	rank = mini(MAX_RANK, rank + maxi(0, steps))
	return rank - before


func record_best(id: String, value: int) -> void:
	stats[id] = maxi(int(stats.get(id, 0)), value)


func toggle_mutation(id: String) -> void:
	if id in mutations:
		mutations.erase(id)
	elif id in Mutations.IDS and mutations.size() < Mutations.MAX_ACTIVE:
		mutations.append(id)


func record_run(run_kills: int, won: bool, evo_count: int) -> Array[String]:
	stats["total_kills"] = int(stats.get("total_kills", 0)) + maxi(0, run_kills)
	stats["runs_completed"] = int(stats.get("runs_completed", 0)) + 1
	if won:
		stats["bosses_defeated"] = int(stats.get("bosses_defeated", 0)) + 1
		stats["wins_%d" % difficulty] += 1
	stats["evolutions_unlocked"] = int(stats.get("evolutions_unlocked", 0)) + maxi(0, evo_count)
	return _reward_goals()


func _reward_goals() -> Array[String]:
	var newly := UnlockCatalog.evaluate(stats, unlocked_goals)
	if "evo_master" in newly:
		scrap += 25
	if "boss_slayer" in newly:
		scrap += 50
	return newly


func level(id: String) -> int:
	return 0 if on_loan() else int(levels.get(id, 0))


static func upgrade_info(id: String) -> Dictionary:
	return UPGRADES.get(id, LAB.get(id, {}))


func cost(id: String) -> int:
	var cfg := upgrade_info(id)
	if cfg.is_empty():
		return 0
	return _step_cost(cfg, level(id))


func can_buy(id: String) -> bool:
	var cfg := upgrade_info(id)
	if cfg.is_empty():
		return false
	return level(id) < step_limit(id) and scrap >= cost(id)


func buy(id: String) -> bool:
	if not can_buy(id):
		return false
	_pay(id, cost(id), level(id) + 1)
	levels[id] = level(id) + 1
	return true


func reset_upgrades(ids := UPGRADE_IDS) -> int:
	var refunded := 0
	for id: String in ids:
		refunded += _refund(id)
		levels[id] = 0
	return refunded


func reset_training() -> int:
	var refunded := 0
	for id: String in PILOT_UPGRADE_IDS:
		refunded += _refund(id)
		pilot_levels[id] = 0
	return refunded


func _refund(id: String) -> int:
	var back := int(paid.get(id, 0))
	paid[id] = 0
	scrap += back
	return back


func add_run_scrap(base_scrap: int) -> int:
	var gained := scrap_worth(base_scrap)
	scrap += gained
	return gained


## What collected scrap brings with all bonuses.
func scrap_worth(base_scrap: int) -> int:
	return int(round(float(maxi(0, base_scrap)) * scrap_multiplier()))


## What the body of the moment brings on top of its own hull.
func body_bonus() -> float:
	if worn == "pilot":
		return pilot_level("suit") * 12.0 + float(PilotCatalog.get_def(selected_pilot).hp) + perk("hull") * 0.5
	return max_hp_bonus()


func max_hp_bonus() -> float:
	return float(level("hull")) * 15.0 + rank * RANK_HULL + perk("hull") + part_sum("hull")


func damage_multiplier() -> float:
	var own := pilot_level("aim") * 0.08 if worn == "pilot" else 0.0
	return (1.0 + float(level("damage")) * 0.08 + rank * RANK_DAMAGE + perk("damage") + own) * ChassisCatalog.factor(body(), "damage") * Mutations.factor(mutations, "damage") * (1.0 + boost)


func speed_multiplier() -> float:
	return 1.0 + float(level("speed")) * 0.06 + perk("speed") + part_sum("speed") + (float(PilotCatalog.get_def(selected_pilot).speed) if worn == "pilot" else 0.0)


func scrap_multiplier() -> float:
	return 1.0 + float(levels.get("scrap", 0)) * 0.20 + _own_perk("scrap") + Mutations.scrap_bonus(mutations) + Difficulty.LEVELS[difficulty].scrap


func xp_bonus() -> float:
	return level("analysis") * 0.05


func magnet_bonus() -> float:
	return float(level("magnet")) * 15.0


func save(path: String = PROGRESS_PATH) -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "scrap", scrap)
	cfg.set_value("progress", "nickname", nickname)
	cfg.set_value("progress", "unfinished", unfinished)
	cfg.set_value("progress", "base", base_stage)
	cfg.set_value("progress", "difficulty", _own("difficulty", difficulty))
	cfg.set_value("progress", "chassis", _own("chassis", selected_chassis))
	cfg.set_value("progress", "arena", _own("arena", selected_arena))
	cfg.set_value("progress", "pilot", _own("pilot", selected_pilot))
	cfg.set_value("progress", "mode", selected_mode)
	cfg.set_value("campaign", "done", campaign_done)
	for id: String in mastery:
		cfg.set_value("mastery", id, int(mastery[id]))
	for id: String in weapon_paint:
		cfg.set_value("weapon_paint", id, int(weapon_paint[id]))
	for key: String in weekly_log:
		cfg.set_value("weekly", key, weekly_log[key])
	cfg.set_value("parts", "owned", parts)
	for slot: String in MechParts.SLOTS:
		cfg.set_value("parts", slot, str(fitted.get(slot, "")))
	for id: String in PilotCatalog.IDS:
		cfg.set_value("outfits", id, str(outfits.get(id, "standard")))
	for id: String in PILOT_UPGRADE_IDS:
		cfg.set_value("training", id, int(pilot_levels.get(id, 0)))
	cfg.set_value("progress", "city_known", true)
	cfg.set_value("progress", "unlocked", unlocked_goals)
	cfg.set_value("progress", "mutations", _own("mutations", mutations))
	cfg.set_value("progress", "tips", tips)
	cfg.set_value("progress", "finds", finds)
	for key: String in daily_log:
		cfg.set_value("daily", key, daily_log[key])
	for id: String in ChassisCatalog.CHASSIS_IDS:
		cfg.set_value("ranks", id, rank_of(id))
	for k: String in stats:
		cfg.set_value("stats", k, int(stats[k]))
	for id: String in UPGRADE_IDS + LAB_IDS:
		cfg.set_value("upgrades", id, int(levels.get(id, 0)))
	for id: String in UPGRADE_IDS + LAB_IDS + PILOT_UPGRADE_IDS:
		cfg.set_value("paid", id, int(paid.get(id, 0)))
		cfg.set_value("reached", id, int(reached.get(id, 0)))
	cfg.save(path)


func load_from(path: String = PROGRESS_PATH) -> void:
	var cfg := ConfigFile.new()
	if cfg.load(path) != OK:
		return
	nickname = str(cfg.get_value("progress", "nickname", "")).strip_escapes().strip_edges().substr(0, 16)
	rescued = maxi(0, int(cfg.get_value("progress", "unfinished", 0)))
	unfinished = 0
	scrap = maxi(0, int(cfg.get_value("progress", "scrap", 0))) + rescued
	base_stage = clampi(int(cfg.get_value("progress", "base", 1)), 1, BASE_MAX)
	difficulty = clampi(int(cfg.get_value("progress", "difficulty", 0)), 0, Difficulty.LEVELS.size() - 1)
	var loaded_chassis := str(cfg.get_value("progress", "chassis", "colossus"))
	selected_chassis = loaded_chassis if loaded_chassis in ChassisCatalog.CHASSIS_IDS else "colossus"
	var loaded_arena := str(cfg.get_value("progress", "arena", "ruins"))
	# Saves from before the ruined city start there once; after that the choice counts.
	if not cfg.has_section_key("progress", "city_known"):
		loaded_arena = "ruins"
	selected_arena = loaded_arena if loaded_arena in ArenaCatalog.ARENA_IDS else "ruins"
	var loaded_mode := str(cfg.get_value("progress", "mode", ""))
	selected_mode = loaded_mode if loaded_mode in RunMode.IDS else ""
	mastery.clear()
	weapon_paint.clear()
	for id: String in WeaponMastery.WEAPONS:
		if cfg.has_section_key("mastery", id):
			mastery[id] = maxf(0.0, float(cfg.get_value("mastery", id, 0)))
		if cfg.has_section_key("weapon_paint", id):
			weapon_paint[id] = maxi(0, int(cfg.get_value("weapon_paint", id, 0)))
	weekly_log = _read_log(cfg, "weekly")
	campaign_done.clear()
	var won_missions = cfg.get_value("campaign", "done", [])
	if won_missions is Array:
		for id in won_missions:
			if Campaign.NODES.has(str(id)) and str(id) not in campaign_done:
				campaign_done.append(str(id))
	parts.clear()
	fitted.clear()
	var loaded_parts = cfg.get_value("parts", "owned", [])
	if loaded_parts is Array:
		for id in loaded_parts:
			if MechParts.DEFS.has(str(id)) and str(id) not in parts:
				parts.append(str(id))
	for slot: String in MechParts.SLOTS:
		var inside := str(cfg.get_value("parts", slot, ""))
		if inside in parts and MechParts.DEFS[inside].slot == slot:
			fitted[slot] = inside
	var loaded_pilot := str(cfg.get_value("progress", "pilot", "rex"))
	selected_pilot = loaded_pilot if loaded_pilot in PilotCatalog.IDS else "rex"
	for id: String in PilotCatalog.IDS:
		var loaded_outfit := str(cfg.get_value("outfits", id, "standard"))
		outfits[id] = loaded_outfit if loaded_outfit in PilotCatalog.OUTFITS else "standard"
	for id: String in PILOT_UPGRADE_IDS:
		pilot_levels[id] = clampi(int(cfg.get_value("training", id, 0)), 0, int(PILOT_UPGRADES[id]["max_level"]))
	var loaded_unlocks = cfg.get_value("progress", "unlocked", [])
	unlocked_goals.clear()
	if loaded_unlocks is Array:
		for g in loaded_unlocks:
			unlocked_goals.append(str(g))
	var loaded_mutations = cfg.get_value("progress", "mutations", [])
	mutations.clear()
	if loaded_mutations is Array:
		for id in loaded_mutations:
			if str(id) not in mutations:
				toggle_mutation(str(id))
	for k: String in stats.keys():
		stats[k] = maxi(0, int(cfg.get_value("stats", k, 0)))
	# Whoever has played a while before there were explanations does not need the first ones.
	tips.clear()
	var loaded_tips = cfg.get_value("progress", "tips", Tips.BASICS if stats["runs_completed"] >= 3 else [])
	if loaded_tips is Array:
		for id in loaded_tips:
			if str(id) in Tips.IDS and str(id) not in tips:
				tips.append(str(id))
	finds.clear()
	var loaded_finds = cfg.get_value("progress", "finds", [])
	if loaded_finds is Array:
		for id in loaded_finds:
			if str(id) in Prototypes.IDS and str(id) not in finds:
				finds.append(str(id))
	daily_log = _read_log(cfg, "daily")
	# Saves from before the ranks start with credit for the runs already played.
	ranks.clear()
	for id: String in ChassisCatalog.CHASSIS_IDS:
		var credit := mini(10, stats["runs_completed"]) if id == selected_chassis and not cfg.has_section("ranks") else 0
		ranks[id] = clampi(int(cfg.get_value("ranks", id, credit)), 0, MAX_RANK)
	for id: String in UPGRADE_IDS + LAB_IDS:
		var max_lv := int(upgrade_info(id)["max_level"])
		levels[id] = clampi(int(cfg.get_value("upgrades", id, 0)), 0, max_lv)
	for id: String in UPGRADE_IDS + LAB_IDS + PILOT_UPGRADE_IDS:
		var owned := pilot_level(id) if PILOT_UPGRADES.has(id) else level(id)
		# Saves from before the steps cost more: everything stays, and counts for what it cost then.
		var first: int = OLD_COSTS[id][0]
		var more: int = OLD_COSTS[id][1]
		paid[id] = maxi(0, int(cfg.get_value("paid", id, owned * first + owned * (owned - 1) / 2 * more)))
		reached[id] = maxi(owned, int(cfg.get_value("reached", id, owned)))
