class_name Difficulty
extends RefCounted




const IDS: = ["normal", "hard", "nightmare"]

const TABLE: = {
	"normal": {"zombie_hp": 1.0, "zombie_dmg": 1.0, "hazard": 1.0, "reward": 1.0, "loot_tier": 0, "one_life": false}, 
	"hard": {"zombie_hp": 1.5, "zombie_dmg": 1.1, "hazard": 1.25, "reward": 1.0, "loot_tier": 0, "one_life": false}, 
	"nightmare": {"zombie_hp": 2.0, "zombie_dmg": 1.25, "hazard": 1.5, "reward": 2.0, "loot_tier": 0, "one_life": true}, 
}


static func _row(run: Dictionary) -> Dictionary:
	return TABLE.get(str(run.get("difficulty", "normal")), TABLE.normal)


static func zombie_hp_mult(run: Dictionary) -> float:
	return _row(run).zombie_hp


static func zombie_dmg_mult(run: Dictionary) -> float:
	return _row(run).zombie_dmg





const REGEN_HUNGER: = 90.0
const REGEN_HP_PER_SECOND: = 0.05


static func fed_regen(hunger: float) -> float:
	return REGEN_HP_PER_SECOND if hunger >= REGEN_HUNGER else 0.0


static func hazard_mult(run: Dictionary) -> float:
	return _row(run).hazard



static func reward_mult(run: Dictionary) -> float:
	return _row(run).reward



static func loot_tier_bonus(run: Dictionary) -> int:
	return _row(run).loot_tier


static func one_life(run: Dictionary) -> bool:
	return _row(run).one_life



static func zombie_hp(base: int, run: Dictionary) -> int:
	return ceili(base * zombie_hp_mult(run))


static func zombie_dmg(base: float, run: Dictionary) -> float:
	return base * zombie_dmg_mult(run)


static func reward(base: int, run: Dictionary) -> int:
	return roundi(base * reward_mult(run))



const NIGHTMARE_MILESTONES: = {8: "nightmare_8", 32: "nightmare_32"}


static func milestones(run: Dictionary, nights: int) -> Array:
	if run.get("difficulty", "") != "nightmare":
		return []
	var out: = []
	for n in NIGHTMARE_MILESTONES:
		if nights >= n:
			out.append(NIGHTMARE_MILESTONES[n])
	return out



static func migrate(run: Dictionary) -> void :
	var d: = str(run.get("difficulty", "hardcore"))
	if d == "hardcore":
		d = "nightmare"
	run.difficulty = d if d in IDS else "normal"
