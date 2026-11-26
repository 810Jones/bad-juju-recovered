class_name DeathBag




const CARRIED: = ["pistol_owned", "ammo_clip", "ammo_reserve", "guns", "clips", "ammo", "upgrades", 
	"grenades", "molotovs", "smoke_bombs", "attachments", "armor", "food", "medicine", "items", "melee_owned", "melee", "gun"]

const HARD_LIFETIME: = 300.0


static func empty_inventory() -> Dictionary:
	return {
		"pistol_owned": false, "ammo_clip": 0, "ammo_reserve": 0, "guns": [], "clips": {}, "ammo": {}, 
		"upgrades": {}, "grenades": 0, "molotovs": 0, "smoke_bombs": 0, "attachments": {}, "armor": 0.0, "food": 0, "medicine": 0, "items": {}, 
		"melee_owned": ["bat"], "melee": "bat", "gun": "pistol", 
	}



static func pack(run: Dictionary) -> Dictionary:
	var bag: = {}

	var defaults: = empty_inventory()
	for k in CARRIED:
		bag[k] = run.get(k, defaults[k])
	var fresh: = empty_inventory()
	for k in fresh:
		run[k] = fresh[k]
	run.weapon = "melee"
	run.reloading = 0.0
	return bag



static func unpack(bag: Dictionary, run: Dictionary) -> void :
	run.pistol_owned = run.get("pistol_owned", false) or bool(bag.get("pistol_owned", false))
	for k in ["ammo_clip", "ammo_reserve", "grenades", "molotovs", "smoke_bombs", "food", "medicine"]:
		run[k] = int(run.get(k, 0)) + int(bag.get(k, 0))
	var atts: Dictionary = run.get("attachments", {}) if typeof(run.get("attachments", null)) == TYPE_DICTIONARY else {}
	var bag_atts: Variant = bag.get("attachments", {})
	if typeof(bag_atts) == TYPE_DICTIONARY:
		for a in bag_atts:
			atts[a] = bool(atts.get(a, false)) or bool(bag_atts[a])
	run.attachments = atts
	run.armor = maxf(float(run.get("armor", 0.0)), float(bag.get("armor", 0.0)))
	for g in bag.get("guns", []):
		if not run.guns.has(g):
			run.guns.append(g)
	for k in ["clips", "ammo", "upgrades", "items"]:
		var mine: Dictionary = run.get(k, {})
		var theirs: Dictionary = bag.get(k, {})
		for key in theirs:
			mine[key] = maxi(int(mine.get(key, 0)), int(theirs[key])) if k == "upgrades" else int(mine.get(key, 0)) + int(theirs[key])
		run[k] = mine
	for m in bag.get("melee_owned", []):
		if not run.melee_owned.has(m):
			run.melee_owned.append(m)
	run.melee = str(bag.get("melee", run.melee))
	run.gun = str(bag.get("gun", run.get("gun", "pistol")))


static func is_empty_bag(bag: Dictionary) -> bool:
	if bag.get("pistol_owned", false) or not bag.get("guns", []).is_empty() or float(bag.get("armor", 0.0)) > 0:
		return false
	for k in ["ammo_reserve", "grenades", "molotovs", "smoke_bombs", "food", "medicine"]:
		if int(bag.get(k, 0)) > 0:
			return false
	var bag_atts: Variant = bag.get("attachments", {})
	if typeof(bag_atts) == TYPE_DICTIONARY and bag_atts.values().has(true):
		return false
	for k in ["ammo", "upgrades", "items"]:
		for v in bag.get(k, {}).values():
			if int(v) > 0:
				return false
	return bag.get("melee_owned", ["bat"]).size() <= 1



static func merge(older: Dictionary, newer: Dictionary) -> Dictionary:
	var out: = newer.duplicate(true)
	unpack(older, out)
	return out
