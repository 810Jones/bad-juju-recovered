class_name EnvLayout
extends RefCounted






const VILLAGE_ROAD_Z: = -260.0
const VILLAGE_ROAD_X: = Vector2(-430.0, -30.0)
const VILLAGE_ROAD_WIDTH: = 8.0

const TRACKS: = [
	[Vector2(-100, -196), Vector2(-100, -260)], 
	[Vector2(-340, -260), Vector2(-340, -318)], 
	[Vector2(-140, -260), Vector2(-140, -323)], 
]
const TRACK_WIDTH: = 5.0



const HOUSE_X0: = -320.0
const HOUSE_STEP: = 24.0
const OLD_HOUSE_X0: = -400.0
const OLD_HOUSE_STEP: = 40.0
const HOUSES_PER_SIDE: = 9

const NORTH_Z: = -277.0
const SOUTH_Z: = -243.0
const PLAN_CYCLE: = ["shack", "cabin", "shack_dark", "cabin_dark"]


const SITES: = {
	"hospital": {"title": "Mercy General Hospital", "short": "hospital", "region": "village", "rect": Rect2(-365, -360, 70, 40), "door": Vector3(-340, 0, -318.5)}, 
	"factory": {"title": "Halvorsen Machine Works", "short": "factory", "region": "village", "rect": Rect2(-170, -365, 60, 40), "door": Vector3(-140, 0, -323.5)}, 



	"police": {"title": "Town Police Station", "short": "police station", "region": "town", "rect": Rect2(170, 90, 44, 28), "door": Vector3(192, 0, 119.5)}, 
	"mall": {"title": "Riverside Mall", "short": "mall", "region": "mall", "rect": Rect2(150, -310, 140, 60), "door": Vector3(220, 0, -248.5)}, 
	"bowling": {"title": "Strike Zone Lanes", "short": "bowling alley", "region": "bowling", "rect": Rect2(275, 5, 50, 70), "door": Vector3(300, 0, 76.5)}, 
	"aquarium": {"title": "Blue Harbor Aquarium", "short": "aquarium", "region": "aquarium", "rect": Rect2(155, 245, 90, 50), "door": Vector3(200, 0, 296.5)}, 
}


const KEYS: = {
	"hospital": {"title": "hospital keycard", "house": "village_north_2", "local": Vector3(-2.0, 0.85, -1.0), "hint": "the doctor's shack, north side of the village street"}, 
	"factory": {"title": "factory gate pass", "house": "village_south_6", "local": Vector3(4.0, 0.85, 2.6), "hint": "the foreman's cabin, south side of the village street"}, 
}




static func short(site: String) -> String:
	return SITES[site].get("short", site)


static func village_entries() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for side in ["north", "south"]:
		for i in HOUSES_PER_SIDE:
			var plan_name: String = PLAN_CYCLE[(i + (1 if side == "south" else 0)) % PLAN_CYCLE.size()]
			var rot: = 0.0 if side == "north" else PI
			var pos: = Vector3(HOUSE_X0 + i * HOUSE_STEP, 0, NORTH_Z if side == "north" else SOUTH_Z)
			out.append({"id": "village_%s_%d" % [side, i], "zone": "village", "plan": EnvPlans.plan(plan_name), 
				"plan_name": plan_name, "transform": Transform3D(Basis(Vector3.UP, rot), pos), "rot_y": rot})
	return out


static func entry(id: String) -> Dictionary:
	for e in village_entries():
		if e.id == id:
			return e
	return {}



static func entry_rect(e: Dictionary) -> Rect2:
	var size: Vector2 = e.plan.size
	var t: Transform3D = e.transform
	var a: = t * Vector3( - size.x / 2, 0, - size.y / 2)
	var b: = t * Vector3(size.x / 2, 0, size.y / 2)
	return Rect2(Vector2(minf(a.x, b.x), minf(a.z, b.z)), Vector2(absf(a.x - b.x), absf(a.z - b.z)))


static func key_position(key: String) -> Vector3:
	var k: Dictionary = KEYS[key]
	var e: = entry(k.house)
	return e.transform * k.local



static func blocked(x: float, z: float, margin: = 3.0) -> bool:
	var q: = Vector2(x, z)
	for e in village_entries():
		if entry_rect(e).grow(margin + 3.0).has_point(q):
			return true
	for s in SITES.values():
		if (s.rect as Rect2).grow(margin + 4.0).has_point(q):
			return true
	if absf(z - VILLAGE_ROAD_Z) < VILLAGE_ROAD_WIDTH / 2 + margin and x > VILLAGE_ROAD_X.x - margin and x < VILLAGE_ROAD_X.y + margin:
		return true
	for t in TRACKS:
		if Geometry2D.get_closest_point_to_segment(q, t[0], t[1]).distance_to(q) < TRACK_WIDTH / 2 + margin:
			return true
	return false
