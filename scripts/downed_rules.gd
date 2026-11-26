class_name DownedRules
extends Object
const LoopTuning = preload("res://scripts/loop_tuning.gd")





const HOOK_DOWNED: = "player_downed"
const HOOK_REVIVED: = "player_revived"
const HOOK_EXPIRED: = "player_downed_expired"


static func fresh_state() -> Dictionary:
	return {
		"hp": 100.0, 
		"downed": false, 
		"downed_until": 0.0, 
		"downed_cause": "", 
		"medicine": 0, 
		"coins": 0, 
	}


static func go_downed(state: Dictionary, now: float, cause: String) -> Dictionary:
	var next: Dictionary = state.duplicate(true)
	next.downed = true
	next.hp = 0.0
	next.downed_until = now + LoopTuning.DOWNED_SECONDS
	next.downed_cause = cause
	return next


static func expired(state: Dictionary, now: float) -> bool:
	return bool(state.get("downed", false)) and now >= float(state.get("downed_until", 0.0))


static func can_revive(helper: Dictionary, target: Dictionary, helper_pos: Vector3, target_pos: Vector3) -> String:
	if not bool(target.get("downed", false)):
		return "They are not downed"
	if helper_pos.distance_to(target_pos) > LoopTuning.REVIVE_RANGE:
		return "Get closer"
	var has_med: = int(helper.get("medicine", 0)) >= LoopTuning.REVIVE_MEDICINE
	var has_cash: = int(helper.get("coins", 0)) >= LoopTuning.REVIVE_CASH
	if not has_med and not has_cash:
		return "Need medicine or $%d" % LoopTuning.REVIVE_CASH
	return ""


static func revive(helper: Dictionary, target: Dictionary, _now: float) -> Array:
	var h: Dictionary = helper.duplicate(true)
	var t: Dictionary = target.duplicate(true)
	if int(h.get("medicine", 0)) >= LoopTuning.REVIVE_MEDICINE:
		h.medicine = int(h.medicine) - LoopTuning.REVIVE_MEDICINE
	else:
		h.coins = int(h.coins) - LoopTuning.REVIVE_CASH
	t.downed = false
	t.hp = LoopTuning.REVIVE_HP
	t.downed_until = 0.0
	t.downed_cause = ""
	return [h, t]


static func one_life_expires_to_game_over(one_life: bool) -> bool:
	return one_life
