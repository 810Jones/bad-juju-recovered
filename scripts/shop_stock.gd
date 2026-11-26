class_name ShopStock
const LoopTuning = preload("res://scripts/loop_tuning.gd")




const CATEGORIES: = ["Handguns", "Shotguns", "SMGs", "Rifles", "Melee", "Throwables", "Ammo", "Supplies", "Armor", "Gear", "Upgrades", "Sell"]
const AMMO_TYPES: = ["pistol", "shotgun", "smg", "rifle"]


const GUNS: = {
	"pistol": {"name": "Pistol", "dmg": 7, "cd": 0.75, "clip": 12, "reload": 1.4, "ammo": "pistol", "pellets": 1, "spread": 0.0, "sound": "pistol"}, 
	"revolver": {"name": "Revolver", "dmg": LoopTuning.REVOLVER_DMG, "cd": LoopTuning.REVOLVER_CD, "clip": 6, "reload": 2.0, "ammo": "pistol", "pellets": 1, "spread": 0.0, "sound": "pistol"}, 
	"shotgun": {"name": "Pump shotgun", "dmg": 2, "cd": 0.9, "clip": 6, "reload": 2.4, "ammo": "shotgun", "pellets": 6, "spread": 0.5, "sound": "shotgun"}, 
	"smg": {"name": "SMG", "dmg": 2, "cd": 0.09, "clip": 30, "reload": 1.8, "ammo": "smg", "pellets": 1, "spread": 0.0, "sound": "auto", "auto": true}, 
	"rifle": {"name": "Assault rifle", "dmg": 4, "cd": 0.14, "clip": 30, "reload": 2.2, "ammo": "rifle", "pellets": 1, "spread": 0.0, "sound": "auto", "auto": true}, 
	"hunting_rifle": {"name": "Hunting rifle", "dmg": 12, "cd": 1.2, "clip": 5, "reload": 2.6, "ammo": "rifle", "pellets": 1, "spread": 0.0, "sound": "rifle"}, 
}
const UPGRADES: = {
	"dmg": {"name": "Damage", "max": 3, "price_mult": 0.5}, 
	"clip": {"name": "Extended mag", "max": 3, "price_mult": 0.35}, 
	"reload": {"name": "Fast reload", "max": 3, "price_mult": 0.3}, 
}
const LETHALS_ENABLED: = true
const THROWABLES: = {
	"grenade": {"fuse": 2.0, "radius": 6.0, "dmg": 14}, 
	"molotov": {"fuse": 0.0, "radius": 4.5, "dmg": 2, "burn": 6.0}, 
	"smoke_bomb": {"fuse": LoopTuning.SMOKE_FUSE, "radius": LoopTuning.SMOKE_RADIUS, "dmg": LoopTuning.SMOKE_DMG, "cloud": LoopTuning.SMOKE_DURATION}, 
}


const ITEMS: = {
	"rations": {"name": "Canned food", "category": "Supplies", "price": 18, "kind": "supply", "item": "food", "amount": 1, "desc": "Restores 35 hunger. Weight 2."}, 
	"medical_kit": {"name": "Medicine", "category": "Supplies", "price": 28, "kind": "supply", "item": "medicine", "amount": 1, "desc": "Restores 40 health. Weight 1."}, 
	"timber": {"name": "Wood bundle", "category": "Supplies", "price": 12, "kind": "supply", "item": "wood", "amount": 2, "desc": "Two wood for campfires or stakes. Weight 4."}, 
	"fuel_can": {"name": "Fuel can", "category": "Supplies", "price": 20, "kind": "supply", "item": "fuel", "amount": 1, "desc": "Refuels the radiation machine. A night burns more than one tank. Weight 3."}, 
	"metal_scrap": {"name": "Scrap metal", "category": "Supplies", "price": 10, "kind": "supply", "item": "scrap", "amount": 1, "desc": "Repair material for defenses. Weight 2."}, 
	"warm_coat": {"name": "Winter coat", "category": "Supplies", "price": 160, "kind": "supply", "item": "winter_coat", "amount": 1, "desc": "Wear from your bag. Warmth 4. Weight 4."}, 
	"pistol": {"name": "Pistol", "category": "Handguns", "price": 40, "kind": "gun", "desc": "Reliable sidearm. Twelve rounds."}, 
	"revolver": {"name": "Revolver", "category": "Handguns", "price": 90, "kind": "gun", "desc": "A harder-hitting sidearm. Better than the pistol, and it uses the same ammo."}, 
	"shotgun": {"name": "Pump shotgun", "category": "Shotguns", "price": 150, "kind": "gun", "desc": "Six pellets per shell. Clears a doorway."}, 
	"smg": {"name": "SMG", "category": "SMGs", "price": 2500, "kind": "gun", "desc": "Thirty rounds, fast. Eats ammo."}, 
	"rifle": {"name": "Assault rifle", "category": "Rifles", "price": 18000, "kind": "gun", "desc": "Hard-hitting and quick. The best all-rounder."}, 
	"hunting_rifle": {"name": "Hunting rifle", "category": "Rifles", "price": 6000, "kind": "gun", "desc": "Five rounds. Drops a brute in two shots."}, 
	"spiked_bat": {"name": "Spiked bat", "category": "Melee", "price": 30, "kind": "melee", "desc": "A bat with nails in it."}, 
	"machete": {"name": "Machete", "category": "Melee", "price": 60, "kind": "melee", "desc": "Fast swings."}, 
	"axe": {"name": "Axe", "category": "Melee", "price": 90, "kind": "melee", "desc": "Heavy and slow."}, 
	"sledgehammer": {"name": "Sledgehammer", "category": "Melee", "price": 140, "kind": "melee", "desc": "Knocks them back."}, 
	"grenade": {"name": "Grenade", "category": "Throwables", "price": 25, "kind": "throwable", "desc": "Two-second fuse. Big blast."}, 
	"molotov": {"name": "Molotov", "category": "Throwables", "price": 20, "kind": "throwable", "desc": "Leaves a patch of fire."}, 
	"ammo_pistol": {"name": "Pistol ammo", "category": "Ammo", "price": 10, "kind": "ammo", "ammo": "pistol", "amount": 24, "desc": "24 rounds for the pistol and revolver."}, 
	"ammo_shotgun": {"name": "Shotgun shells", "category": "Ammo", "price": 15, "kind": "ammo", "ammo": "shotgun", "amount": 12, "desc": "12 shells."}, 
	"ammo_smg": {"name": "SMG ammo", "category": "Ammo", "price": 15, "kind": "ammo", "ammo": "smg", "amount": 60, "desc": "60 rounds."}, 
	"ammo_rifle": {"name": "Rifle ammo", "category": "Ammo", "price": 20, "kind": "ammo", "ammo": "rifle", "amount": 30, "desc": "30 rounds for both rifles."}, 
	"armor": {"name": "Body armor", "category": "Armor", "price": 50, "kind": "armor", "desc": "Absorbs half of every hit until it wears out."}, 
	"scope": {"name": "Gun scope", "category": "Gear", "price": LoopTuning.SCOPE_PRICE, "kind": "attachment", "desc": "Tighter shot spread, slightly more damage, and shotgun pellets hold together farther."}, 
	"light": {"name": "Weapon light", "category": "Gear", "price": LoopTuning.LIGHT_PRICE, "kind": "attachment", "desc": "A flashlight on the gun. Tighter spread and a bit more punch at night."}, 
	"smoke_bomb": {"name": "Smoke bomb", "category": "Gear", "price": LoopTuning.SMOKE_PRICE, "kind": "throwable", "desc": "Fills a patch with smoke. Zombies in it slow down; it does not hurt them."}, 
	"cover": {"name": "Deployable cover", "category": "Gear", "price": LoopTuning.COVER_PRICE, "kind": "cover", "desc": "A metal plate you can plant as cover. Weight 6."}, 
}


static func upgrade_id(gun: String, stat: String) -> String:
	return "upg:%s:%s" % [gun, stat]


static func upgrade_tier(run: Dictionary, gun: String, stat: String) -> int:
	return int(run.get("upgrades", {}).get("%s:%s" % [gun, stat], 0))




static func pellets_hit(dist: float, pellets: int, run: Dictionary = {}) -> int:
	if pellets <= 1:
		return pellets
	var start: = 5.0
	if bool(run.get("attachments", {}).get("scope", false)):
		start = LoopTuning.SCOPE_PELLET_START
	var t: = clampf((dist - start) / 10.0, 0.0, 1.0)
	return roundi(lerpf(pellets, 2, t))


static func gun_stat(run: Dictionary, gun: String, stat: String) -> float:
	var g: Dictionary = GUNS[gun]
	var tier: = upgrade_tier(run, gun, stat) if stat in ["dmg", "clip", "reload"] else 0
	match stat:
		"dmg":
			var dmg: float = g.dmg * (1.0 + LoopTuning.UPGRADE_DMG_PER_TIER * tier)
			if bool(run.get("attachments", {}).get("scope", false)):
				dmg *= LoopTuning.SCOPE_DMG_MULT
			if bool(run.get("attachments", {}).get("light", false)) and bool(run.get("is_night", false)):
				dmg *= LoopTuning.LIGHT_NIGHT_DMG_MULT
			return dmg
		"clip":
			return float(roundi(g.clip * (1.0 + LoopTuning.UPGRADE_CLIP_PER_TIER * tier)))
		"reload":
			return maxf(0.2, g.reload * (1.0 - LoopTuning.UPGRADE_RELOAD_PER_TIER * tier))
		"spread":
			var spread: = float(g.spread)
			if bool(run.get("attachments", {}).get("scope", false)):
				spread *= LoopTuning.SCOPE_SPREAD_MULT
			if bool(run.get("attachments", {}).get("light", false)) and bool(run.get("is_night", false)):
				spread *= LoopTuning.LIGHT_NIGHT_SPREAD_MULT
			return spread
	return float(g[stat])


static func sell_id(item_id: String) -> String:
	return "sell:" + item_id




static func item(id: String) -> Dictionary:
	if ITEMS.has(id):
		return ITEMS[id]
	var p: = id.split(":")
	if p.size() == 2 and p[0] == "sell" and _sellable(p[1]):
		var loot: Dictionary = LootTable.ITEMS[p[1]]
		return {"name": loot.name, "category": "Sell", "kind": "sell", "item": p[1], 
			"desc": "Found valuable. The owner pays $%d for each one." % loot.value}
	if p.size() == 3 and p[0] == "upg" and GUNS.has(p[1]) and UPGRADES.has(p[2]):
		var hints: = {
			"dmg": "+%d%% damage per tier." % int(LoopTuning.UPGRADE_DMG_PER_TIER * 100), 
			"clip": "+%d%% magazine per tier." % int(LoopTuning.UPGRADE_CLIP_PER_TIER * 100), 
			"reload": "-%d%% reload time per tier." % int(LoopTuning.UPGRADE_RELOAD_PER_TIER * 100), 
		}
		var hint: String = str(hints.get(p[2], ""))
		return {"name": "%s: %s" % [GUNS[p[1]].name, UPGRADES[p[2]].name.to_lower()], "category": "Upgrades", 
			"kind": "upgrade", "gun": p[1], "stat": p[2], "desc": "%s Tier %d max." % [hint, UPGRADES[p[2]].max]}
	return {}


static func price(run: Dictionary, id: String) -> int:
	var it: = item(id)
	if it.kind == "sell":
		return LootTable.ITEMS[it.item].value
	if it.kind == "upgrade":
		var base: int = ITEMS[it.gun].price
		return roundi(base * UPGRADES[it.stat].price_mult * (upgrade_tier(run, it.gun, it.stat) + 1))
	return it.price


static func categories() -> Array:
	return CATEGORIES.filter( func(c): return LETHALS_ENABLED or c != "Throwables")


static func ids_in(category: String, run: Dictionary) -> Array:
	var out: = []
	if category == "Sell":
		var items: Dictionary = run.get("items", {})
		for loot_id in items:
			if _sellable(loot_id) and int(items[loot_id]) > 0:
				out.append(sell_id(loot_id))
		return out
	if category == "Upgrades":
		for g in owned_guns(run):
			for s in UPGRADES:
				out.append(upgrade_id(g, s))
		return out
	for id in ITEMS:
		if ITEMS[id].category == category and (LETHALS_ENABLED or ITEMS[id].kind != "throwable"):
			out.append(id)
	return out



static func guest_may_buy(id: String, at_workbench: = false) -> bool:

	var it: = item(id)
	if it.is_empty():
		return false
	var kind: = str(it.get("kind", ""))
	if kind in ["gun", "ammo", "melee", "armor", "attachment"]:
		return true
	if kind == "supply" and str(it.get("item", "")) in ["food", "medicine", "fuel"]:
		return true
	if kind == "upgrade" and at_workbench:
		return true
	return false


static func why_not(profile: Profile, run: Dictionary, id: String) -> String:
	var it: = item(id)
	if it.is_empty():
		return "Not for sale"
	match it.kind:
		"sell":
			return "" if int(run.get("items", {}).get(it.item, 0)) > 0 else "None to sell"
		"gun":
			if owned_guns(run).has(id):
				return "Owned"
		"melee":
			if run.melee_owned.has(id):
				return "Owned"
		"armor":
			if run.armor >= 100.0:
				return "Armor is full"
		"throwable":
			if not LETHALS_ENABLED:
				return "Not for sale"
		"attachment":
			if owned_guns(run).is_empty():
				return "Buy a gun first"
			if bool(run.get("attachments", {}).get(id, false)):
				return "Owned"
		"upgrade":
			if not owned_guns(run).has(it.gun):
				return "Buy the gun first"
			if upgrade_tier(run, it.gun, it.stat) >= UPGRADES[it.stat].max:
				return "Maxed"
	if profile.coins < price(run, id):
		return "Not enough cash"
	return ""


static func buy(profile: Profile, run: Dictionary, id: String) -> String:
	var reason: = why_not(profile, run, id)
	if reason != "":
		return reason
	var it: = item(id)
	if it.kind == "sell":
		_sell(profile, run, it.item)
		return ""
	profile.shop_spent += price(run, id)
	profile.coins -= price(run, id)
	match it.kind:
		"supply":
			Carry.add_item(run, it.item, it.amount)
		"gun":
			_give_gun(run, id)
		"melee":
			run.melee_owned.append(id)
		"ammo":
			if it.ammo == "pistol":
				run.ammo_reserve = int(run.get("ammo_reserve", 0)) + it.amount
			else:
				run.ammo[it.ammo] = int(run.ammo.get(it.ammo, 0)) + it.amount
		"throwable":
			var key: = id + "s"
			run[key] = int(run.get(key, 0)) + 1
		"armor":
			run.armor = 100.0
		"attachment":
			if not run.has("attachments"):
				run.attachments = {}
			run.attachments[id] = true
		"cover":
			Carry.add_item(run, "cover", 1)
		"upgrade":
			if not run.has("upgrades"):
				run.upgrades = {}
			run.upgrades["%s:%s" % [it.gun, it.stat]] = upgrade_tier(run, it.gun, it.stat) + 1
	profile.save()
	return ""



static func _sellable(loot_id: String) -> bool:
	return LootTable.ITEMS.has(loot_id) and LootTable.ITEMS[loot_id].kind == "valuable" and loot_id != "cash"


static func _sell(profile: Profile, run: Dictionary, loot_id: String) -> void :
	run.items[loot_id] -= 1
	if run.items[loot_id] <= 0:
		run.items.erase(loot_id)
	profile.coins += LootTable.ITEMS[loot_id].value
	profile.save()




static func owned_guns(run: Dictionary) -> Array:
	var out: = []
	if run.get("pistol_owned", false):
		out.append("pistol")
	for g in run.guns:
		if not out.has(g):
			out.append(g)
	return out


static func _give_gun(run: Dictionary, id: String) -> void :
	if id == "pistol":
		run.pistol_owned = true
		run.ammo_clip = maxi(int(run.get("ammo_clip", 0)), int(gun_stat(run, id, "clip")))
	else:
		run.guns.append(id)
		run.clips[id] = int(gun_stat(run, id, "clip"))
