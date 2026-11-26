class_name EnvDressing
extends RefCounted









const SEED: = 10200

const STREET_Z: = 150.0
const STREET_X: = Vector2(156.0, 236.0)
const STREET_W: = 10.0
const SIDEWALK: = 3.0


const SHOPS: = [
	[164.0, -1, "PAWN SHOP", "commercial/building-a"], [222.0, -1, "LAUNDROMAT", "commercial/building-b"], 
	[165.0, 1, "DINER", "commercial/building-c"], [183.0, 1, "HARDWARE", "commercial/building-d"], 
	[201.0, 1, "PHARMACY", "commercial/building-e"], [219.0, 1, "VIDEO RENTAL", "commercial/building-f"], 
]
const SHOP_W: = 14.0

const SHOP_H: = 7.5
const OLD_SHOP_H: = 11.0

const VILLAGE_LAMP_STEP: = 28.0

const LIT_EVERY: = 2

const FLOATS_PER_POOL: = 4

const USED_MODELS: = [
	"survival/barrel", "survival/box", "survival/box-large", "survival/bucket", "survival/resource-planks", 
	"survival/signpost", "urban/pallet", "urban/planks", "urban/detail-dumpster-closed", "urban/detail-bench", 
	"urban/detail-barrier-strong-damaged", "car/debris-tire", "car/debris-door", "car/cone", "graveyard/hay-bale", 
	"graveyard/lightpost-single", "graveyard/debris-wood", "graveyard/trunk-long", "roads/light-curved", "roads/light-square", 
	"roads/road-sign-stop", "roads/road-sign-warning", "roads/road-sign-street", "roads/dumpster", "roads/construction-barrier", 
	"roads/construction-light", "roads/traffic-light", "roads/electricity-pole", "furniture/trashcan", 
	"car/sedan", "car/suv", "car/hatchback-sports", "car/van", "car/taxi", "car/truck", "car/delivery", "car/police", 
	"car/ambulance", "car/garbage-truck", "commercial/building-a", "commercial/building-b", "commercial/building-c", 
	"commercial/building-d", "commercial/building-e", "commercial/building-f", "commercial/detail-awning-wide", 
	"commercial/detail-parasol-a", "industrial/chimney-large", "industrial/chimney-medium", "industrial/detail-tank-large", 
	"industrial/detail-tank", "industrial/shipping-container-a", "industrial/shipping-container-b", "industrial/solar-panel-flat", 
	"nature/lily_large", "nature/lily_small", "nature/log", "nature/log_large", "nature/stump_old", "nature/stump_round", 
	"nature/plant_bush", "nature/plant_bushDetailed", "nature/grass_large", "nature/mushroom_redGroup", "nature/mushroom_tanGroup", 
	"nature/rock_largeA", "nature/rock_smallA", "nature/fence_planks", "pirate/barrel", "pirate/crate", "pirate/bottle", 
	"pirate/boat-row-small", "suburban/fence-low", 
]
const WRECK_MODELS: = ["car/sedan", "car/suv", "car/hatchback-sports", "car/van", "car/taxi", "car/truck", "car/delivery"]
const RUST: = Color(0.52, 0.44, 0.4)
const BURNT: = Color(0.22, 0.2, 0.19)


static var night_mats: Array = []
static var lamps: Array = []

static var floaters: Array = []
static var _window_mat: ShaderMaterial
static var _bulb: StandardMaterial3D


static func build(world: World) -> Node3D:
	var root: = Node3D.new()
	root.name = "EnvDressing"
	var rng: = RandomNumberGenerator.new()
	rng.seed = SEED
	_village(root, rng)
	_main_street(root, rng)
	_mall_lot(root, rng)
	_pools(root, rng)
	root.set_meta("missing_models", EnvAssets.missing.duplicate())
	return root





static func window_material() -> ShaderMaterial:
	if _window_mat == null:
		_window_mat = ShaderMaterial.new()
		_window_mat.shader = load("res://scripts/env/env_window.gdshader")
	return _window_mat



static func bulb_material() -> StandardMaterial3D:
	if _bulb == null:
		_bulb = StandardMaterial3D.new()
		_bulb.albedo_color = Color("f3e2b8")
		_bulb.emission_enabled = true
		_bulb.emission = Color("ffd08a")
		_bulb.emission_energy_multiplier = 0.0
		night_mats.append([_bulb, 3.0])
	return _bulb




static func stand(m: Mesh, at: Vector3, rot: float, s: float, tilt: = Vector3.ZERO) -> Transform3D:
	var a: = m.get_aabb()
	var b: = Basis(Vector3.UP, rot) * Basis.from_euler(tilt) * Basis.from_scale(Vector3.ONE * s)
	var c: = Vector3(a.position.x + a.size.x / 2, a.position.y, a.position.z + a.size.z / 2)
	return Transform3D(b, at - b * c)




static func scatter(root: Node3D, key: String, items: Array, size: float, fallback: Mesh, node_name: String, 
		tint: = Color.WHITE, by_len: = false, reach: = EnvAssets.NEAR, solid: = false) -> int:
	if items.is_empty():
		return 0
	var m: Mesh = EnvAssets.tinted(key, tint) if tint != Color.WHITE else EnvAssets.mesh(key)
	if m == null:
		m = fallback
	var a: = m.get_aabb()
	var s: = size / maxf(maxf(a.size.x, a.size.z) if by_len else a.size.y, 0.01)
	var xf: Array = []
	for it in items:
		var t: = stand(m, it[0], it[1], s, it[2] if it.size() > 2 else Vector3.ZERO)
		xf.append(t)
		if solid:
			EnvAssets.solid(root, m, t, true)
	EnvAssets.multi(root, m, xf, node_name, reach)
	return items.size()


static func _count(root: Node3D, key: String, n: int) -> void :
	root.set_meta(key, int(root.get_meta(key, 0)) + n)



static func _lamps(root: Node3D, key: String, spots: Array, h: float, node_name: String) -> void :
	var fallback: = EnvAssets.cyl(0.08, h, Color("3a3a36"))
	scatter(root, key, spots, h, fallback, node_name, Color(0.7, 0.7, 0.68), false, EnvAssets.MID)
	var bulbs: Array = []
	var sphere: = SphereMesh.new()
	sphere.radius = 0.22
	sphere.height = 0.44
	sphere.radial_segments = 8
	sphere.rings = 4
	sphere.material = bulb_material()
	for i in spots.size():
		var at: Vector3 = spots[i][0]
		var top: = at + Vector3(0, h - 0.35, 0)
		bulbs.append(Transform3D(Basis(), top))
		if i % LIT_EVERY == 0:
			var l: = OmniLight3D.new()
			l.light_color = Color("ffcf8a")
			l.light_energy = 0.0
			l.omni_range = 13.0
			l.shadow_enabled = false
			l.position = top - Vector3(0, 0.4, 0)
			l.visible = false
			root.add_child(l)
			lamps.append([l, 1.6])
	EnvAssets.multi(root, sphere, bulbs, node_name + "Bulbs", EnvAssets.MID)
	_count(root, "lamps", spots.size())



static func _wrecks(root: Node3D, rng: RandomNumberGenerator, spots: Array, node_name: String) -> void :
	var buckets: = {}
	for sp in spots:
		var key: String = WRECK_MODELS[rng.randi() % WRECK_MODELS.size()]
		var burnt: = rng.randf() < 0.3
		var bk: = "%s|%s" % [key, burnt]
		if not buckets.has(bk):
			buckets[bk] = [key, burnt, []]
		var tilt: = Vector3(rng.randf_range(-0.05, 0.05), 0, rng.randf_range(-0.07, 0.07))
		buckets[bk][2].append([sp[0], sp[1], tilt])
	var i: = 0
	for bk in buckets:
		var e: Array = buckets[bk]
		scatter(root, e[0], e[2], 4.6, EnvAssets.box(Vector3(1.9, 1.4, 4.4), Color("4a3a30")), "%s%d" % [node_name, i], 
			BURNT if e[1] else RUST, true, EnvAssets.MID, true)
		i += 1




static func _village(root: Node3D, rng: RandomNumberGenerator) -> void :
	var junk: = {"survival/barrel": [], "survival/box": [], "survival/box-large": [], "survival/bucket": [], 
		"car/debris-tire": [], "urban/pallet": [], "graveyard/hay-bale": [], "survival/resource-planks": [], "urban/planks": []}
	var decks: Array = []
	var posts: Array = []
	var roofs: Array = []
	var boxes: Array = []
	var flags: Array = []
	for e in EnvLayout.village_entries():
		var t: Transform3D = e.transform
		var size: Vector2 = e.plan.size

		var door_x: = -1.8 if str(e.plan_name).begins_with("shack") else -1.5
		var front: = size.y / 2

		decks.append(t * Transform3D(Basis(), Vector3(door_x, 0.06, front + 0.9)))
		for side: float in [-1.0, 1.0]:
			posts.append(t * Transform3D(Basis(), Vector3(door_x + side * 1.8, 1.25, front + 1.65)))
		roofs.append(t * Transform3D(Basis(Vector3.RIGHT, 0.12) * Basis(Vector3.FORWARD, rng.randf_range(-0.05, 0.05)), Vector3(door_x, 2.5, front + 0.9)))

		boxes.append(t * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)), Vector3(size.x / 2 - 0.6, 0.0, front + 4.3)))
		flags.append(rng.randf() < 0.5)

		for k in 3:
			var key: String = junk.keys()[rng.randi() % junk.size()]
			var local: = Vector3( - size.x / 2 - rng.randf_range(1.2, 2.4), 0, rng.randf_range( - front + 0.5, front - 0.5)) if k < 2\
			else Vector3(rng.randf_range( - size.x / 2 + 0.5, size.x / 2 - 3.0), 0, - front - rng.randf_range(1.2, 2.4))
			var tilt: = Vector3(0, 0, 1.2) if key == "urban/planks" else Vector3.ZERO
			junk[key].append([t * local, e.rot_y + rng.randf() * TAU, tilt])
	var wood: = BuildingMaterials.get_mat("planks_weathered")
	var deck: = BoxMesh.new()
	deck.size = Vector3(4.0, 0.12, 1.8)
	deck.material = wood
	EnvAssets.multi(root, deck, decks, "Porches", EnvAssets.NEAR)
	var post: = BoxMesh.new()
	post.size = Vector3(0.14, 2.5, 0.14)
	post.material = wood
	EnvAssets.multi(root, post, posts, "PorchPosts", EnvAssets.NEAR)
	var roof: = BoxMesh.new()
	roof.size = Vector3(4.4, 0.08, 2.2)
	roof.material = BuildingMaterials.get_mat("planks_grey")
	EnvAssets.multi(root, roof, roofs, "PorchRoofs", EnvAssets.NEAR)
	_count(root, "porches", decks.size())
	_mailboxes(root, boxes, flags)
	var fall: = {"survival/barrel": [1.0, Color("5a4a3a")], "survival/box": [0.6, Color("6a5236")], "survival/box-large": [1.0, Color("6a5236")], 
		"survival/bucket": [0.4, Color("5a5a56")], "car/debris-tire": [0.7, Color("1c1c1c")], "urban/pallet": [1.2, Color("7a6040")], 
		"graveyard/hay-bale": [1.3, Color("8a7a44")], "survival/resource-planks": [1.6, Color("6a5236")], "urban/planks": [2.0, Color("6a5236")]}
	for key in junk:
		var by_len: bool = key in ["car/debris-tire", "urban/pallet", "graveyard/hay-bale", "survival/resource-planks", "urban/planks"]
		var n: = scatter(root, key, junk[key], fall[key][0], EnvAssets.box(Vector3(0.6, 0.6, 0.6), fall[key][1]), 
			"Junk_" + key.get_file(), RUST.lightened(0.3), by_len)
		_count(root, "junk", n)

	var spots: Array = []
	var x: = EnvLayout.HOUSE_X0 + VILLAGE_LAMP_STEP / 2
	var k: = 0
	while x < EnvLayout.VILLAGE_ROAD_X.y - 10:
		var side: = -1.0 if k % 2 == 0 else 1.0
		var at: = Vector3(x, 0, EnvLayout.VILLAGE_ROAD_Z + side * (EnvLayout.VILLAGE_ROAD_WIDTH / 2 + 1.2))
		if _track_clear(at, 6.0):
			spots.append([at, 0.0 if side < 0 else PI])
		x += VILLAGE_LAMP_STEP
		k += 1
	_lamps(root, "graveyard/lightpost-single", spots, 4.2, "VillageLamps")
	var cars: Array = []
	for xx: float in [-382.0, -306.0, -250.0, -186.0, -122.0, -66.0]:
		var side: = 1.0 if int(xx) % 3 == 0 else -1.0
		var at: = Vector3(xx + rng.randf_range(-4, 4), 0, EnvLayout.VILLAGE_ROAD_Z + side * 2.2)
		if _track_clear(at, 8.0):
			cars.append([at, PI / 2 + rng.randf_range(-0.35, 0.35)])
	_wrecks(root, rng, cars, "VillageWrecks")
	_count(root, "wrecks", cars.size())
	root.set_meta("village_wrecks", cars.size())

	var sign_at: = Vector3(-94.0, 0, EnvLayout.VILLAGE_ROAD_Z + 7.0)
	scatter(root, "survival/signpost", [[sign_at, -0.3]], 2.4, EnvAssets.box(Vector3(0.15, 2.4, 0.15), Color("5a4a36")), "VillageSign")
	_label(root, "PINE HOLLOW", sign_at + Vector3(0, 2.6, 0), 0.0, 72)
	var warn: Array = []
	for t in EnvLayout.TRACKS.slice(1):
		var end: Vector2 = t[1]
		warn.append([Vector3(end.x + 4.0, 0, end.y + 8.0), 0.0])
	scatter(root, "roads/road-sign-warning", warn, 2.6, EnvAssets.box(Vector3(0.6, 2.6, 0.1), Color("b8962e")), "SiteWarnings", Color.WHITE, false, EnvAssets.MID)
	_count(root, "signs", warn.size() + 1)


static func _track_clear(at: Vector3, margin: float) -> bool:
	for t in EnvLayout.TRACKS:
		if Geometry2D.get_closest_point_to_segment(Vector2(at.x, at.z), t[0], t[1]).distance_to(Vector2(at.x, at.z)) < EnvLayout.TRACK_WIDTH / 2 + margin:
			return false
	return true



static func _mailboxes(root: Node3D, xforms: Array, flags: Array) -> void :
	var post: = EnvAssets.box(Vector3(0.1, 1.1, 0.1), Color("4a3a2a"))
	var box: = EnvAssets.box(Vector3(0.28, 0.26, 0.5), Color("5a5f5a"))
	var flag: = EnvAssets.box(Vector3(0.03, 0.18, 0.1), Color("8a2a20"))
	var a: Array = []
	var b: Array = []
	var c: Array = []
	for i in xforms.size():
		var t: Transform3D = xforms[i]
		a.append(t * Transform3D(Basis(), Vector3(0, 0.55, 0)))
		b.append(t * Transform3D(Basis(Vector3.FORWARD, 0.06 * (i % 3 - 1)), Vector3(0, 1.2, 0)))
		if flags[i]:
			c.append(t * Transform3D(Basis(), Vector3(0.16, 1.32, 0.12)))
	EnvAssets.multi(root, post, a, "MailboxPosts", EnvAssets.NEAR)
	EnvAssets.multi(root, box, b, "Mailboxes", EnvAssets.NEAR)
	if not c.is_empty():
		EnvAssets.multi(root, flag, c, "MailboxFlags", EnvAssets.NEAR)
	_count(root, "mailboxes", xforms.size())


static func _label(root: Node3D, text: String, at: Vector3, rot_y: float, px: = 96, c: = Color("e8e0c8")) -> Label3D:
	var l: = Label3D.new()
	l.text = text
	l.font_size = px
	l.pixel_size = 0.01
	l.outline_size = 10
	l.modulate = c
	l.position = at
	l.rotation.y = rot_y
	l.visibility_range_end = EnvAssets.MID
	root.add_child(l)
	return l




static func shop_rect(s: Array) -> Rect2:
	var side: float = s[1]
	var front: = STREET_Z + side * (STREET_W / 2 + SIDEWALK)
	var depth: = 12.0
	var z0: = front if side > 0 else front - depth
	return Rect2(float(s[0]) - SHOP_W / 2, z0, SHOP_W, depth)


static func street_rect() -> Rect2:
	return Rect2(STREET_X.x, STREET_Z - STREET_W / 2, STREET_X.y - STREET_X.x, STREET_W)


static func _main_street(root: Node3D, rng: RandomNumberGenerator) -> void :
	var street: = Node3D.new()
	street.name = "MainStreet"
	root.add_child(street)
	var r: = street_rect()
	_plane(street, r, EnvAssets.ground("asphalt", r.size, 6.0, Color("8f8e9c")), 0.012)
	for side: float in [-1.0, 1.0]:
		var w: = Rect2(r.position.x, (r.position.y - SIDEWALK) if side < 0 else r.end.y, r.size.x, SIDEWALK)
		_plane(street, w, EnvAssets.ground("asphalt", w.size, 3.0, Color("b5b2aa")), 0.016)

	var dash: = EnvAssets.box(Vector3(2.0, 0.01, 0.15), Color("b8962e"))
	var dashes: Array = []
	var x: = r.position.x + 2.0
	while x < r.end.x - 1.0:
		dashes.append(Transform3D(Basis(), Vector3(x, 0.02, STREET_Z)))
		x += 5.0
	EnvAssets.multi(street, dash, dashes, "CentreLine", EnvAssets.NEAR)

	var built: = 0
	for s in SHOPS:
		var m: = EnvAssets.tinted(s[3], Color(0.78, 0.74, 0.7))
		var rect: = shop_rect(s)
		var rot: = 0.0 if float(s[1]) < 0 else PI
		var at: = Vector3(rect.get_center().x, 0, rect.get_center().y)
		if m == null:
			m = EnvAssets.box(Vector3(SHOP_W, 8.0, 12.0), Color("6a6056"))
		var a: = m.get_aabb()
		var sc: = minf(SHOP_W / maxf(a.size.x, 0.01), minf(12.0 / maxf(a.size.z, 0.01), SHOP_H / maxf(a.size.y, 0.01)))
		var t: = stand(m, at, rot, sc)
		if EnvExtras.WALK_IN.has(s[2]):
			EnvExtras.walk_in_shop(street, s)
			sc = EnvExtras.WALK_H / maxf(a.size.y, 0.01)
		else:
			var mi: = MeshInstance3D.new()
			mi.name = "Shop_%s" % str(s[2]).replace(" ", "_")
			mi.mesh = m
			mi.transform = t
			mi.visibility_range_end = EnvAssets.FAR
			street.add_child(mi)
			var body: = EnvAssets.solid(street, m, t, true, 0.95)
			body.name = mi.name + "_Body"
			body.set_meta("shop_rect", rect)
		var face: = STREET_Z + float(s[1]) * (STREET_W / 2 + SIDEWALK)
		var front: = Vector3(at.x, 0, face)
		_label(street, s[2], front + Vector3(0, minf(a.size.y * sc, SHOP_H) * 0.55, - float(s[1]) * 0.2), rot, 110, Color("f2e6c8"))
		scatter(street, "commercial/detail-awning-wide", [[front + Vector3(0, 2.8, - float(s[1]) * 0.6), rot]], 8.0, 
			EnvAssets.box(Vector3(8.0, 0.2, 1.4), Color("7a2a24")), "Awning_%d" % built, Color(0.8, 0.75, 0.72), true, EnvAssets.MID)
		built += 1
	root.set_meta("shops", built)

	var lamp_spots: Array = []
	x = r.position.x + 6.0
	var k: = 0
	while x < r.end.x - 4.0:
		var side: = -1.0 if k % 2 == 0 else 1.0
		var at: = Vector3(x, 0, STREET_Z + side * (STREET_W / 2 + 0.6))
		if Vector2(at.x, at.z).distance_to(Vector2(192, 119.5)) > 8.0:
			lamp_spots.append([at, PI / 2 if side < 0 else - PI / 2])
		x += 12.0
		k += 1
	_lamps(street, "roads/light-curved", lamp_spots, 5.5, "StreetLamps")
	var bins: Array = []
	for s in SHOPS:
		var rect: = shop_rect(s)
		bins.append([Vector3(rect.position.x + 1.0, 0, STREET_Z + float(s[1]) * (STREET_W / 2 + 1.8)), rng.randf() * TAU])
	scatter(street, "furniture/trashcan", bins, 1.0, EnvAssets.cyl(0.3, 1.0, Color("3a3d3a")), "Bins", Color(0.75, 0.75, 0.72))
	var bags: Array = []
	for i in 10:
		bags.append(Transform3D(Basis().scaled(Vector3(1.0, 0.7, 1.0) * rng.randf_range(0.8, 1.2)), 
			Vector3(rng.randf_range(r.position.x + 4, r.end.x - 4), 0.2, STREET_Z + (1.0 if i % 2 == 0 else -1.0) * (STREET_W / 2 + rng.randf_range(0.8, 2.6)))))
	var bag: = SphereMesh.new()
	bag.radius = 0.35
	bag.height = 0.6
	bag.radial_segments = 8
	bag.rings = 4
	bag.material = EnvAssets.flat(Color("17181a"), 0.4)
	EnvAssets.multi(street, bag, bags, "TrashBags", EnvAssets.NEAR)
	scatter(street, "roads/dumpster", [[Vector3(174.0, 0, STREET_Z + 22.0), 0.0], [Vector3(228.0, 0, STREET_Z - 22.0), PI]], 1.6, 
		EnvAssets.box(Vector3(2.0, 1.4, 1.2), Color("2f4a3a")), "Dumpsters", Color(0.8, 0.8, 0.8), false, EnvAssets.NEAR, true)
	scatter(street, "roads/road-sign-stop", [[Vector3(r.position.x + 1.0, 0, STREET_Z + STREET_W / 2 + 1.0), PI / 2], [Vector3(r.end.x - 1.0, 0, STREET_Z - STREET_W / 2 - 1.0), - PI / 2]], 
		2.6, EnvAssets.box(Vector3(0.6, 2.6, 0.1), Color("8a2a20")), "StopSigns", Color.WHITE, false, EnvAssets.MID)
	scatter(street, "roads/road-sign-street", [[Vector3(r.position.x + 1.0, 0, STREET_Z - STREET_W / 2 - 1.0), 0.0]], 
		2.8, EnvAssets.box(Vector3(0.6, 2.8, 0.1), Color("2a5a3a")), "StreetSign", Color.WHITE, false, EnvAssets.MID)
	_label(street, "MAIN ST", Vector3(r.position.x + 1.0, 3.1, STREET_Z - STREET_W / 2 - 1.0), 0.0, 64, Color("e8f0e8"))
	_count(root, "signs", 3)
	var cars: Array = []
	for cx: float in [170.0, 196.0, 214.0, 230.0]:
		cars.append([Vector3(cx + rng.randf_range(-2, 2), 0, STREET_Z + rng.randf_range(-2.2, 2.2)), rng.randf_range(-0.6, 0.6) + (PI / 2 if int(cx) % 2 == 0 else - PI / 2)])
	_wrecks(street, rng, cars, "StreetWrecks")
	_count(root, "wrecks", cars.size())


static func _plane(root: Node3D, r: Rect2, m: Material, y: float) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	var pm: = PlaneMesh.new()
	pm.size = r.size
	pm.material = m
	mi.mesh = pm
	mi.position = Vector3(r.get_center().x, y, r.get_center().y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	return mi




static func _mall_lot(root: Node3D, rng: RandomNumberGenerator) -> void :
	var lot: Rect2 = EnvLandmarks.MALL_LOT
	var cars: Array = []
	for row: float in [-1.0, 1.0]:
		for k in 17:
			if rng.randf() < 0.45:
				var at: = Vector3(lot.position.x + 9.75 + k * 7.5, 0, lot.get_center().y + row * 8.0)
				cars.append([at, (0.0 if row < 0 else PI) + rng.randf_range(-0.12, 0.12)])

	cars.append([Vector3(lot.position.x + 40.0, 0, lot.get_center().y + 0.5), 1.1])
	cars.append([Vector3(lot.position.x + 96.0, 0, lot.get_center().y - 0.5), -0.6])
	_wrecks(root, rng, cars, "MallWrecks")
	root.set_meta("mall_wrecks", cars.size())

	var spots: Array = []
	for k in 4:
		spots.append([Vector3(lot.position.x + 20.0 + k * 33.0, 0, lot.get_center().y), 0.0])
	_lamps(root, "roads/light-square", spots, 7.0, "LotLamps")




static func swamp_plants(root: Node3D) -> void :
	var rng: = RandomNumberGenerator.new()
	rng.seed = SEED + 40
	var r: = EnvWater.region_rect()
	var lilies: Array = []
	var small: Array = []
	var logs: Array = []
	var stumps: Array = []
	for i in 2600:
		var p: = Vector3(rng.randf_range(r.position.x + 3, r.end.x - 3), 0, rng.randf_range(r.position.y + 3, r.end.y - 3))
		var st: = EnvWater.state_at(p)
		if st == "dry":
			continue
		var on_road: = false
		for road in MapLayout.ROADS:
			if Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), road[0], road[1]).distance_to(Vector2(p.x, p.z)) < MapLayout.ROAD_WIDTH:
				on_road = true
		if on_road or MapLayout.SAFE_RECT.grow(4).has_point(Vector2(p.x, p.z)):
			continue
		var roll: = rng.randf()
		var at: = Vector3(p.x, EnvWater.SURFACE_Y + 0.012, p.z)
		if roll < 0.45:
			lilies.append([at, rng.randf() * TAU])
		elif roll < 0.8:
			small.append([at, rng.randf() * TAU])
		elif roll < 0.9 and st == "wade":
			logs.append([Vector3(p.x, EnvWater.SURFACE_Y - 0.12, p.z), rng.randf() * TAU, Vector3(0, 0, rng.randf_range(-0.08, 0.08))])
		elif st == "wade":
			stumps.append([Vector3(p.x, EnvWater.SURFACE_Y - 0.3, p.z), rng.randf() * TAU])
	var pad: = EnvAssets.cyl(0.6, 0.02, Color("3f5a2c"), 10)
	scatter(root, "nature/lily_large", lilies, 1.4, pad, "LilyPads", Color(0.6, 0.66, 0.5), true)
	scatter(root, "nature/lily_small", small, 0.8, pad, "LilyPadsSmall", Color(0.6, 0.66, 0.5), true)
	scatter(root, "nature/log_large", logs, 3.2, EnvAssets.cyl(0.25, 3.0, Color("3b2c20")), "SunkenLogs", Color(0.5, 0.45, 0.38), true)
	scatter(root, "nature/stump_old", stumps, 1.1, EnvAssets.cyl(0.35, 1.0, Color("3b2c20")), "Stumps", Color(0.5, 0.45, 0.38))

	var bushes: Array = []
	var shrooms: Array = []
	var rocks: Array = []
	var fallen: Array = []
	for isle in EnvWater.ISLANDS:
		for k in 9:
			var a: = rng.randf() * TAU
			var d: = rng.randf_range(0.2, 0.85) * float(isle[2])
			var at: = Vector3(isle[0] + cos(a) * d, EnvWater.SURFACE_Y - 0.06, isle[1] + sin(a) * d)
			match k % 4:
				0, 1:
					bushes.append([at, rng.randf() * TAU])
				2:
					shrooms.append([at, rng.randf() * TAU])
				3:
					rocks.append([at, rng.randf() * TAU])
		fallen.append([Vector3(isle[0] + float(isle[2]) * 0.3, EnvWater.SURFACE_Y - 0.05, isle[1]), rng.randf() * TAU])
	scatter(root, "nature/plant_bushDetailed", bushes, 1.4, EnvAssets.box(Vector3(1, 1, 1), Color("3a4a2a")), "IsleBushes", Color(0.5, 0.56, 0.42))
	scatter(root, "nature/mushroom_tanGroup", shrooms, 0.35, EnvAssets.box(Vector3(0.3, 0.3, 0.3), Color("8a7a5a")), "Mushrooms", Color(0.8, 0.75, 0.65))
	scatter(root, "nature/rock_smallA", rocks, 0.6, EnvAssets.box(Vector3(0.6, 0.4, 0.6), Color("4a4a44")), "IsleRocks", Color(0.6, 0.6, 0.55))
	scatter(root, "graveyard/trunk-long", fallen, 4.0, EnvAssets.cyl(0.3, 4.0, Color("3b2c20")), "FallenTrunks", Color(0.55, 0.5, 0.42), true)
	root.set_meta("lilies", lilies.size() + small.size())
	root.set_meta("lily_points", (lilies + small).map( func(it): return it[0]))
	root.set_meta("swamp_props", logs.size() + stumps.size() + bushes.size() + shrooms.size() + rocks.size() + fallen.size())




static func _pools(root: Node3D, rng: RandomNumberGenerator) -> void :
	var pools: = Node3D.new()
	pools.name = "Pools"
	root.add_child(pools)
	var kinds: = [["pirate/barrel", 0.9, false], ["pirate/crate", 0.8, false], ["urban/planks", 2.0, true], ["pirate/bottle", 0.35, false], 
		["graveyard/debris-wood", 1.4, true]]
	var floats: = 0
	var loot: = 0
	for i in EnvWater.POOLS.size():
		var pool: Array = EnvWater.POOLS[i]
		var c: = Vector3(pool[0], 0, pool[1])
		var rad: float = pool[2]
		for k in FLOATS_PER_POOL:
			var e: Array = kinds[(i + k) % kinds.size()]
			var a: = rng.randf() * TAU
			var d: = rng.randf_range(rad * EnvWater.SINK_SHARE + 1.5, rad - 1.5)
			var m: = EnvAssets.tinted(e[0], Color(0.6, 0.55, 0.48))
			if m == null:
				m = EnvAssets.box(Vector3(0.8, 0.5, 0.8), Color("5a4630"))
			var aa: = m.get_aabb()
			var s: float = float(e[1]) / maxf(maxf(aa.size.x, aa.size.z) if e[2] else aa.size.y, 0.01)
			var at: = c + Vector3(cos(a) * d, EnvWater.SURFACE_Y - aa.size.y * s * 0.35, sin(a) * d)
			var mi: = EnvAssets.instance("", m, stand(m, at, rng.randf() * TAU, s, Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2))), EnvAssets.NEAR)
			pools.add_child(mi)
			floaters.append([mi, mi.position.y, rng.randf() * TAU, 0.06])
			floats += 1

		var la: = float(i) * 2.4 + 0.7
		var ld: = lerpf(rad * EnvWater.SINK_SHARE, rad, 0.6)
		var lat: = c + Vector3(cos(la) * ld, 0, sin(la) * ld)
		var prop: = Node3D.new()
		prop.name = "FloatingLoot%d" % i
		prop.position = lat
		prop.set_meta("full_scale", 1.0)
		var cm: = EnvAssets.tinted("pirate/crate", Color(0.7, 0.62, 0.5))
		if cm == null:
			cm = EnvAssets.box(Vector3(0.9, 0.7, 0.9), Color("6a5236"))
		var cs: = 0.9 / maxf(cm.get_aabb().size.y, 0.01)
		var crate: = EnvAssets.instance("", cm, stand(cm, Vector3(0, EnvWater.SURFACE_Y - 0.25, 0), la, cs), EnvAssets.NEAR)
		prop.add_child(crate)
		pools.add_child(prop)
		floaters.append([crate, crate.position.y, la, 0.05])
		var marker: = LootMarker.new()
		marker.tier = "common"
		marker.theme = "stash"
		marker.position = lat
		marker.prop = prop
		marker.name = "FloatingLootMarker%d" % i
		pools.add_child(marker)
		loot += 1
		_dock(pools, i)

	var big: Array = EnvWater.POOLS[3]
	scatter(pools, "pirate/boat-row-small", [[Vector3(big[0] + big[2] * 0.7, EnvWater.SURFACE_Y - 0.55, big[1] - 3.0), 0.8, Vector3(0.15, 0, 0.25)]], 4.0, 
		EnvAssets.box(Vector3(1.4, 0.6, 4.0), Color("4a3a2a")), "SunkenBoat", Color(0.55, 0.5, 0.42), true)
	root.set_meta("floaters", floats)
	root.set_meta("floating_loot", loot)
	root.set_meta("docks", EnvWater.POOLS.size())




static func _dock(root: Node3D, i: int) -> void :
	var d: Dictionary = EnvWater.dock(i)
	var a: Vector2 = d.a
	var b: Vector2 = d.b
	var dir: = (b - a).normalized()
	var length: = a.distance_to(b)
	var yaw: = atan2(dir.x, dir.y)
	var basis: = Basis(Vector3.UP, yaw)
	var mid: = (a + b) * 0.5
	var y: float = EnvWater.DOCK_Y
	var dock: = Node3D.new()
	dock.name = "Dock%d" % i
	root.add_child(dock)
	var wood: = BuildingMaterials.get_mat("planks_weathered")

	var plank: = BoxMesh.new()
	plank.size = Vector3(EnvWater.DOCK_W, 0.08, 0.28)
	plank.material = wood
	var planks: Array = []
	var n: = int(length / 0.32)
	for k in n:
		var at: = a.lerp(b, (k + 0.5) / n)
		planks.append(Transform3D(basis * Basis(Vector3.UP, 0.02 * ((k * 7) % 3 - 1)), Vector3(at.x, y - 0.04, at.y)))
	EnvAssets.multi(dock, plank, planks, "Planks", EnvAssets.NEAR)

	var post: = EnvAssets.cyl(0.1, 1.4, Color("3b2c20"), 6)
	var posts: Array = []
	for k in int(length / 2.0) + 1:
		var at: = a.lerp(b, float(k) / maxf(int(length / 2.0), 1))
		for side: float in [-1.0, 1.0]:
			var off: = Vector2(dir.y, - dir.x) * side * (EnvWater.DOCK_W / 2 - 0.1)
			posts.append(Transform3D(Basis(), Vector3(at.x + off.x, y - 0.6, at.y + off.y)))
	EnvAssets.multi(dock, post, posts, "Posts", EnvAssets.NEAR)

	var body: = StaticBody3D.new()
	body.name = "DockBody"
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
		dock.add_child(rmi)
	dock.add_child(body)

	var rail: = EnvAssets.box(Vector3(0.06, 1.2, 0.06), Color("5a5a56"))
	var rails: Array = []
	for side: float in [-1.0, 1.0]:
		var off: Vector2 = Vector2(dir.y, - dir.x) * side * 0.35
		rails.append(Transform3D(Basis(), Vector3(b.x + off.x + dir.x * 0.1, y + 0.2, b.y + off.y + dir.y * 0.1)))
	EnvAssets.multi(dock, rail, rails, "Ladder", EnvAssets.NEAR)
	_lamps(dock, "graveyard/lightpost-single", [[Vector3(a.x + dir.y * 1.6, 0, a.y - dir.x * 1.6), yaw]], 3.2, "DockLamp")
