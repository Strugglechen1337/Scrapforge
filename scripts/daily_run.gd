class_name DailyRun
extends RefCounted
## The mission of the day: machine, pilot, ground, weapons, rules and boss follow from the date alone, so
## everybody plays the same one without any server. Upgrades from the hangar do not count, so the points can
## be compared. The result goes to the clipboard as a few lines of text.

const DIFFICULTY := 0
const WEAPON_LEVEL := 2
## Paid once a day for a run that lasted.
const REWARD := 150
const LASTED := 60.0
## The mission of the week has one more rule and pays for a victory.
const WEEK_REWARD := 600
const WEEK_RULES := 3
const PER_KILL := 10
const PER_SECOND := 5
const PER_BOSS := 2000
const PER_COMBO := 5
## A boss that falls before this many seconds are over pays for every second.
const FAST := 600.0
const PER_SAVED := 10
const COPIED := "ERGEBNIS KOPIERT"


## The day everybody shares, as 2026-12-31. It changes at midnight in Greenwich.
static func today() -> String:
	return Time.get_date_string_from_system(true)


## The Monday the running week began with, as 2026-12-28.
static func this_week() -> String:
	var day := int(Time.get_unix_time_from_system() / 86400.0)
	# The first of January 1970 was a Thursday.
	return Time.get_date_string_from_unix_time((day - (day + 3) % 7) * 86400)


static func week_mission(monday: String) -> Dictionary:
	var out := mission(monday, "week ")
	out["week"] = true
	return out


static func written(day: String) -> String:
	var parts := day.split("-")
	return "%s.%s.%s" % [parts[2], parts[1], parts[0]] if parts.size() == 3 else day


static func mission(day: String, what := "") -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = ("scrapforge " + what + day).hash()
	# The first throws of neighbouring seeds look alike.
	for i in 8:
		rng.randi()
	var pick := func(from: Array): return from[rng.randi() % from.size()]
	var out := {"day": day, "seed": rng.randi()}
	out["arena"] = pick.call(ArenaCatalog.ARENA_IDS)
	out["chassis"] = pick.call(ChassisCatalog.CHASSIS_IDS)
	out["pilot"] = pick.call(PilotCatalog.IDS)
	out["boss"] = pick.call(ArenaCatalog.bosses(out.arena))
	out["combo"] = pick.call(WeaponCombos.IDS)
	var combo: Dictionary = WeaponCombos.DEFS[out.combo]
	out["weapons"] = [pick.call(combo.a), pick.call(combo.b)]
	out["mutations"] = [pick.call(Mutations.DAILY), pick.call(Mutations.IDS)]
	if what != "":
		out.mutations.append(pick.call(Mutations.IDS.filter(func(id): return id != out.mutations[1])))
	return out


## Starts today's mission. Whoever plays past midnight stays on the day the run began.
static func launch(game) -> void:
	if game.daily.is_empty():
		game.daily = mission(today())
	game.progress.borrow(game.daily)
	game.start_game()


## Back to the own machine and the own rules.
static func leave(game) -> void:
	Campaign.leave(game)
	game.progress.give_back()
	if not game.daily.is_empty():
		game.daily = {}
		game.next_boss = -1


static func equip(state: UpgradeState, daily: Dictionary) -> void:
	for id: String in daily.weapons:
		for i in WEAPON_LEVEL:
			state.upgrade(id)


## The dice for the cards. In the daily mission the same level always rolls the same.
static func card_dice(game) -> RandomNumberGenerator:
	if game.daily.is_empty():
		return game.dice
	var own := RandomNumberGenerator.new()
	own.seed = ("%d %d %d" % [game.daily.seed, game.level, game.rerolls]).hash()
	return own


static func points(kills: int, seconds: float, bosses: int, best_combo: int, won: bool) -> int:
	var saved := maxi(0, int(FAST - seconds)) if won else 0
	return kills * PER_KILL + int(seconds) * PER_SECOND + bosses * PER_BOSS + best_combo * PER_COMBO + saved * PER_SAVED


## Writes down the finished run.
static func finish(game, victory: bool) -> void:
	var score := points(game.kills, game.elapsed, game.bosses_down, game.combo.best, victory)
	var noted: Dictionary
	if game.daily.has("week"):
		noted = game.progress.record_weekly(game.daily.day, score, victory)
		if noted.reward > 0:
			var part := MechParts.draw(game.progress, game.dice, 0.0)
			if part != "":
				MechParts.take(game, part)
	else:
		noted = game.progress.record_daily(game.daily.day, score, victory, game.elapsed >= LASTED)
	game.daily_result = {
		"points": score, "won": victory, "time": int(game.elapsed), "kills": game.kills, "combo": game.combo.best,
		"best": noted.best, "record": noted.record, "reward": noted.reward, "name": game.progress.nickname,
	}


## What the player pastes into a chat: the game, the run and the nickname, if one was entered.
static func share_text(daily: Dictionary, result: Dictionary) -> String:
	var clock := "%02d:%02d" % [result.time / 60, result.time % 60]
	var who := str(result.get("name", ""))
	return ("" if who.is_empty() else who + " in ") + "SCRAPFORGE %s %s\n%s Punkte\n%s nach %s, %d Abschüsse, beste Kombo ×%d\n%s, %s, %s" % [
		"Wocheneinsatz ab" if daily.has("week") else "Tageseinsatz", written(daily.day), grouped(result.points), "Boss besiegt" if result.won else "Gefallen", clock, result.kills, result.combo,
		ArenaCatalog.get_def(daily.arena).title, ChassisCatalog.get_def(daily.chassis).title, Mutations.titles(daily.mutations),
	]


static func copy(daily: Dictionary, result: Dictionary) -> void:
	DisplayServer.clipboard_set(share_text(daily, result))


## 12345 -> 12.345
static func grouped(value: int) -> String:
	var digits := str(value)
	var out := ""
	for i in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			out += "."
		out += digits[i]
	return out
