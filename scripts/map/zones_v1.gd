extends RefCounted









const SPAWN: = Vector3(-340, 0, -70)
const AXIS: = Vector3(0, 0, 1)
const ORDER: = ["barren", "deep_forest", "overgrown", "puddles", "flooded"]

const TITLES: = {"barren": "Barren Woods", "deep_forest": "Forest", "overgrown": "Overgrown Forest", 
	"puddles": "Rain Puddles", "flooded": "Flooded Swamp"}


const BORDERS: = [-118.0, -8.0, 22.0, 44.0]
const BLEND: = [14.0, 10.0, 8.0, 8.0]



const NARROW: = 0.6
const LANE: = Rect2(-400, -200, 162, 400)

const LANE_FADE: = 24.0

const BARREN: = Rect2(-400, -200, 114, 82)
const BARREN_X_BLEND: = 12.0


const GAS_W: = 14.0
const GAS_SOFT: = 3.0
const GAS_OUT: = 6.0
const GAS_DPS: = 4.0
const GAS_OPEN_Z: = -128.0

const DENSE_STEP: = 5.0
const DENSE_FILL: = 0.9
const DENSE_MIN_GAP: = 2.0
const DENSE_SEED: = 9241

const MENU_CLEAR: = 30.0
const OMJ_CAMP: = Vector2(-250, -70)



const PROFILES: = {
	"barren": {"fog": 0.5, "light": 0.32, "tint": Color(0.3, 0.34, 0.44), "rain": 0.0, "wet": 0.15, "mist": 0.55, "night": 1.0}, 
	"deep_forest": {"fog": 0.8, "light": 0.78, "tint": Color(0.46, 0.52, 0.46), "rain": 0.15, "wet": 0.3, "mist": 0.2, "night": 0.0}, 
	"overgrown": {"fog": 0.68, "light": 0.66, "tint": Color(0.46, 0.53, 0.47), "rain": 0.5, "wet": 0.6, "mist": 0.4, "night": 0.0}, 
	"puddles": {"fog": 0.58, "light": 0.6, "tint": Color(0.5, 0.55, 0.54), "rain": 0.75, "wet": 0.85, "mist": 0.6, "night": 0.0}, 
	"flooded": {"fog": 0.45, "light": 0.55, "tint": Color(0.55, 0.6, 0.6), "rain": 0.9, "wet": 1.0, "mist": 0.9, "night": 0.0}, 
}
const NEUTRAL: = {"fog": 1.0, "light": 1.0, "tint": Color(0.55, 0.58, 0.62), "rain": 0.0, "wet": 0.0, "mist": 0.0, "night": 0.0}





const SLOTS: = {
	"barren": [["pickup", -376, -150, 20], ["pickup", -316, -172, 110], ["pickup", -347, -132, 250], 
		["helicopter", -367, -176, 35], ["helicopter", -311, -142, 300], ["wagon", -343, -160, 75]], 
	"deep_forest": [["pickup", -316, -40, 160], ["pickup", -375, -96, 60], ["pickup", -299, -104, 300], 
		["helicopter", -384, -55, 10], ["helicopter", -314, -16, 200], ["tower", -378, -24, 0]], 
	"overgrown": [["pickup", -382, 6, 80], ["pickup", -315, 12, 210], ["pickup", -359, -2, 330], 
		["helicopter", -371, 17, 140], ["helicopter", -297, 2, 50], ["temple", -340, 10, 180]], 
	"puddles": [["pickup", -388, 31, 30], ["pickup", -323, 37, 120], ["pickup", -285, 31, 260], 
		["helicopter", -359, 39, 95], ["helicopter", -305, 25, 315]], 
	"flooded": [["pickup", -377, 52, 200], ["pickup", -316, 55, 20], ["pickup", -265, 92, 140], 
		["helicopter", -352, 96, 250], ["helicopter", -299, 80, 65]], 
}

const SLOT_CLEAR: = {"pickup": 6.0, "helicopter": 9.0, "wagon": 6.0, "temple": 12.0, "tower": 9.0}

const SLOT_SCENES: = {
	"pickup": "res://scenes/props/loot_pickup_truck.tscn", 
	"helicopter": "res://scenes/props/loot_crashed_heli.tscn", 
	"wagon": "res://scenes/props/loot_broken_wagon.tscn", 
	"temple": "res://scenes/map/temple.tscn", 
	"tower": "res://scenes/map/tower_station.tscn", 
	"tree_backpack": "res://scenes/props/loot_tree_backpack.tscn", 
}


const WAGON_GAS: = 2
const WAGON_EXTRAS: = ["ammo", "medicine", "scrap"]
const WAGON_SEED: = 7717



const CAPS: = {
	"high": {"bones": 140, "vines": 1400, "moss": 500, "bushes": 500, "gas_motes": 180, "mist_layers": 3, "gas_walls": 40, "lights": 2, "ripple_layers": 2, 
		"vis_dead": 170.0, "vis_small": 60.0, "vis_vines": 70.0, "vis_motes": 130.0}, 
	"low": {"bones": 50, "vines": 420, "moss": 220, "bushes": 200, "gas_motes": 60, "mist_layers": 2, "gas_walls": 40, "lights": 0, "ripple_layers": 1, 
		"vis_dead": 120.0, "vis_small": 35.0, "vis_vines": 45.0, "vis_motes": 90.0}, 
}

const DEAD_STEP: = 6.0
const DEAD_FILL: = 0.7
const DEAD_MAX: = 420

static var test_low: = ""


static func low_quality() -> bool:
	if test_low == "low":
		return true
	if test_low == "high":
		return false

	return Platform.is_mobile_os() or OS.has_feature("web") or OS.get_cmdline_user_args().has("--map-low")


static func caps(low: bool) -> Dictionary:
	return CAPS["low" if low else "high"]




static func _s(i: int, z: float) -> float:
	return smoothstep(BORDERS[i] - BLEND[i], BORDERS[i] + BLEND[i], z)




static func weights(p: Vector3) -> Dictionary:
	var w: = {}
	var n: = ORDER.size()
	for k in n:
		var hi: = 1.0 if k == 0 else _s(k - 1, p.z)
		var lo: = 0.0 if k == n - 1 else _s(k, p.z)
		w[ORDER[k]] = maxf(0.0, hi - lo)
	var bx: = 1.0 - smoothstep(BARREN.end.x - BARREN_X_BLEND, BARREN.end.x + BARREN_X_BLEND, p.x)
	bx *= smoothstep(BARREN.position.x - BARREN_X_BLEND, BARREN.position.x + BARREN_X_BLEND * 0.5, p.x)
	var moved: float = w.barren * (1.0 - bx)
	w.barren -= moved
	w.deep_forest += moved
	return w


static func zone_at(p: Vector3) -> String:
	var w: = weights(p)
	var best: = ""
	var bw: = -1.0
	for k in ORDER:
		if w[k] > bw:
			bw = w[k]
			best = k
	return best



static func axis_t(p: Vector3) -> float:
	return (p - SPAWN).dot(AXIS)



static func influence(p: Vector3) -> float:
	var fx: = 1.0 - smoothstep(LANE.end.x, LANE.end.x + LANE_FADE, p.x)
	fx *= smoothstep(LANE.position.x - LANE_FADE, LANE.position.x, p.x)
	var fz: = smoothstep(LANE.position.y - LANE_FADE, LANE.position.y, p.z)
	return fx * fz



static func profile(p: Vector3) -> Dictionary:
	var w: = weights(p)
	var f: = influence(p)
	var out: = {}
	for key in NEUTRAL:
		var v = Color(0, 0, 0, 0) if NEUTRAL[key] is Color else 0.0
		for k in ORDER:
			v += PROFILES[k][key] * w[k]
		out[key] = NEUTRAL[key].lerp(v, f) if v is Color else lerpf(NEUTRAL[key], v, f)
	return out





static func gas_amount(p: Vector3) -> float:
	var q: = Vector2(p.x, p.z)
	if q.x < BARREN.position.x or q.x > BARREN.end.x + GAS_OUT or q.y < BARREN.position.y or q.y > BARREN.end.y:
		return 0.0
	var d: = minf(q.x - BARREN.position.x, q.y - BARREN.position.y)
	if q.y <= GAS_OPEN_Z:
		d = minf(d, absf(BARREN.end.x - q.x) if q.x <= BARREN.end.x else 0.0)
	elif q.x > BARREN.end.x:
		return 0.0
	return 1.0 - smoothstep(GAS_W - GAS_SOFT, GAS_W, d)


static func in_gas(p: Vector3) -> bool:
	return gas_amount(p) >= 0.5


static func gas_dps(p: Vector3) -> float:
	return GAS_DPS if in_gas(p) else 0.0





static func slots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var counters: = {}
	for zone in ORDER:
		for s in SLOTS[zone]:
			var kind: String = s[0]
			var n: int = int(counters.get(kind, 0))
			counters[kind] = n + 1
			var pos: = Vector3(float(s[1]), 0.0, float(s[2]))
			out.append({"id": "%s_%s_%d" % [zone, kind, n], "zone": zone, "kind": kind, "pos": pos, 
				"yaw": deg_to_rad(float(s[3])), "seed": slot_seed(pos), "variant": n})
	return out



static func slot_seed(pos: Vector3) -> int:
	return WAGON_SEED * 1000003 + int(round(pos.x)) * 7919 + int(round(pos.z)) * 104729


static func near_slot(x: float, z: float) -> bool:
	var q: = Vector2(x, z)
	for zone in SLOTS:
		for s in SLOTS[zone]:
			if q.distance_to(Vector2(float(s[1]), float(s[2]))) < float(SLOT_CLEAR[s[0]]):
				return true
	return false



static func wagon_loot(seed_: int) -> Array:
	var rng: = RandomNumberGenerator.new()
	rng.seed = seed_
	var extra: String = WAGON_EXTRAS[rng.randi() % WAGON_EXTRAS.size()]
	return [["fuel", WAGON_GAS], [extra, 8 if extra == "ammo" else 1]]




static func _hash01(x: float, z: float) -> float:
	var h: = sin(x * 12.9898 + z * 78.233) * 43758.5453
	return h - floorf(h)




static func reshape_forest(pts: Array[Vector3], region: Rect2, ok: Callable) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var grid: = {}
	for p in pts:
		var w: = weights(Vector3(p.x, 0, p.z))
		if w.barren > 0.02 and w.barren >= _hash01(p.x, p.z):
			continue
		if near_slot(p.x, p.z):
			continue
		out.append(p)
		_grid_add(grid, p)
	var rng: = RandomNumberGenerator.new()
	rng.seed = DENSE_SEED
	var inner: = region.grow(-3.0)
	var z: float = BORDERS[0] - BLEND[0] + DENSE_STEP / 2
	var z_end: float = BORDERS[1] + BLEND[1] * 2.0
	while z < z_end:
		var x: = inner.position.x + DENSE_STEP / 2
		while x < inner.end.x:
			var px: = x + rng.randf_range( - DENSE_STEP * 0.4, DENSE_STEP * 0.4)
			var pz: = z + rng.randf_range( - DENSE_STEP * 0.4, DENSE_STEP * 0.4)
			var s: = rng.randf_range(0.85, 1.4)
			var roll: = rng.randf()
			x += DENSE_STEP
			var w: = weights(Vector3(px, 0, pz))
			# Fill the whole forest rect, including the old town-overlap on the east.
			# influence() stays as it is (night gas uses it) and is not applied here.
			var fill: float = DENSE_FILL * (w.deep_forest + 0.5 * w.overgrown)
			if roll >= fill or not inner.has_point(Vector2(px, pz)):
				continue
			if Vector2(px, pz).distance_to(OMJ_CAMP) < MENU_CLEAR or near_slot(px, pz):
				continue
			if _grid_near(grid, px, pz, DENSE_MIN_GAP) or not ok.call(px, pz):
				continue
			var np: = Vector3(px, s, pz)
			out.append(np)
			_grid_add(grid, np)
		z += DENSE_STEP
	return out


static func _grid_add(grid: Dictionary, p: Vector3) -> void :
	var k: = Vector2i(floori(p.x / 4.0), floori(p.z / 4.0))
	if not grid.has(k):
		grid[k] = []
	grid[k].append(Vector2(p.x, p.z))


static func _grid_near(grid: Dictionary, x: float, z: float, r: float) -> bool:
	var c: = Vector2i(floori(x / 4.0), floori(z / 4.0))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for q in grid.get(c + Vector2i(dx, dz), []):
				if (q as Vector2).distance_to(Vector2(x, z)) < r:
					return true
	return false




static func dead_tree_points(ok: Callable) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var rng: = RandomNumberGenerator.new()
	rng.seed = DENSE_SEED + 1
	var r: = BARREN.grow_individual(0, 0, BARREN_X_BLEND, BLEND[0])
	var z: = r.position.y + 3.0
	while z < r.end.y:
		var x: = r.position.x + 3.0
		while x < r.end.x:
			var px: = x + rng.randf_range( - DEAD_STEP * 0.4, DEAD_STEP * 0.4)
			var pz: = z + rng.randf_range( - DEAD_STEP * 0.4, DEAD_STEP * 0.4)
			var s: = rng.randf_range(0.8, 1.5)
			var roll: = rng.randf()
			x += DEAD_STEP
			var w: = weights(Vector3(px, 0, pz))
			if roll >= DEAD_FILL * w.barren or near_slot(px, pz) or not ok.call(px, pz):
				continue
			if out.size() < DEAD_MAX:
				out.append(Vector3(px, s, pz))
		z += DEAD_STEP
	return out





const TEMPLE_HOLE: = Rect2(-4.0, 3.5, 8.0, 2.5)

const SHAFT_HOLE: = Rect2(6.5, -1.0, 1.6, 6.0)
const TEMPLE_HOLES: Array[Rect2] = [TEMPLE_HOLE, SHAFT_HOLE]

const SHAFT_BOX: = Rect2(6.5, -6.6, 3.9, 13.2)

const TEMPLE_HALF: = 7.2
const TEMPLE_DEPTH: = 14.0

const GUARD_ROOM: = 5.4

const GUARD_PER_LEVEL: = {"low": [1, 2, 2, 3], "high": [2, 2, 4, 4]}
const GUARD_CAP: = {"low": 8, "high": 12}

const GUARD_RANGE: = 60.0

const STRUCTURE_THEMES: = {"temple": {"common": "shelf", "rare": "gun_locker"}, "tower_station": {"common": "toolbox", "rare": "gun_locker"}}

const BACKPACK_ZONES: = ["deep_forest", "overgrown"]
const BACKPACK_PER_ZONE: = 5
const BACKPACK_GAP: = 22.0
const BACKPACK_SLOT_GAP: = 14.0



static func temple_rect(local: Rect2, at: Vector3, yaw: float) -> Rect2:
	var b: = Basis(Vector3.UP, yaw)
	var out: = Rect2()
	var first: = true
	for c in [local.position, Vector2(local.end.x, local.position.y), Vector2(local.position.x, local.end.y), local.end]:
		var w: Vector3 = at + b * Vector3(c.x, 0.0, c.y)
		if first:
			out = Rect2(w.x, w.z, 0.0, 0.0)
			first = false
		else:
			out = out.expand(Vector2(w.x, w.z))
	return out



static func temple_underground(at: Vector3) -> AABB:
	return AABB(at + Vector3( - TEMPLE_HALF, - TEMPLE_DEPTH, - TEMPLE_HALF), Vector3(TEMPLE_HALF * 2.0, TEMPLE_DEPTH + 0.6, TEMPLE_HALF * 2.0))



static func temple_underground_boxes(at: Vector3, yaw: float = 0.0) -> Array[AABB]:
	var sr: = temple_rect(SHAFT_BOX, at, yaw)
	return [temple_underground(at), AABB(Vector3(sr.position.x, at.y - TEMPLE_DEPTH, sr.position.y), Vector3(sr.size.x, TEMPLE_DEPTH + 0.6, sr.size.y))]




static func guard_plan(spots: Array, low_path: bool, day: int) -> Array[Dictionary]:
	var per: Array = GUARD_PER_LEVEL["low" if low_path else "high"]
	var cap: int = GUARD_CAP["low" if low_path else "high"]
	var by_level: = {}
	for sp in spots:
		var lv: int = int(sp.level)
		if not by_level.has(lv):
			by_level[lv] = []
		by_level[lv].append(sp.pos)
	var out: Array[Dictionary] = []

	var levels: Array = by_level.keys()
	levels.sort()
	levels.reverse()
	for lv in levels:
		var spots_lv: Array = by_level[lv]
		var want: int = int(per[mini(int(lv), per.size() - 1)])
		for i in want:
			if out.size() >= cap:
				break
			var base: Vector3 = spots_lv[i % spots_lv.size()]
			var ring: int = i / spots_lv.size()
			var a: float = 2.39996 * float(i) + float(lv)
			var off: = Vector3(cos(a), 0.0, sin(a)) * (0.0 if ring == 0 else 1.1)
			var kind: = "walker"
			if int(lv) >= 2 and i % 2 == 1:
				kind = "runner"
			if int(lv) >= 3 and i == want - 1 and day >= 6:
				kind = "brute"
			out.append({"kind": kind, "pos": base + off, "level": int(lv)})
	return out




static func backpack_slots(trees: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var fixed: Array[Vector2] = []
	for s in slots():
		fixed.append(Vector2(s.pos.x, s.pos.z))
	for zone in BACKPACK_ZONES:
		var picked: Array[Vector2] = []
		for t in trees:
			if picked.size() >= BACKPACK_PER_ZONE:
				break
			var p: = Vector3(t.x, 0.0, t.z)
			if zone_at(p) != zone or float(weights(p)[zone]) < 0.85 or influence(p) < 0.9:
				continue
			var q: = Vector2(t.x, t.z)
			if q.distance_to(Vector2(SPAWN.x, SPAWN.z)) < 10.0 or q.distance_to(OMJ_CAMP) < MENU_CLEAR:
				continue
			var clash: = false
			for f in fixed:
				clash = clash or q.distance_to(f) < BACKPACK_SLOT_GAP
			for f in picked:
				clash = clash or q.distance_to(f) < BACKPACK_GAP
			if clash:
				continue
			picked.append(q)

			var a: float = _hash01(t.x * 0.37, t.z * 0.61) * TAU
			var dir: = Vector3(sin(a), 0.0, cos(a))
			var pos: Vector3 = p + dir * (0.45 + 0.25 * float(t.y))
			var n: int = picked.size() - 1
			out.append({"id": "%s_tree_backpack_%d" % [zone, n], "zone": zone, "kind": "tree_backpack", "pos": pos, 
				"yaw": a, "seed": slot_seed(pos), "variant": n, "tree": p})
	return out
