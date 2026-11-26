class_name Clothing




const SLOTS: = ["head", "neck", "hands", "torso"]

const PIECES: = {
	"wool_hat": {"slot": "head"}, 
	"scarf": {"slot": "neck"}, 
	"gloves": {"slot": "hands"}, 
	"hoodie": {"slot": "torso", "color": Color("5d636b")}, 
	"winter_coat": {"slot": "torso", "color": Color("7a3b2a")}, 
	"hazmat_suit": {"slot": "torso", "color": Color("d9c22e")}, 
}



static func warmth(run: Dictionary) -> int:
	var total: = 0
	for slot in run.get("worn", {}):
		total += int(LootTable.ITEMS[run.worn[slot]].get("warmth", 0))
	return total



static func max_warmth() -> int:
	var best: = {}
	for id in PIECES:
		var slot: String = PIECES[id].slot
		best[slot] = maxi(int(best.get(slot, 0)), int(LootTable.ITEMS[id].warmth))
	var total: = 0
	for slot in best:
		total += best[slot]
	return total




static func wear(run: Dictionary, id: String) -> String:
	if not PIECES.has(id):
		return "Not clothing"
	if Carry.count(run, id) <= 0:
		return "Not carried"
	var slot: String = PIECES[id].slot
	if not run.has("worn"):
		run.worn = {}
	if run.worn.has(slot):
		take_off(run, slot)
	run.items[id] -= 1
	if run.items[id] <= 0:
		run.items.erase(id)
	run.worn[slot] = id
	return ""


static func take_off(run: Dictionary, slot: String) -> void :
	var id: String = run.get("worn", {}).get(slot, "")
	if id == "":
		return
	run.worn.erase(slot)
	Carry.add_item(run, id, 1)



static func dressed(look: Dictionary, run: Dictionary) -> Dictionary:
	var out: = look.duplicate()
	var torso: String = run.get("worn", {}).get("torso", "")
	if torso != "":
		out.shirt_tint = PIECES[torso].color
	return out
