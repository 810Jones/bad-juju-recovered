
class_name Crafting
extends Object






const RECIPES: = {
	"ammo": {"name": "Pistol ammo", "inputs": {"scrap": 2}, "ammo": 12, "ammo_type": "pistol"}, 
	"medicine": {"name": "Medicine", "inputs": {"circuit_board": 1}, "medicine": 1}, 
	"fuel": {"name": "Fuel can", "inputs": {"wood": 2}, "item": "fuel", "amount": 1}, 
}
const OUTPUTS: = ["ammo", "medicine", "fuel"]


static func recipe(output: String) -> Dictionary:
	return RECIPES.get(output, {})


static func why_not(run: Dictionary, output: String) -> String:
	var rec: Dictionary = recipe(output)
	if rec.is_empty():
		return "Unknown recipe"
	var inputs: Dictionary = rec.get("inputs", {})
	for id in inputs:
		if _count(run, str(id)) < int(inputs[id]):
			return "Need %s" % _need_text(inputs)
	return ""


static func craft(run: Dictionary, output: String) -> String:
	var reason: = why_not(run, output)
	if reason != "":
		return reason
	var rec: Dictionary = recipe(output)
	var inputs: Dictionary = rec.get("inputs", {})
	for id in inputs:
		_take(run, str(id), int(inputs[id]))
	if rec.has("ammo"):
		if str(rec.get("ammo_type", "pistol")) == "pistol":
			run.ammo_reserve = int(run.get("ammo_reserve", 0)) + int(rec.ammo)
		else:
			if not run.has("ammo") or typeof(run.ammo) != TYPE_DICTIONARY:
				run.ammo = {}
			var t: = str(rec.ammo_type)
			run.ammo[t] = int(run.ammo.get(t, 0)) + int(rec.ammo)
	if rec.has("medicine"):
		run.medicine = int(run.get("medicine", 0)) + int(rec.medicine)
	if rec.has("item"):
		Carry.add_item(run, str(rec.item), int(rec.get("amount", 1)))
	return ""


static func _count(run: Dictionary, id: String) -> int:
	if id in ["food", "medicine"]:
		return int(run.get(id, 0))
	return Carry.count(run, id)


static func _take(run: Dictionary, id: String, n: int) -> void :
	if id in ["food", "medicine"]:
		run[id] = maxi(0, int(run.get(id, 0)) - n)
		return
	if not run.has("items") or typeof(run.items) != TYPE_DICTIONARY:
		run.items = {}
	run.items[id] = maxi(0, int(run.items.get(id, 0)) - n)


static func _need_text(inputs: Dictionary) -> String:
	var parts: Array[String] = []
	for id in inputs:
		var n: = int(inputs[id])
		var label: String = str(id).replace("_", " ")
		parts.append("%d %s" % [n, label if n == 1 else label + "s"])
	return " and ".join(parts)
