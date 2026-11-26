extends RefCounted


static func clothing_budget(run: Dictionary) -> int:
	match Season.season_at(int(run.get("day", 1)), "night", 0.5):
		"summer": return 0
		"fall": return 4
		"winter": return 7
	return 2

static func clothing_loadout(run: Dictionary) -> Dictionary:
	var available: Array = run.get("worn", {}).values()
	for id in run.get("items", {}):
		if Clothing.PIECES.has(id) and Carry.count(run, id) > 0 and not available.has(id):
			available.append(id)
	var outfit: = {}
	var room: = clothing_budget(run)

	for id in ["winter_coat", "hoodie", "wool_hat", "scarf", "gloves"]:
		var slot: String = Clothing.PIECES[id].slot
		var warmth: int = LootTable.ITEMS[id].warmth
		if available.has(id) and not outfit.has(slot) and warmth <= room:
			outfit[slot] = id
			room -= warmth
	return outfit

static func ammo_target(run: Dictionary, gun: String) -> int:
	return (120 if clothing_budget(run) <= 2 else 60) if gun == "rifle" else 72

static func ammo_total(run: Dictionary, gun: String) -> int:
	var ammo: String = ShopStock.GUNS[gun].ammo
	var reserve: int = int(run.ammo_reserve) if ammo == "pistol" else int(run.ammo.get(ammo, 0))
	return reserve + (int(run.ammo_clip) if gun == "pistol" else int(run.clips.get(gun, 0)))

static func hold_ready(run: Dictionary, max_hp: float) -> bool:
	var gun: String = run.get("gun", "pistol")
	if not ShopStock.owned_guns(run).has(gun):
		return false
	var rounds: = 36 if gun == "shotgun" else 48
	if gun == "rifle":
		rounds = 90 if clothing_budget(run) <= 2 else 60
	return ammo_total(run, gun) >= rounds and float(run.get("hp", 0)) >= max_hp * 0.7 and float(run.get("hunger", 0)) >= 65 and run.food + Carry.count(run, "water") >= 1 and run.medicine + Carry.count(run, "bandages") >= 1

static func excess_supply(run: Dictionary) -> String:
	if run.medicine + Carry.count(run, "bandages") > 2:
		return "bandages" if Carry.count(run, "bandages") > 0 else "medicine"
	if run.food + Carry.count(run, "water") > 3:
		return "food" if run.food > 0 else "water"
	return ""

static func safe_distance(kind: String, height: float, armed: bool) -> float:
	var reach: float = preload("res://scripts/attack_rules.gd").reach(kind, height)
	return maxf(5.0, reach + 1.5) if armed else reach + 0.8

static func hold_position(position: Vector3, center: Vector3) -> Vector3:
	return position if Vector2(position.x, position.z).distance_to(Vector2(center.x, center.z)) < Missions.HOLD_RADIUS - 1 else center

static func abandon_hold(health_fraction: float, armed: bool, crowd: int, boss_near: bool) -> bool:
	return ( not armed and crowd >= 6) or (boss_near and health_fraction < 0.45)

static func should_reload(clip: int, capacity: int, reserve: int, reloading: float, enemy_near: bool) -> bool:
	return clip < capacity and reserve > 0 and reloading <= 0 and not enemy_near

static func meals_needed(run: Dictionary) -> int:
	return maxi(0, ceili((65.0 - float(run.get("hunger", 100))) / 35.0))


static func store_road_cost(run: Dictionary) -> float:
	var road: Rect2 = MapLayout.STORE_ROAD
	var walk: = (road.size.x - MapLayout.STORE_LOT_RADIUS + 10.0) / 4.0
	return walk * World.STORE_ROAD_DAMAGE * Difficulty.hazard_mult(run)



static func can_shop(run: Dictionary, phase: String, elapsed: float, length: float, shop: Vector3 = MapLayout.ZONES["shop"].center) -> bool:
	if phase != "day":
		return false
	if not MapLayout.SAFE_RECT.has_point(Vector2(shop.x, shop.z)):
		if float(run.get("hp", 0.0)) < 2.0 * store_road_cost(run) + 15.0 or elapsed > length - 150.0:
			return false
	return run.get("mission", {}).get("type", "") != "hold" or elapsed < length - 120.0

static func can_build(run: Dictionary, phase: String) -> bool:
	return phase == "night" and run.get("defenses", []).size() < 3 and Carry.count(run, "wood") >= 2 and Carry.count(run, "scrap") >= 1

static func purchase(profile: Profile, run: Dictionary) -> String:
	var sales: = ShopStock.ids_in("Sell", run)
	if not sales.is_empty():
		return sales[0]
	var owned: = ShopStock.owned_guns(run)
	var preference: = ["rifle", "smg", "shotgun", "hunting_rifle", "revolver", "pistol"]
	var gun: = ""
	for id in preference:
		if owned.has(id):
			gun = id
			break

	var fits: = func(projected: Dictionary) -> bool:
		var loadout: = projected.duplicate(true)

		var meals: = meals_needed(loadout)
		var cans: = mini(meals, int(loadout.food))
		loadout.food -= cans
		meals -= cans
		if meals > 0 and Carry.count(loadout, "water") > 0:
			loadout.items.water = maxi(0, Carry.count(loadout, "water") - meals)
		var keep: = ""
		var guns: = ShopStock.owned_guns(loadout)
		for id in preference:
			if guns.has(id):
				keep = id
				break
		loadout.pistol_owned = keep == "pistol"
		loadout.guns = [keep] if keep != "" and keep != "pistol" else []
		if keep != "" and ShopStock.GUNS[keep].ammo != "pistol":
			loadout.ammo_reserve = 0
		if keep != "":
			for ammo in loadout.ammo:
				if ammo != ShopStock.GUNS[keep].ammo:
					loadout.ammo[ammo] = 0
		var clothing: = 0
		for id in loadout.get("worn", {}).values():
			clothing += Carry.item_weight(id)
		for id in loadout.items:
			if Clothing.PIECES.has(id):
				clothing += Carry.item_weight(id) * int(loadout.items[id])
		var supply_room: = maxi(0, 2 - int(loadout.food) - Carry.count(loadout, "water")) * Carry.item_weight("food")
		supply_room += maxi(0, 2 - int(loadout.medicine) - Carry.count(loadout, "bandages")) * Carry.item_weight("medicine")
		return Carry.weight(loadout) + supply_room + maxi(0, clothing_budget(loadout) - clothing) <= Carry.LIMIT
	var cash: = profile.coins
	var projected: = run.duplicate(true)
	if owned.is_empty() and cash >= ShopStock.ITEMS.pistol.price:
		projected.pistol_owned = true
		projected.ammo_reserve = maxi(40, int(projected.ammo_reserve))
		if fits.call(projected):
			return "pistol"
	if ShopStock.ITEMS.has("rations") and run.food + Carry.count(run, "water") < 2 + meals_needed(run) and cash >= ShopStock.ITEMS.rations.price:
		projected = run.duplicate(true)
		projected.food += 1
		if fits.call(projected):
			return "rations"
	if ShopStock.ITEMS.has("medical_kit") and run.medicine + Carry.count(run, "bandages") < 2 and cash >= ShopStock.ITEMS.medical_kit.price:
		projected = run.duplicate(true)
		projected.medicine += 1
		if fits.call(projected):
			return "medical_kit"
	if gun != "":
		var ammo: String = ShopStock.GUNS[gun].ammo
		var reserve: int = run.ammo_reserve if ammo == "pistol" else int(run.ammo.get(ammo, 0))
		var id: = "ammo_" + ammo
		if reserve < ammo_target(run, gun) and cash >= ShopStock.ITEMS[id].price:
			projected = run.duplicate(true)
			if ammo == "pistol":
				projected.ammo_reserve += ShopStock.ITEMS[id].amount
			else:
				projected.ammo[ammo] = reserve + ShopStock.ITEMS[id].amount
			if fits.call(projected):
				return id

	if run.has("machine") and Carry.count(run, "fuel") < 2 and cash >= ShopStock.ITEMS.fuel_can.price:
		projected = run.duplicate(true)
		Carry.add_item(projected, "fuel", 1)
		if fits.call(projected):
			return "fuel_can"
	if gun != "" and run.armor < 30 and cash >= ShopStock.ITEMS.armor.price:
		return "armor"
	if clothing_budget(run) >= 4 and Clothing.warmth(run) < 4 and Carry.count(run, "winter_coat") == 0 and cash >= ShopStock.ITEMS.warm_coat.price:
		projected = run.duplicate(true)
		Carry.add_item(projected, "winter_coat", 1)
		if fits.call(projected):
			return "warm_coat"

	if gun != "":
		var ammo: String = ShopStock.GUNS[gun].ammo
		var reserve: int = int(run.ammo_reserve) if ammo == "pistol" else int(run.ammo.get(ammo, 0))
		if reserve < ammo_target(run, gun):
			return ""
	for id in ["rifle", "shotgun"]:
		if not owned.has(id) and cash >= ShopStock.ITEMS[id].price + 120 and (gun == "" or preference.find(id) < preference.find(gun)):
			projected = run.duplicate(true)
			projected.guns.append(id)
			var ammo: String = ShopStock.GUNS[id].ammo
			projected.ammo[ammo] = maxi(ammo_target(run, id), int(projected.ammo.get(ammo, 0)))
			if fits.call(projected):
				return id
	if gun != "":
		for stat in ["dmg", "reload", "clip"]:
			var id: = ShopStock.upgrade_id(gun, stat)
			if ShopStock.why_not(profile, run, id) == "" and cash >= ShopStock.price(run, id) + 60:
				return id
	return ""

static func needs_shop(profile: Profile, run: Dictionary) -> bool:
	var owned: = ShopStock.owned_guns(run)
	if owned.is_empty():
		return profile.coins >= 40 or not ShopStock.ids_in("Sell", run).is_empty()
	var gun: String = run.get("gun", "pistol")
	var minimum: = 36 if gun == "shotgun" else 48
	if gun == "rifle":
		minimum = 90 if clothing_budget(run) <= 2 else 60

	var supplies: bool = run.food + Carry.count(run, "water") < 2 or run.medicine + Carry.count(run, "bandages") < 1 or ammo_total(run, gun) < minimum or (run.has("machine") and Carry.count(run, "fuel") < 1)
	var valuables: = 0
	for id in run.items:
		if LootTable.ITEMS[id].kind == "valuable":
			valuables += LootTable.ITEMS[id].value * run.items[id]
	return (supplies and profile.coins >= 18) or valuables >= 80 or ( not owned.has("shotgun") and not owned.has("rifle") and profile.coins >= 270) or ( not owned.has("rifle") and profile.coins >= ShopStock.ITEMS.rifle.price + 500)

static func want_find(run: Dictionary, find: Dictionary) -> bool:
	var id: String = find.item
	if id == "cash":
		return true
	if Carry.weight(run) + Carry.find_weight(find) > Carry.LIMIT - 2:
		return false
	match id:
		"wood", "scrap", "nails":
			return Carry.count(run, id) < 2 and Carry.weight(run) + Carry.find_weight(find) <= 25
		"food", "water":
			return run.food + Carry.count(run, "water") < 3
		"medicine", "bandages":
			return run.medicine + Carry.count(run, "bandages") < 2
		"ammo":
			return run.ammo_reserve < 60 and (ShopStock.owned_guns(run).is_empty() or run.get("gun", "pistol") in ["pistol", "revolver"])
		"pistol":
			return ShopStock.owned_guns(run).is_empty()
	if Clothing.PIECES.has(id):
		var projected: = run.duplicate(true)
		Carry.add_item(projected, id, 1)
		var slot: String = Clothing.PIECES[id].slot
		return clothing_loadout(projected).get(slot, "") == id and run.get("worn", {}).get(slot, "") != id and Carry.count(run, id) == 0
	if find.kind == "weapon":
		return id == "machete" and not run.melee_owned.has(id)
	return find.kind == "valuable"
