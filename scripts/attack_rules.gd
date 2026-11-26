extends RefCounted

static func windup(kind: String) -> float:
	return float({"walker": 0.55, "runner": 0.4, "brute": 1.1, "boss": 1.5, "rat": 0.3, "bird": 0.35}.get(kind, 0.7))

static func connects(origin: Vector3, target: Vector3, reach: float) -> bool:
	return Vector2(origin.x, origin.z).distance_to(Vector2(target.x, target.z)) <= reach

static func reach(kind: String, height: float) -> float:

	return 4.5 if kind == "boss" else maxf(1.1 * height, 1.0)




const HEADSHOT_MULT: = 2

const HEADSHOT_BASE: = {"pistol": 0.12, "revolver": 0.22, "smg": 0.05, "rifle": 0.1, "hunting_rifle": 0.35}


static func headshot_chance(gun: String, dist: float, moving: bool) -> float:
	var base: = float(HEADSHOT_BASE.get(gun, 0.0))
	var falloff: = clampf(1.2 - dist / 20.0, 0.33, 1.0)
	return base * falloff * (0.5 if moving else 1.0)


static func stagger_time(melee: String, kind: String) -> float:
	if kind == "boss":
		return 0.0
	return float({"axe": 0.45, "sledgehammer": 0.6, "spiked_bat": 0.25, "shovel": 0.2}.get(melee, 0.0))
