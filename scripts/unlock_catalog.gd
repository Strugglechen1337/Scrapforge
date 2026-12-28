extends RefCounted
class_name UnlockCatalog

const GOAL_IDS := [
	"chassis_vanguard",
	"arena_rainyard",
	"arena_base",
	"arena_graveyard",
	"arena_icewaste",
	"arena_reactor",
	"arena_factory",
	"chassis_bastion",
	"evo_master",
	"boss_slayer",
	"combo",
	"stomper",
	"mutant",
	"wreck_rider",
	"survivor",
	"livery_desert",
	"livery_hazard",
	"livery_arctic",
	"livery_blackops",
]
## Goal that brings each paint and the outfit that goes with it.
const LIVERIES := {"desert": "livery_desert", "hazard": "livery_hazard", "arctic": "livery_arctic", "blackops": "livery_blackops"}

const GOALS := {
	"chassis_vanguard": {
		"title": "STURM-FREIGABE",
		"desc": "Erreiche insgesamt 50 Abschüsse.",
		"reward": "Schaltet Mech SCOUT MK-I frei",
		"stat": "total_kills",
		"target": 50,
		"perk": {"speed": 0.04},
		"perk_text": "+4 % Tempo",
	},
	"arena_rainyard": {
		"title": "AUSSENEINSATZ",
		"desc": "Schließe 1 Einsatz ab (Sieg oder Niederlage).",
		"reward": "Schaltet Arena VERLADEHOF (Regen) frei",
		"stat": "runs_completed",
		"target": 1,
		"perk": {"hull": 10.0},
		"perk_text": "+10 Hülle",
	},
	"arena_base": {
		"title": "MARSCHBEFEHL",
		"desc": "Schließe 3 Einsätze ab.",
		"reward": "Schaltet Arena MILITÄRBASIS frei",
		"stat": "runs_completed",
		"target": 3,
		"perk": {"hull": 5.0},
		"perk_text": "+5 Hülle",
	},
	"arena_graveyard": {
		"title": "GRABRÄUBER",
		"desc": "Erreiche insgesamt 1.500 Abschüsse.",
		"reward": "Schaltet Arena MECH-FRIEDHOF frei",
		"stat": "total_kills",
		"target": 1500,
		"perk": {"scrap": 0.05},
		"perk_text": "+5 % Schrott",
	},
	"arena_icewaste": {
		"title": "KALTSTART",
		"desc": "Besiege insgesamt 2 Bosse.",
		"reward": "Schaltet Arena EISWÜSTE frei",
		"stat": "bosses_defeated",
		"target": 2,
		"perk": {"speed": 0.02},
		"perk_text": "+2 % Tempo",
	},
	"arena_reactor": {
		"title": "KERNSCHMELZE",
		"desc": "Besiege insgesamt 4 Bosse.",
		"reward": "Schaltet Arena ATOMKRAFTWERK frei",
		"stat": "bosses_defeated",
		"target": 4,
		"perk": {"damage": 0.02},
		"perk_text": "+2 % Schaden",
	},
	"arena_factory": {
		"title": "TIEFENBOHRUNG",
		"desc": "Besiege insgesamt 6 Bosse.",
		"reward": "Schaltet Arena UNTERGRUND-FABRIK frei",
		"stat": "bosses_defeated",
		"target": 6,
		"perk": {"damage": 0.03},
		"perk_text": "+3 % Schaden",
	},
	"chassis_bastion": {
		"title": "BELAGERUNGS-KERN",
		"desc": "Schalte mindestens 1 Waffen-Evolution frei.",
		"reward": "Schaltet Mech JUGGERNAUT MK-IV frei",
		"stat": "evolutions_unlocked",
		"target": 1,
		"perk": {"damage": 0.04},
		"perk_text": "+4 % Schaden",
	},
	"evo_master": {
		"title": "WAFFENSCHMIED",
		"desc": "Erreiche 3 Waffen-Evolutionen insgesamt.",
		"reward": "+25 Bonus-Schrott",
		"stat": "evolutions_unlocked",
		"target": 3,
		"perk": {"rerolls": 1},
		"perk_text": "+1 Neuwurf pro Einsatz",
	},
	"boss_slayer": {
		"title": "KOLOSS-BEZWINGER",
		"desc": "Besiege 1 Boss-Gegner.",
		"reward": "+50 Bonus-Schrott",
		"stat": "bosses_defeated",
		"target": 1,
		"perk": {"damage": 0.05},
		"perk_text": "+5 % Schaden",
	},
	"combo": {
		"title": "KETTENREAKTION",
		"desc": "Erreiche eine Kombo von 250.",
		"reward": "",
		"stat": "best_combo",
		"target": 250,
		"perk": {"overheat": 1.5},
		"perk_text": "Überhitzung hält 1,5 s länger",
	},
	"stomper": {
		"title": "SCHROTTPRESSE",
		"desc": "Erreiche insgesamt 5.000 Abschüsse.",
		"reward": "",
		"stat": "total_kills",
		"target": 5000,
		"perk": {"stomp": 0.25},
		"perk_text": "+25 % Stampf-Schaden",
	},
	"mutant": {
		"title": "MUTANT",
		"desc": "Gewinne einen Einsatz mit mindestens einer Mutation.",
		"reward": "",
		"stat": "mutation_wins",
		"target": 1,
		"perk": {"scrap": 0.10},
		"perk_text": "+10 % Schrott",
	},
	"wreck_rider": {
		"title": "KOLOSS-PILOT",
		"desc": "Übernimm 3 Boss-Wracks.",
		"reward": "",
		"stat": "wrecks",
		"target": 3,
		"perk": {"ride": 5.0},
		"perk_text": "Boss-Wracks halten 5 s länger",
	},
	"survivor": {
		"title": "DAUERLÄUFER",
		"desc": "Halte 3 Minuten im Endloskampf durch.",
		"reward": "",
		"stat": "best_endless",
		"target": 180,
		"perk": {"hull": 15.0},
		"perk_text": "+15 Hülle",
	},
	"livery_desert": {
		"title": "WÜSTENFUCHS",
		"desc": "Erreiche insgesamt 1.000 Abschüsse.",
		"reward": "Lackierung und Outfit WÜSTE",
		"stat": "total_kills",
		"target": 1000,
		"perk": {"scrap": 0.05},
		"perk_text": "+5 % Schrott",
	},
	"livery_hazard": {
		"title": "NOTAUSSTIEG",
		"desc": "Rette dich 3-mal aus deinem brennenden Mech.",
		"reward": "Lackierung und Outfit GEFAHRGUT",
		"stat": "ejections",
		"target": 3,
		"perk": {"hull": 5.0},
		"perk_text": "+5 Hülle",
	},
	"livery_arctic": {
		"title": "SCHROTTSAMMLER",
		"desc": "Übernimm 5 Fundstücke auf der Karte.",
		"reward": "Lackierung und Outfit ARKTIS",
		"stat": "hulls",
		"target": 5,
		"perk": {"scrap": 0.05},
		"perk_text": "+5 % Schrott",
	},
	"livery_blackops": {
		"title": "LEGENDE",
		"desc": "Übernimm einen legendären Mech.",
		"reward": "Lackierung und Outfit BLACK OPS",
		"stat": "legends",
		"target": 1,
		"perk": {"damage": 0.03},
		"perk_text": "+3 % Schaden",
	},
}


static func is_goal_met(goal_id: String, stats: Dictionary) -> bool:
	var cfg: Dictionary = GOALS.get(goal_id, {})
	if cfg.is_empty():
		return false
	return int(stats.get(cfg["stat"], 0)) >= int(cfg["target"])


static func evaluate(stats: Dictionary, unlocked: Array[String]) -> Array[String]:
	var newly_unlocked: Array[String] = []
	for gid: String in GOAL_IDS:
		if gid not in unlocked and is_goal_met(gid, stats):
			unlocked.append(gid)
			newly_unlocked.append(gid)
	return newly_unlocked


## Sum of one permanent bonus over all reached goals.
static func perk(key: String, unlocked: Array[String]) -> float:
	var out := 0.0
	for gid: String in unlocked:
		out += float(GOALS.get(gid, {}).get("perk", {}).get(key, 0.0))
	return out
