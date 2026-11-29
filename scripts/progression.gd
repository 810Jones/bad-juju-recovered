extends RefCounted

const TARGET: = 1000000
const STAGES: = ["Find your footing", "Equip for the siege", "Clear the streets", "Secure the town"]

static func stage(day: int) -> String:
	return STAGES[clampi((day - 1) / 8, 0, 3)]


# Title-slot text: a given (accepted) mission replaces the stage name.
# Ungiven jobs and later stage teasers stay off this slot once a mission is in hand.
static func headline(run: Dictionary) -> String:
	var mission = run.get("mission", {})
	if typeof(mission) == TYPE_DICTIONARY and not mission.is_empty():
		return Missions.title(mission)
	return stage(int(run.get("day", 1)))

static func mission_pay(day: int, kind: String) -> int:
	var base: = 120 + 80 * maxi(1, day) * maxi(1, day)
	return roundi(base * (1.35 if kind == "hold" else 1.0))



static func mission_xp(day: int, kind: String) -> int:
	return maxi(1, roundi(float(mission_pay(day, kind)) * LoopTuning.JOB_XP_PAYOUT_FRAC))


static func mission_xp_for(m: Dictionary) -> int:
	if m.has("xp"):
		return int(m.xp)
	return mission_xp(int(m.get("day", 1)), str(m.get("type", "clear")))

static func kill_pay(kind: String, day: int) -> int:
	return int({"walker": 5, "runner": 9, "spitter": 16, "brute": 40, "boss": 800, "rat": 1, "bird": 1}.get(kind, 5)) * (1 + maxi(0, day - 1) / 8)

static func money(amount: int) -> String:
	var digits: = str(maxi(0, amount))
	var result: = ""
	for i in digits.length():
		if i > 0 and (digits.length() - i) % 3 == 0:
			result += ","
		result += digits[i]
	return "$" + result

static func goal_text(cash: int) -> String:
	if cash >= TARGET:
		return "Town fund reached · " + money(cash)
	return "%s / $1,000,000" % money(cash)
