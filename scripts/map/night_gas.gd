extends RefCounted










const Z: = preload("res://scripts/map/zones_v1.gd")


const CENTER: = Vector2(-340.0, -70.0)

const R_DAY: = 400.0

const R_DUSK: = 175.0

const R_NIGHT: = 40.0

const DUSK_SEC: = 60.0

const DAWN_SEC: = 45.0

const CLOSE_SHARE: = 0.6

const SOFT: = 6.0

const NIGHT_DPS: = 3.0

const WARN_AT: = 25.0

const LANE_MIN: = 0.5


const SAFE: = [[Vector2(-340.0, -70.0), 22.0], [Vector2(-250.0, -70.0), 26.0]]



const HAZMAT: = "hazmat_suit"
const HAZMAT_CUT: = 0.65
const HAZMAT_LIFE: = 150.0



static func radius(phase: String, t: float, day_sec: float, night_sec: float) -> float:
	if phase == "night":
		var k: = clampf(t / maxf(night_sec * CLOSE_SHARE, 0.001), 0.0, 1.0)
		return lerpf(R_DUSK, R_NIGHT, smoothstep(0.0, 1.0, k))
	if t < DAWN_SEC:
		return lerpf(R_NIGHT, R_DAY, smoothstep(0.0, 1.0, t / DAWN_SEC))
	var dusk_from: = day_sec - DUSK_SEC
	if t > dusk_from:
		return lerpf(R_DAY, R_DUSK, smoothstep(0.0, 1.0, (t - dusk_from) / DUSK_SEC))
	return R_DAY


static func in_safe(p: Vector3, extra: Array = []) -> bool:
	var q: = Vector2(p.x, p.z)
	for s in SAFE + extra:
		if q.distance_to(s[0]) <= float(s[1]):
			return true
	return false



static func amount(p: Vector3, r: float, extra_safe: Array = []) -> float:
	if r >= R_DAY - 0.01 or Z.influence(p) < LANE_MIN or in_safe(p, extra_safe):
		return 0.0
	var d: = Vector2(p.x, p.z).distance_to(CENTER)
	return smoothstep(r, r + SOFT, d)



static func dps(p: Vector3, r: float, extra_safe: Array = []) -> float:
	return NIGHT_DPS * amount(p, r, extra_safe)



static func front_distance(p: Vector3, r: float) -> float:
	if r >= R_DAY - 0.01:
		return INF
	return r - Vector2(p.x, p.z).distance_to(CENTER)



static func suit_factor(wearing: bool, life_left: float) -> float:
	return 1.0 - HAZMAT_CUT if wearing and life_left > 0.0 else 1.0




static func hazmat_chance(p: Vector3, heli_spots: Array) -> float:
	if Z.influence(p) < LANE_MIN:
		return 0.0
	var c: = 0.03 + 0.25 * float(Z.weights(p).barren)
	for h in heli_spots:
		if Vector2(p.x, p.z).distance_to(Vector2(h.x, h.z)) < 14.0:
			c += 0.2
			break
	return minf(c, 0.5)



static func hazmat_roll(key: String, day: int, chance: float) -> bool:
	if chance <= 0.0:
		return false
	var rng: = RandomNumberGenerator.new()
	rng.seed = hash("hazmat|%s|%d" % [key, day]) & 2147483647
	return rng.randf() < chance
