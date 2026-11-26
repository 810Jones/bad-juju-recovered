

class_name LevelRewards
extends Object



const BANDS: = [
	{"from": 2, "to": 3, "id": "field_kit", "name": "Field kit", "detail": "1 medicine", "medicine": 1}, 
	{"from": 4, "to": 5, "id": "spare_fuel", "name": "Spare fuel can", "detail": "1 fuel", "item": "fuel", "amount": 1}, 
	{"from": 6, "to": 99, "id": "resupply", "name": "Resupply", "detail": "12 pistol rounds", "ammo": 12}, 
]


static func band_for(level: int) -> Dictionary:
	for b in BANDS:
		if level >= int(b.from) and level <= int(b.to):
			return b
	return {}


static func payload(level: int, granted: Dictionary = {}) -> Dictionary:
	var hp: = Profile.max_hp_for(level)
	var rewards: Array = []
	rewards.append({"name": "Max health %d" % int(hp), "detail": "The same +%d health per level as before." % int(Profile.HP_PER_LEVEL)})
	if not granted.is_empty():
		rewards.append({"name": str(granted.get("name", "Reward")), "detail": str(granted.get("detail", ""))})
	elif level >= 2:
		var b: = band_for(level)
		if not b.is_empty():
			rewards.append({"name": str(b.name), "detail": str(b.detail)})
	return {
		"level": level, 
		"title": "Still standing", 
		"body": "You reached level %d." % level, 
		"rewards": rewards, 
	}


static func grant(run: Dictionary, level: int) -> Dictionary:
	var b: = band_for(level)
	if b.is_empty():
		return {}
	if not run.has("level_rewards_granted") or typeof(run.level_rewards_granted) != TYPE_ARRAY:
		run.level_rewards_granted = []
	var bid: = str(b.id)
	if run.level_rewards_granted.has(bid):
		return {}
	if b.has("medicine"):
		run.medicine = int(run.get("medicine", 0)) + int(b.medicine)
	if b.has("item"):
		Carry.add_item(run, str(b.item), int(b.get("amount", 1)))
	if b.has("ammo"):
		run.ammo_reserve = int(run.get("ammo_reserve", 0)) + int(b.ammo)
	run.level_rewards_granted.append(bid)
	return b.duplicate(true)


static func ensure_defaults(run: Dictionary) -> void :
	if not run.has("level_rewards_granted") or typeof(run.level_rewards_granted) != TYPE_ARRAY:
		run.level_rewards_granted = []
