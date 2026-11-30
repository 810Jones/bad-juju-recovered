class_name Expansions
extends RefCounted















const ORDER: = ["forest", "village", "swamp", "town", "mall", "bowling", "aquarium"]
const WORLD: = Rect2(-440, -380, 800, 760)

const HALF: = 440.0
const OLD_WORLD: = Rect2(-440, -440, 880, 880)
const REGIONS: = {
	# About 250 x 185 m. Camp, the woods spawn, and the ruined school (gate included) all sit inside the seal.
	"forest": Rect2(-370, -145, 250, 185), 
	"village": Rect2(-440, -380, 420, 180), 
	"swamp": Rect2(-440, 60, 420, 320), 
	"town": Rect2(-20, -200, 260, 400), 
	"mall": Rect2(-20, -380, 380, 180), 
	"bowling": Rect2(240, -200, 120, 400), 
	"aquarium": Rect2(-20, 200, 380, 180), 
}

const WORLD_VERSION: = 2

const OLD_REGIONS: = {"village": Rect2(-440, -440, 420, 240), "mall": Rect2(-20, -440, 460, 240), 
	"aquarium": Rect2(-20, 200, 460, 240), "bowling": Rect2(240, -200, 200, 400), "swamp": Rect2(-440, 60, 420, 380)}

const SHRINK_SHIFT: = {"village": Vector2(0, 60), "mall": Vector2(0, 60), "aquarium": Vector2(0, -60), "bowling": Vector2(-40, 0)}
const TITLES: = {
	"forest": "Deep Forest", "village": "The Village", "swamp": "The Swamp", "town": "Town", 
	"mall": "The Mall", "bowling": "Bowling Alley", "aquarium": "The Aquarium", 
}

const UNLOCK_DAY: = {"village": 2, "swamp": 4, "town": 6, "mall": 9, "bowling": 12, "aquarium": 15}

const DEPTH_SPAN: = 40.0

const EDGE_STEP: = 20.0


static var unlocked: Array = ["forest"]
static var revision: = 0


static func reset(list: Array = []) -> void :
	unlocked = ["forest"]
	for name in ORDER:
		if name != "forest" and list.has(name) and unlocked.size() == ORDER.find(name):
			unlocked.append(name)
	revision += 1


static func is_unlocked(name: String) -> bool:
	return unlocked.has(name)



static func next_locked() -> String:
	return ORDER[unlocked.size()] if unlocked.size() < ORDER.size() else ""



static func unlock(name: String) -> bool:
	if name == "" or name != next_locked():
		return false
	unlocked.append(name)
	revision += 1
	return true



static func due_for_day(day: int) -> Array:
	var out: = []
	for name in ORDER.slice(unlocked.size()):
		if int(UNLOCK_DAY.get(name, 0)) <= day:
			out.append(name)
		else:
			break
	return out



static func shrink_point(p: Vector2) -> Vector2:
	for name in ["village", "mall", "aquarium", "bowling", "swamp"]:
		var old: Rect2 = OLD_REGIONS[name]
		if p.x >= old.position.x and p.x < old.end.x and p.y >= old.position.y and p.y < old.end.y:
			var q: Vector2 = p + SHRINK_SHIFT.get(name, Vector2.ZERO)
			var r: Rect2 = REGIONS[name]
			return Vector2(clampf(q.x, r.position.x + 1.0, r.end.x - 1.0), clampf(q.y, r.position.y + 1.0, r.end.y - 1.0))
	return p


static func region_at(p: Vector2) -> String:
	for name in ORDER:
		var r: Rect2 = REGIONS[name]
		if p.x >= r.position.x and p.x < r.end.x and p.y >= r.position.y and p.y < r.end.y:
			return name
	return ""


static func is_safe_2d(p: Vector2) -> bool:
	if MapLayout.SAFE_RECT.has_point(p):
		return true
	var name: = region_at(p)
	return name != "" and unlocked.has(name)


static func is_safe(p: Vector3) -> bool:
	return is_safe_2d(Vector2(p.x, p.z))



static func distance_out(p: Vector3) -> float:
	var q: = Vector2(p.x, p.z)
	if is_safe_2d(q):
		return 0.0
	var best: = _rect_distance(MapLayout.SAFE_RECT, q)
	for name in unlocked:
		best = minf(best, _rect_distance(REGIONS[name], q))
	return best


static func depth(p: Vector3) -> float:
	return clampf(distance_out(p) / DEPTH_SPAN, 0.0, 1.0)


static func _rect_distance(r: Rect2, q: Vector2) -> float:
	var dx: = maxf(maxf(r.position.x - q.x, q.x - r.end.x), 0.0)
	var dz: = maxf(maxf(r.position.y - q.y, q.y - r.end.y), 0.0)
	return Vector2(dx, dz).length()




static func boundary_segments() -> Array:
	var out: = []
	for name in unlocked:
		var r: Rect2 = REGIONS[name]
		var corners: = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for side in 4:
			var a: Vector2 = corners[side]
			var b: Vector2 = corners[(side + 1) % 4]
			var along: = (b - a).normalized()
			var outward: = Vector2(along.y, - along.x)
			var n: = maxi(1, int(ceil(a.distance_to(b) / EDGE_STEP)))
			for k in n:
				var p0: = a.lerp(b, float(k) / n)
				var p1: = a.lerp(b, float(k + 1) / n)
				var mid: = (p0 + p1) * 0.5
				if not is_safe_2d(mid + outward * 1.0) and is_safe_2d(mid - outward * 1.0):
					out.append([p0, p1])
	return out




static func ensure(run: Dictionary) -> void :
	var env: Dictionary = run.get("env", {}) if typeof(run.get("env", null)) == TYPE_DICTIONARY else {}
	var list: Array = env.get("unlocked", []) if typeof(env.get("unlocked", null)) == TYPE_ARRAY else []
	reset(list)
	env["unlocked"] = unlocked.duplicate()
	env["keys"] = env.get("keys", []) if typeof(env.get("keys", null)) == TYPE_ARRAY else []
	env["done"] = env.get("done", []) if typeof(env.get("done", null)) == TYPE_ARRAY else []
	EnvMissions.migrate(env)
	run["env"] = env
