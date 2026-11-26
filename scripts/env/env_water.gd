class_name EnvWater
extends RefCounted










const REGION: = "swamp"

const SURFACE_Y: = 0.28
const SHALLOW_DEPTH: = 0.6
const DEEP_DEPTH: = 2.4
const SINK_DEPTH: = 4.5

const SWIM_DEPTH: = 1.3

const SINK_SHARE: = 0.4

const BREATH_MAX: = 10.0
const BREATH_REFILL: = 3.0
const DROWN_DAMAGE: = 8.0

const WADE_FACTOR: = 0.75
const SWIM_FACTOR: = 0.55
const UNDER_FACTOR: = 0.45


const POOLS: = [
	[-360.0, 140.0, 22.0], [-250.0, 120.0, 16.0], [-130.0, 150.0, 20.0], [-300.0, 250.0, 28.0], 
	[-170.0, 290.0, 24.0], [-390.0, 300.0, 20.0], [-80.0, 320.0, 18.0], [-240.0, 340.0, 16.0], 
]

const ISLANDS: = [
	[-410.0, 90.0, 14.0], [-200.0, 200.0, 18.0], [-60.0, 250.0, 14.0], [-330.0, 320.0, 12.0], 
	[-110.0, 100.0, 10.0], [-420.0, 360.0, 10.0], 
]




const DOCK_ANGLES: = [0.6, 2.2, -0.9, 1.4, 3.6, -2.4, 0.3, 4.4]
const DOCK_SHORE: = 1.0
const DOCK_OUT: = 6.0
const DOCK_W: = 2.4
const DOCK_Y: = 0.4
const RAMP_L: = 2.2



static func dock(i: int) -> Dictionary:
	var pool: Array = POOLS[i]
	var c: = Vector2(pool[0], pool[1])
	var d: = Vector2(cos(DOCK_ANGLES[i]), sin(DOCK_ANGLES[i]))
	return {"a": c + d * (float(pool[2]) + DOCK_SHORE), "b": c + d * (float(pool[2]) - DOCK_OUT)}



static func on_dock(q: Vector2) -> bool:
	if EnvExtras.on_boardwalk(q):
		return true
	for i in POOLS.size():
		var d: = dock(i)
		var a: Vector2 = d.a
		var b: Vector2 = d.b
		var dir: = (b - a).normalized()
		var ext_a: = a - dir * RAMP_L
		var ext_b: = b + dir * RAMP_L
		if Geometry2D.get_closest_point_to_segment(q, ext_a, ext_b).distance_to(q) < DOCK_W / 2:
			return true
	return false


static func region_rect() -> Rect2:
	return Expansions.REGIONS[REGION]



static func depth_at(p: Vector3) -> float:
	var q: = Vector2(p.x, p.z)
	var r: = region_rect()
	if not (q.x >= r.position.x and q.x < r.end.x and q.y >= r.position.y and q.y < r.end.y):
		return 0.0

	if p.y > 0.2 and on_dock(q):
		return 0.0
	for pool in POOLS:
		var d: = q.distance_to(Vector2(pool[0], pool[1]))
		if d < pool[2] * SINK_SHARE:
			return SINK_DEPTH
		if d < pool[2]:
			return DEEP_DEPTH
	for isle in ISLANDS:
		if q.distance_to(Vector2(isle[0], isle[1])) < isle[2]:
			return 0.0
	return SHALLOW_DEPTH




static func state_at(p: Vector3, diving: = false) -> String:
	var d: = depth_at(p)
	if d <= 0.0:
		return "dry"
	if d < SWIM_DEPTH:
		return "wade"
	if d >= SINK_DEPTH or diving:
		return "under"
	return "swim"


static func move_factor(p: Vector3, diving: = false) -> float:
	match state_at(p, diving):
		"wade":
			return WADE_FACTOR
		"swim":
			return SWIM_FACTOR
		"under":
			return UNDER_FACTOR
	return 1.0


static func new_breath() -> Dictionary:
	return {"breath": BREATH_MAX, "drowning": false}



static func tick_breath(b: Dictionary, underwater: bool, delta: float) -> float:
	if underwater:
		var before: float = b.breath
		b.breath = maxf(0.0, before - delta)
		b.drowning = b.breath <= 0.0
		if not b.drowning:
			return 0.0

		var airless: = delta - (before - 0.0) if before < delta else delta
		return DROWN_DAMAGE * maxf(airless, 0.0)
	b.breath = minf(BREATH_MAX, float(b.breath) + delta * BREATH_REFILL)
	b.drowning = false
	return 0.0
