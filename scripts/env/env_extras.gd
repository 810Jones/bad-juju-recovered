class_name EnvExtras
extends RefCounted


















const SEED: = 10202




const GROUND_KINDS: = {"natural_grass": 0.004, "ruined_grass": 0.0045, "dirt": 0.005}
const GROUND_TINT: = {"natural_grass": Color(0.78, 0.82, 0.72), "ruined_grass": Color(0.8, 0.76, 0.66), "dirt": Color(0.86, 0.82, 0.76)}
const GROUND: = [
	["natural_grass", "forest", Rect2(-430, -190, 160, 100), 7.0], 
	["natural_grass", "forest", Rect2(-430, -50, 160, 100), 7.0], 
	["ruined_grass", "forest", Rect2(-250, 22, 220, 36), 6.0], 
	["ruined_grass", "forest", Rect2(-262, -196, 100, 28), 6.0], 
	["dirt", "forest", Rect2(-352, -82, 24, 24), 5.0], 
	["dirt", "forest", Rect2(-338, -73, 102, 6), 5.0], 


	["natural_grass", "village", Rect2(-430, -236, 200, 30), 7.0], 
	["natural_grass", "village", Rect2(-120, -236, 90, 30), 7.0], 
	["ruined_grass", "village", Rect2(-290, -376, 120, 50), 6.0], 
	["ruined_grass", "village", Rect2(-110, -376, 80, 50), 6.0], 
	["dirt", "village", Rect2(-246, -356, 32, 32), 5.0], 
	["dirt", "forest", Rect2(-122, -184, 26, 6), 5.0], 
	["natural_grass", "swamp", Rect2(-212, 188, 24, 24), 6.0], 
	["dirt", "swamp", Rect2(-114, 92, 16, 16), 5.0], 
	["ruined_grass", "town", Rect2(40, -80, 40, 40), 6.0], 
	["dirt", "town", Rect2(48, -72, 24, 24), 5.0], 
]







const COT_SPAWN: = Vector3(-210, 0, 6)
const COT_ROT: = PI / 2
const COT_CLEAR: = 10.0


const WALK_IN: = ["DINER", "HARDWARE"]
const WALK_H: = 3.6
const WALK_DOOR: = 4.0
const WALK_THEME: = {"DINER": "fridge", "HARDWARE": "toolbox"}


const SHACK: = Vector3(-105, 0, 98)
const SHACK_SIZE: = Vector2(5.0, 4.0)
const SHACK_H: = 2.6
const SHACK_DOOR: = 1.6

const BOARDWALKS: = [[Vector2(-108, 54), Vector2(-108, 90)], [Vector2(-109, 109), Vector2(-116.0, 132.0)]]

const SUNKEN_POOL: = 2
const SUNKEN: = Vector3(-119.5, 0, 146.7)


const KEY_HOMES: = {"hospital": {"sign": "DR. HALE", "tarp": Color("d8d4c8"), "trim": Color("a32a22")}, 
	"factory": {"sign": "FOREMAN", "tarp": Color("c8641e"), "trim": Color("f2c94c")}}


const ARENAS: = {
	"village": {"center": Vector3(-230, 0, -340), "radius": 10.0, "kind": "retrieve"}, 
	"swamp": {"center": Vector3(-200, 0, 200), "radius": 10.0, "kind": "clear"}, 
	"town": {"center": Vector3(60, 0, -60), "radius": 10.0, "kind": "hold"}, 
}



const REGION_DOORS: = {"village": Vector3(-100, 0, -206), "swamp": Vector3(-120, 0, 66), "town": Vector3(-14, 0, 0)}

const LINKS: = [
	[Vector2(-338, -70), Vector2(-236, -70)], 
	[Vector2(-120, -182), Vector2(-100, -182)], [Vector2(-100, -182), Vector2(-100, -198)], 
]
const LINK_W: = 4.0


const ROAM_REGIONS: = ["village", "swamp", "town"]
const ROAM_PER_REGION: = 3





static func clear_of(x: float, z: float) -> bool:
	var q: = Vector2(x, z)
	if q.distance_to(Vector2(COT_SPAWN.x, COT_SPAWN.z)) < COT_CLEAR:
		return false
	for r in ARENAS:
		var a: Dictionary = ARENAS[r]
		if q.distance_to(Vector2(a.center.x, a.center.z)) < float(a.radius) + 4.0:
			return false
	if q.distance_to(Vector2(SHACK.x, SHACK.z)) < 6.0:
		return false
	for l in LINKS + BOARDWALKS:
		if Geometry2D.get_closest_point_to_segment(q, l[0], l[1]).distance_to(q) < LINK_W / 2 + 2.0:
			return false
	return true


static func on_boardwalk(q: Vector2) -> bool:
	for b in BOARDWALKS:
		var a: Vector2 = b[0]
		var e: Vector2 = b[1]
		var dir: = (e - a).normalized()
		if Geometry2D.get_closest_point_to_segment(q, a - dir * EnvWater.RAMP_L, e + dir * EnvWater.RAMP_L).distance_to(q) < EnvWater.DOCK_W / 2:
			return true
	return false


static func shack_rect() -> Rect2:
	return Rect2(SHACK.x - SHACK_SIZE.x / 2, SHACK.z - SHACK_SIZE.y / 2, SHACK_SIZE.x, SHACK_SIZE.y)



static func walk_in_door(s: Array) -> Vector3:
	var r: = EnvDressing.shop_rect(s)
	var side: float = s[1]
	return Vector3(r.get_center().x, 0, r.position.y if side > 0 else r.end.y)


static func walk_in_rects() -> Dictionary:
	var out: = {}
	for s in EnvDressing.SHOPS:
		if WALK_IN.has(s[2]):
			out[s[2]] = EnvDressing.shop_rect(s)
	return out




static func mix_roamers(points: Array[Vector3], rng: RandomNumberGenerator) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var spare: = 0
	for p in points:
		if Expansions.is_safe(p):
			out.append(p)
		else:
			spare += 1
	var open: = ROAM_REGIONS.filter( func(r): return Expansions.is_unlocked(r))
	var want: = {}
	for r in open:
		want[r] = ROAM_PER_REGION

	var need: = open.size() * ROAM_PER_REGION - spare
	while need > 0 and not out.is_empty():
		out.pop_back()
		need -= 1
		spare += 1
	for r in open:
		var a: Dictionary = ARENAS[r]
		for k in want[r]:
			if spare <= 0:
				break
			out.append(_region_point(r, a.center, rng))
			spare -= 1

	var tries: = 0
	while spare > 0 and tries < 200:
		tries += 1
		var p: = Vector3(rng.randf_range(MapLayout.SAFE_RECT.position.x + 10, MapLayout.SAFE_RECT.end.x - 10), 0, 
			rng.randf_range(MapLayout.SAFE_RECT.position.y + 10, MapLayout.SAFE_RECT.end.y - 10))
		if Roamers.too_close(p):
			continue
		out.append(p)
		spare -= 1
	return out



static func _region_point(r: String, c: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var rect: Rect2 = Expansions.REGIONS[r]
	for i in 60:
		var a: = rng.randf() * TAU
		var d: = rng.randf_range(14.0, 40.0)
		var p: = c + Vector3(cos(a) * d, 0, sin(a) * d)
		if rect.grow(-4.0).has_point(Vector2(p.x, p.z)) and EnvWater.depth_at(p) <= EnvWater.SHALLOW_DEPTH:
			return p
	return c + Vector3(float(ARENAS[r].radius) + 4.0, 0, 0)




static func build(world: Node) -> Node3D:
	var root: = Node3D.new()
	root.name = "EnvExtras"
	_ground(root)
	_cot(root)
	_links(root)
	_swamp(root)
	_key_homes(root)
	_arenas(root)
	return root


static func _plane(root: Node3D, r: Rect2, m: Material, y: float, node_name: String) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	var pm: = PlaneMesh.new()
	pm.size = r.size
	mi.mesh = pm
	mi.material_override = m
	mi.position = Vector3(r.get_center().x, y, r.get_center().y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = node_name
	root.add_child(mi)
	return mi


static func _ground(root: Node3D) -> void :
	var node: = Node3D.new()
	node.name = "Ground"
	root.add_child(node)
	var counts: = {}
	for i in GROUND.size():
		var g: Array = GROUND[i]
		var r: Rect2 = g[2]
		var mi: = _plane(node, r, EnvAssets.ground(g[0], r.size, g[3], GROUND_TINT[g[0]]), GROUND_KINDS[g[0]], "Ground_%s_%s_%d" % [g[0], g[1], i])
		mi.add_to_group("env_ground")
		mi.set_meta("kind", g[0])
		mi.set_meta("region", g[1])
		var k: = "%s/%s" % [g[1], g[0]]
		counts[k] = int(counts.get(k, 0)) + 1
	root.set_meta("ground", counts)


static func _cot(root: Node3D) -> void :
	var cot: = Node3D.new()
	cot.name = "SpawnCot"
	cot.position = COT_SPAWN + Vector3(0, 0, -1.2)
	cot.rotation.y = COT_ROT
	cot.add_to_group("bed")
	cot.set_meta("spawn", COT_SPAWN)
	root.add_child(cot)
	var frame: = EnvAssets.tinted("survival/bedroll-frame", Color(0.62, 0.56, 0.48))
	if frame == null:
		frame = EnvAssets.box(Vector3(0.8, 0.35, 2.0), Color("4a4a3a"))
	var fa: = frame.get_aabb()
	var s: = 2.0 / maxf(maxf(fa.size.x, fa.size.z), 0.01)
	cot.add_child(EnvAssets.instance("", frame, EnvDressing.stand(frame, Vector3.ZERO, 0.0, s), EnvAssets.NEAR))


	var pillow: Mesh = EnvAssets.box(Vector3(0.5, 0.12, 0.35), Color("6a5f4f"))
	var pa: = pillow.get_aabb()
	var ps: = 0.55 / maxf(maxf(pa.size.x, pa.size.z), 0.01)
	var top: = fa.size.y * s



	var mat: = MeshInstance3D.new()
	mat.name = "CotMattress"
	mat.mesh = EnvAssets.box(Vector3(fa.size.x * s * 0.95, 0.1, fa.size.z * s * 0.96), Color("4f5640"))
	mat.position = Vector3(0, top + 0.05, 0)
	cot.add_child(mat)
	top += 0.1
	var pmi: = EnvAssets.instance("", pillow, EnvDressing.stand(pillow, Vector3(0, top, fa.size.z * s * 0.36), 0.0, ps), EnvAssets.NEAR)
	pmi.name = "DirtyPillow"
	cot.add_child(pmi)

	var stain: = MeshInstance3D.new()
	stain.mesh = EnvAssets.box(Vector3(0.2, 0.01, 0.14), Color("3a3024"))
	stain.position = Vector3(0.05, top + pa.size.y * ps + 0.005, fa.size.z * s * 0.36)
	cot.add_child(stain)
	var lamp: = OmniLight3D.new()
	lamp.light_color = Color("ffcf8a")
	lamp.light_energy = 0.8
	lamp.omni_range = 5.0
	lamp.shadow_enabled = false
	lamp.position = Vector3(-0.9, 0.6, 0.9)
	cot.add_child(lamp)
	EnvDressing.scatter(root, "survival/barrel", [[COT_SPAWN + Vector3(-1.6, 0, -2.4), 0.4]], 0.9, EnvAssets.box(Vector3(0.6, 0.9, 0.6), Color("5a4a3a")), "CotBarrel", Color(0.6, 0.5, 0.42))


static func _strip(a: Vector2, b: Vector2, w: float) -> Array:
	var mid: = (a + b) * 0.5
	var d: = b - a
	return [Vector3(mid.x, 0, mid.y), Vector2(d.length() + w, w), atan2( - d.y, d.x)]


static func _links(root: Node3D) -> void :
	var node: = Node3D.new()
	node.name = "Links"
	root.add_child(node)
	for i in LINKS.size():
		var st: = _strip(LINKS[i][0], LINKS[i][1], LINK_W)
		var mi: = MeshInstance3D.new()
		var pm: = PlaneMesh.new()
		pm.size = st[1]
		mi.mesh = pm
		mi.material_override = EnvAssets.ground("dirt", st[1], 5.0, GROUND_TINT["dirt"])
		mi.position = st[0] + Vector3(0, 0.0055, 0)
		mi.rotation.y = st[2]
		mi.name = "Link%d" % i
		node.add_child(mi)
	for r in REGION_DOORS:
		var mk: = Marker3D.new()
		mk.name = "RegionDoor_" + r
		mk.position = REGION_DOORS[r]
		mk.add_to_group("env_region_door")
		mk.set_meta("region", r)
		node.add_child(mk)
	EnvDressing.scatter(node, "survival/signpost", [[COT_SPAWN + Vector3(4.0, 0, 2.5), 0.3], [Vector3(-118, 0, -186), 0.0]], 2.4, 
		EnvAssets.box(Vector3(0.15, 2.4, 0.15), Color("5a4a36")), "LinkSigns")



static func _wall(root: Node3D, size: Vector3, at: Vector3, m: Material) -> void :
	var mi: = MeshInstance3D.new()
	var bm: = BoxMesh.new()
	bm.size = size
	bm.material = m
	mi.mesh = bm
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = EnvAssets.FAR
	root.add_child(mi)
	var body: = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_to_group(World.NAV_GROUP)
	body.position = at
	var cs: = CollisionShape3D.new()
	var box: = BoxShape3D.new()
	box.size = size
	cs.shape = box
	body.add_child(cs)
	root.add_child(body)




static func _shell(root: Node3D, r: Rect2, h: float, door_w: float, door_south: bool, m: Material) -> void :
	var t: = 0.3
	var cx: = r.get_center().x
	for south in [false, true]:
		var z: = r.end.y if south else r.position.y
		if south == door_south:
			var seg: = (r.size.x - door_w) / 2
			_wall(root, Vector3(seg, h, t), Vector3(r.position.x + seg / 2, h / 2, z), m)
			_wall(root, Vector3(seg, h, t), Vector3(r.end.x - seg / 2, h / 2, z), m)
			_wall(root, Vector3(door_w, h - 2.3, t), Vector3(cx, 2.3 + (h - 2.3) / 2, z), m)
		else:
			_wall(root, Vector3(r.size.x, h, t), Vector3(cx, h / 2, z), m)
	for x in [r.position.x, r.end.x]:
		_wall(root, Vector3(t, h, r.size.y), Vector3(x, h / 2, r.get_center().y), m)


static func _marker(root: Node3D, at: Vector3, theme: String, node_name: String, prop: Node3D = null) -> LootMarker:
	var m: = LootMarker.new()
	m.tier = "common"
	m.theme = theme
	m.position = at
	m.name = node_name
	if prop:
		m.prop = prop
	root.add_child(m)
	return m




static func walk_in_shop(root: Node3D, s: Array) -> Node3D:
	var r: = EnvDressing.shop_rect(s)
	var side: float = s[1]
	var node: = Node3D.new()
	node.name = "WalkIn_%s" % str(s[2]).replace(" ", "_")
	node.add_to_group("env_walk_in")
	node.set_meta("rect", r)
	node.set_meta("door", walk_in_door(s))
	root.add_child(node)
	var wall_m: Material = BuildingMaterials.get_mat("brick")
	_shell(node, r, WALK_H, WALK_DOOR, side < 0, wall_m)
	_plane(node, r.grow(-0.15), EnvAssets.flat(Color("5a5650"), 0.8), 0.03, "Floor")

	var back: = r.end.y - 3.0 if side > 0 else r.position.y + 3.0
	_wall(node, Vector3(r.size.x * 0.5, 1.0, 0.8), Vector3(r.get_center().x - r.size.x * 0.15, 0.5, back), EnvAssets.flat(Color("6a4a30"), 0.8))
	var shelf: = EnvAssets.tinted("furniture/kitchenCabinet", Color(0.7, 0.66, 0.6))
	if shelf == null:
		shelf = EnvAssets.box(Vector3(1.0, 0.95, 0.6), Color("6a6056"))
	var xf: Array = []
	for k in 4:
		var z: = r.position.y + 2.0 + k * 2.2
		xf.append([Vector3(r.position.x + 0.6, 0, z), PI / 2])
		xf.append([Vector3(r.end.x - 0.6, 0, z), - PI / 2])
	EnvDressing.scatter(node, "furniture/kitchenCabinet", xf, 0.95, shelf, "Shelves", Color(0.7, 0.66, 0.6))
	var lat: = Vector3(r.end.x - 2.0, 0, back + (-1.4 if side > 0 else 1.4))
	_marker(node, lat, WALK_THEME.get(s[2], "shelf"), "WalkInLoot")
	return node


static func _swamp(root: Node3D) -> void :
	var node: = Node3D.new()
	node.name = "SwampExtras"
	root.add_child(node)
	var planks: = BuildingMaterials.get_mat("planks_weathered")

	var sr: = shack_rect()
	var shack: = Node3D.new()
	shack.name = "SwampShack"
	shack.add_to_group("env_shack")
	shack.set_meta("rect", sr)
	node.add_child(shack)
	_shell(shack, sr, SHACK_H, SHACK_DOOR, false, planks)
	var roof: = MeshInstance3D.new()
	roof.mesh = EnvAssets.box(Vector3(sr.size.x + 0.6, 0.08, sr.size.y + 0.6), Color("5a5650"))
	roof.position = Vector3(SHACK.x, SHACK_H + 0.1, SHACK.z)
	roof.rotation = Vector3(0.08, 0, 0.05)
	shack.add_child(roof)
	EnvDressing.scatter(shack, "survival/box", [[SHACK + Vector3(1.6, 0, 1.2), 0.4]], 0.6, EnvAssets.box(Vector3(0.6, 0.6, 0.6), Color("6a5236")), "ShackBox", Color(0.6, 0.55, 0.5))
	_marker(shack, SHACK + Vector3(-1.5, 0, 1.0), "shelf", "ShackLoot")

	for i in BOARDWALKS.size():
		_boardwalk(node, BOARDWALKS[i][0], BOARDWALKS[i][1], planks, "Boardwalk%d" % i)

	var car: = EnvAssets.tinted("car/sedan", Color(0.35, 0.36, 0.33))
	if car == null:
		car = EnvAssets.box(Vector3(1.8, 1.4, 4.2), Color("3a3c38"))
	var ca: = car.get_aabb()
	var cs: = 4.2 / maxf(maxf(ca.size.x, ca.size.z), 0.01)
	var wreck: = EnvAssets.instance("", car, EnvDressing.stand(car, SUNKEN + Vector3(0, EnvWater.SURFACE_Y - ca.size.y * cs - 0.1, 0), 0.7, cs, Vector3(0.12, 0, -0.2)), EnvAssets.NEAR)
	wreck.name = "SunkenCar"
	node.add_child(wreck)
	var prop: = Node3D.new()
	prop.name = "SunkenCarTrunk"
	prop.position = SUNKEN
	prop.set_meta("full_scale", 1.0)
	node.add_child(prop)
	var m: = _marker(node, SUNKEN, "stash", "SunkenCarLoot", prop)
	m.add_to_group("env_sunken_loot")


static func _boardwalk(root: Node3D, a: Vector2, b: Vector2, wood: Material, node_name: String) -> void :
	var dir: = (b - a).normalized()
	var length: = a.distance_to(b)
	var yaw: = atan2(dir.x, dir.y)
	var basis: = Basis(Vector3.UP, yaw)
	var mid: = (a + b) * 0.5
	var y: float = EnvWater.DOCK_Y
	var walk: = Node3D.new()
	walk.name = node_name
	walk.add_to_group("env_boardwalk")
	root.add_child(walk)
	var plank: = BoxMesh.new()
	plank.size = Vector3(EnvWater.DOCK_W, 0.08, 0.28)
	plank.material = wood
	var planks: Array = []
	var n: = int(length / 0.32)
	for k in n:
		var at: = a.lerp(b, (k + 0.5) / n)
		planks.append(Transform3D(basis * Basis(Vector3.UP, 0.02 * ((k * 5) % 3 - 1)), Vector3(at.x, y - 0.04, at.y)))
	EnvAssets.multi(walk, plank, planks, "Planks", EnvAssets.NEAR)
	var post: = EnvAssets.cyl(0.1, 1.2, Color("3b2c20"), 6)
	var posts: Array = []
	for k in int(length / 3.0) + 1:
		var at: = a.lerp(b, float(k) / maxf(int(length / 3.0), 1))
		for side: float in [-1.0, 1.0]:
			var off: = Vector2(dir.y, - dir.x) * side * (EnvWater.DOCK_W / 2 - 0.1)
			posts.append(Transform3D(Basis(), Vector3(at.x + off.x, y - 0.5, at.y + off.y)))
	EnvAssets.multi(walk, post, posts, "Posts", EnvAssets.NEAR)
	var body: = StaticBody3D.new()
	body.name = "Deck"
	body.collision_layer = 1
	body.add_to_group(World.NAV_GROUP)
	var deck: = CollisionShape3D.new()
	var box: = BoxShape3D.new()
	box.size = Vector3(EnvWater.DOCK_W, 0.2, length)
	deck.shape = box
	deck.transform = Transform3D(basis, Vector3(mid.x, y - 0.1, mid.y))
	body.add_child(deck)
	for end in [[a, -1.0], [b, 1.0]]:
		var p: Vector2 = end[0]
		var out: Vector2 = p + dir * float(end[1]) * (EnvWater.RAMP_L / 2)
		var ramp: = CollisionShape3D.new()
		var rb: = BoxShape3D.new()
		var slope: = atan2(y, EnvWater.RAMP_L)
		rb.size = Vector3(EnvWater.DOCK_W, 0.2, EnvWater.RAMP_L / cos(slope))
		ramp.shape = rb
		ramp.transform = Transform3D(basis * Basis(Vector3.RIGHT, slope * float(end[1])), Vector3(out.x, y / 2 - 0.1, out.y))
		body.add_child(ramp)
		var rm: = BoxMesh.new()
		rm.size = rb.size
		rm.material = wood
		var rmi: = MeshInstance3D.new()
		rmi.mesh = rm
		rmi.transform = ramp.transform
		rmi.visibility_range_end = EnvAssets.NEAR
		walk.add_child(rmi)
	walk.add_child(body)


static func _key_homes(root: Node3D) -> void :
	for k in KEY_HOMES:
		var e: = EnvLayout.entry(EnvLayout.KEYS[k].house)
		if e.is_empty():
			continue
		var spec: Dictionary = KEY_HOMES[k]
		var t: Transform3D = e.transform
		var size: Vector2 = e.plan.size
		var h: float = e.plan.get("height", 2.5)
		var node: = Node3D.new()
		node.name = "KeyHome_" + k
		node.add_to_group("env_key_home")
		node.set_meta("house", e.id)
		node.set_meta("site", k)
		node.transform = t
		root.add_child(node)

		var tarp: = MeshInstance3D.new()
		tarp.mesh = EnvAssets.box(Vector3(size.x * 0.7, 0.06, size.y * 0.6), spec.tarp)
		tarp.position = Vector3(0, h + 0.55, 0)
		tarp.rotation = Vector3(0.1, 0, 0.04)
		tarp.name = "Tarp"
		node.add_child(tarp)
		var trim: = MeshInstance3D.new()
		trim.mesh = EnvAssets.box(Vector3(size.x + 0.2, 0.25, 0.08), spec.trim)
		trim.position = Vector3(0, h - 0.2, size.y / 2 + 0.06)
		trim.name = "Trim"
		node.add_child(trim)
		var board: = MeshInstance3D.new()
		board.mesh = EnvAssets.box(Vector3(1.6, 0.5, 0.06), Color("3a2c20"))
		board.position = Vector3(0, 2.05, size.y / 2 + 2.2)
		node.add_child(board)
		var l: = Label3D.new()
		l.text = spec.sign
		l.font_size = 48
		l.pixel_size = 0.01
		l.outline_size = 8
		l.modulate = spec.trim
		l.position = Vector3(0, 2.05, size.y / 2 + 2.25)
		l.visibility_range_end = EnvAssets.MID
		node.add_child(l)
		var lamp: = MeshInstance3D.new()
		lamp.mesh = EnvAssets.box(Vector3(0.18, 0.26, 0.18), spec.trim)
		var lm: = StandardMaterial3D.new()
		lm.albedo_color = spec.trim
		lm.emission_enabled = true
		lm.emission = spec.trim
		lm.emission_energy_multiplier = 1.2
		lamp.material_override = lm
		lamp.position = Vector3(1.2, 2.2, size.y / 2 + 0.2)
		node.add_child(lamp)


static func _arenas(root: Node3D) -> void :
	for r in ARENAS:
		var a: Dictionary = ARENAS[r]
		var node: = Node3D.new()
		node.name = "JobArena_" + r
		node.position = a.center
		node.add_to_group("env_job_arena")
		node.set_meta("region", r)
		node.set_meta("kind", a.kind)
		node.set_meta("radius", a.radius)
		root.add_child(node)

		var cones: Array = []
		for k in 12:
			var ang: = TAU * k / 12.0
			cones.append([Vector3(cos(ang), 0, sin(ang)) * float(a.radius), ang])
		EnvDressing.scatter(node, "car/cone", cones, 0.7, EnvAssets.cyl(0.2, 0.7, Color("c8641e")), "Cones")
		var ring: = MeshInstance3D.new()
		var tm: = TorusMesh.new()
		tm.inner_radius = float(a.radius) - 0.25
		tm.outer_radius = float(a.radius)
		tm.rings = 48
		tm.ring_segments = 4
		ring.mesh = tm
		ring.scale = Vector3(1, 0.02, 1)
		ring.position.y = 0.02
		ring.material_override = EnvAssets.flat(Color("b8962e"), 0.6)
		node.add_child(ring)
		var l: = Label3D.new()
		l.text = "JOB: %s" % str(a.kind).to_upper()
		l.font_size = 64
		l.pixel_size = 0.01
		l.outline_size = 8
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.position = Vector3(0, 2.6, 0)
		l.visibility_range_end = EnvAssets.MID
		node.add_child(l)
