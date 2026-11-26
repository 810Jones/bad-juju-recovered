class_name Exposure
extends RefCounted





const COLD_NIGHT_HP_PER_MIN: = 1.0

const FROSTBITE_AFTER: = 60.0
const FROSTBITE_HP_PER_MIN: = 30.0

const INDOOR_FACTOR: = 0.35
const THAW_NEAR_FIRE: = 3.0
const THAW_SHELTERED: = 0.5

var chill: = 0.0
var _owed: = 0.0


static func is_cold_night(day: int, phase: String) -> bool:
	return phase == "night" and Season.season_at(day, "night", 0.5) in ["fall", "winter"]




static func warmth_factor(warmth: float) -> float:
	return 1.0 / (1.0 + 0.25 * maxf(warmth, 0.0))


static func warmth_of(run: Dictionary) -> int:
	return Clothing.warmth(run)


func frostbitten() -> bool:
	return chill > FROSTBITE_AFTER




func step(delta: float, ctx: Dictionary) -> int:
	if ctx.near_fire:
		chill = maxf(0.0, chill - THAW_NEAR_FIRE * delta)
		return 0
	var rate: = warmth_factor(ctx.warmth) * (INDOOR_FACTOR if ctx.indoors else 1.0)
	var mult: float = ctx.get("mult", 1.0)
	if ctx.blizzard:
		chill += delta * rate
		if frostbitten():
			_owed += FROSTBITE_HP_PER_MIN / 60.0 * delta * rate * mult
	else:
		chill = maxf(0.0, chill - THAW_SHELTERED * delta)
	if ctx.cold:
		_owed += COLD_NIGHT_HP_PER_MIN / 60.0 * delta * rate * mult

	var whole: = int(floor(_owed + 1e-06))
	_owed -= whole
	return whole
