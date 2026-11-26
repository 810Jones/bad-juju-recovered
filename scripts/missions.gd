class_name Missions


const Progression = preload("res://scripts/progression.gd")



const FIRST_DAY: = 3


const ZONES: = ["suburb_a", "base"]
const ZONE_NAMES: = {"suburb_a": "the west suburbs", "base": "the camp"}
const HOLD_SECONDS: = 90.0
const HOLD_RADIUS: = 10.0

const HOLD_GRACE: = 5.0


const PARTS_DAY: = 6


static func available(day: int) -> bool:
	return day >= FIRST_DAY




static func generate(day: int, rng: RandomNumberGenerator, pay_mult: = 1.0, unlocked: Array = []) -> Array:
	var zones: = ZONES.duplicate()
	var out: = []
	for type in ["clear", "hold"]:
		var zone: String = zones.pop_at(rng.randi() % zones.size())
		var m: = {"type": type, "zone": zone, "day": day}
		if type == "clear":
			m.count = mini(32, 8 + 2 * day)
			m.payout = roundi(Progression.mission_pay(day, type) * pay_mult)
		else:
			m.payout = roundi(Progression.mission_pay(day, type) * pay_mult)
		if day >= PARTS_DAY:
			m.parts = {"coil": 1} if type == "hold" else {"circuit_board": 1}
		m.xp = Progression.mission_xp(day, type)
		out.append(m)


	var region: = first_job_region(unlocked)
	if region != "":
		out.append(_make_retrieve(day, rng, pay_mult, region))
		out.append(_make_search(day, rng, pay_mult, region))
	return out


static func first_job_region(unlocked: Array) -> String:
	for name in ["village", "swamp", "town", "mall", "bowling", "aquarium"]:
		if unlocked.has(name):
			return name
	return ""


static func _pay(day: int, typ: String, pay_mult: float) -> Dictionary:

	return {
		"payout": roundi(Progression.mission_pay(day, typ) * pay_mult), 
		"xp": Progression.mission_xp(day, typ), 
	}


static func _region_point(region: String, rng: RandomNumberGenerator, which: String) -> Vector3:

	var doors: Array[Vector3] = []
	for site in EnvLayout.SITES:
		var rec: Dictionary = EnvLayout.SITES[site]
		if str(rec.get("region", "")) == region and rec.has("door"):
			doors.append(rec.door)
	if not doors.is_empty():
		var i: = 0 if which == "retrieve" else mini(doors.size() - 1, 1)
		if rng:
			i = rng.randi() % doors.size()
		return doors[i]
	var r: Rect2 = Expansions.REGIONS.get(region, Rect2())
	return Vector3(r.get_center().x, 0, r.get_center().y)


static func _make_retrieve(day: int, rng: RandomNumberGenerator, pay_mult: float, region: String) -> Dictionary:
	var pay: = _pay(day, "retrieve", pay_mult)
	var at: = _region_point(region, rng, "retrieve")
	var drop: Vector3 = MapLayout.ZONES.base.center
	return {
		"type": "retrieve", "zone": "base", "region": region, "day": day, 
		"payout": pay.payout, "xp": pay.xp, 
		"at": [at.x, at.z], "drop": [drop.x, drop.z], "holding": false, 
	}


static func _make_search(day: int, rng: RandomNumberGenerator, pay_mult: float, region: String) -> Dictionary:
	var pay: = _pay(day, "search", pay_mult)
	var at: = _region_point(region, rng, "search")
	return {
		"type": "search", "zone": "base", "region": region, "day": day, 
		"payout": pay.payout, "xp": pay.xp, 
		"at": [at.x, at.z], "searched": false, 
	}


static func job_center(m: Dictionary, key: = "at") -> Vector3:
	if m.has(key) and typeof(m[key]) == TYPE_ARRAY and m[key].size() >= 2:
		return Vector3(float(m[key][0]), 0, float(m[key][1]))
	var zone: = str(m.get("zone", ""))
	if MapLayout.ZONES.has(zone):
		return MapLayout.ZONES[zone].center
	return Vector3.ZERO


static func in_range(m: Dictionary, pos: Vector3, key: = "at", radius: = 4.0) -> bool:
	return pos.distance_to(job_center(m, key)) <= radius


static func pickup_retrieve(m: Dictionary, pos: Vector3) -> bool:
	if str(m.get("type", "")) != "retrieve" or bool(m.get("holding", false)):
		return false
	if not in_range(m, pos, "at", 4.0):
		return false
	m.holding = true
	return true


static func deliver_retrieve(m: Dictionary, pos: Vector3) -> bool:
	return str(m.get("type", "")) == "retrieve" and bool(m.get("holding", false)) and in_range(m, pos, "drop", 5.0)


static func finish_search(m: Dictionary, pos: Vector3) -> bool:
	if str(m.get("type", "")) != "search" or bool(m.get("searched", false)):
		return false
	if not in_range(m, pos, "at", 4.0):
		return false
	m.searched = true
	return true



static func reward_text(m: Dictionary) -> String:
	var s: = "$%d" % int(m.payout)
	var parts: Dictionary = m.get("parts", {})
	for id in parts:
		s += " + %s" % LootTable.ITEMS[id].name.to_lower()
	return s


static func title(m: Dictionary) -> String:
	if m.get("owner", false):
		return "The gun store job: clear %s" % ZONE_NAMES[m.zone]
	if m.type == "clear":
		return "Clear %s" % ZONE_NAMES[m.zone]
	if m.type == "retrieve":
		return "Retrieve a marked bag from %s" % _region_title(m)
	if m.type == "search":
		return "Search a marked site in %s" % _region_title(m)
	return "Hold %s for %d seconds" % [ZONE_NAMES[m.zone], int(HOLD_SECONDS)]


static func detail(m: Dictionary) -> String:
	if m.type == "clear":
		return "%d zombies have holed up there. Kill every one." % m.count
	if m.type == "retrieve":
		return "Pick up the marked bag and bring it back to camp."
	if m.type == "search":
		return "Search the marked site or storefront, then report back."
	return "Stand your ground inside the circle while they come for you. Night only."


static func _region_title(m: Dictionary) -> String:
	var r: = str(m.get("region", ""))
	return str(Expansions.TITLES.get(r, r if r != "" else "the region")).to_lower()
