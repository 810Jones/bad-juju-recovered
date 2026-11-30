class_name EnvNature
extends RefCounted









const SEED: = 7331
const TRUNK_R: = 0.32
const TRUNK_H: = 4.0

const FOREST_STEP: = 4.5
const FOREST_FILL: = 0.92
const VILLAGE_STEP: = 8.0
const VILLAGE_FILL: = 0.55
const SWAMP_STEP: = 11.0
const SWAMP_FILL: = 0.5

const SAFE_STRIP: = 24.0
const SAFE_EDGE: = 14.0

# Walk lane (forest floor, no dirt mesh). 5.5 m clear between trunk
# surfaces at TRUNK_R, so keep trunks 3.1 m off the wobbling centreline.
const LANE_HALF: = 3.1
const LANE_WOBBLE: = 2.0
const SPAWN_CLEAR: = 22.0
const SCHOOL_AT: = Vector2(-322, 22)
const SCHOOL_CLEAR: = 12.0
const SCHOOL_GATE: = Vector2(-322, 40)





static func forest_points(world: World) -> Array[Vector3]:
	var keep: = _keepouts()
	var ok: = func(x: float, z: float) -> bool:
		return _forest_ok(world, keep, x, z)
	var pts: = _grid(Expansions.REGIONS["forest"], FOREST_STEP, FOREST_FILL, SEED, ok)


	return preload("res://scripts/map/zones_v1.gd").reshape_forest(pts, Expansions.REGIONS["forest"], ok)


static func village_points() -> Array[Vector3]:
	return _grid(Expansions.REGIONS["village"], VILLAGE_STEP, VILLAGE_FILL, SEED + 1, func(x: float, z: float) -> bool:
		return not EnvLayout.blocked(x, z, 3.0) and not _near_road(x, z, 4.0) and EnvExtras.clear_of(x, z))


static func swamp_points() -> Array[Vector3]:
	return _grid(Expansions.REGIONS["swamp"], SWAMP_STEP, SWAMP_FILL, SEED + 2, func(x: float, z: float) -> bool:
		if _near_road(x, z, 3.0) or MapLayout.SAFE_RECT.grow(4).has_point(Vector2(x, z)) or not EnvExtras.clear_of(x, z):
			return false
		for pool in EnvWater.POOLS:
			if Vector2(x, z).distance_to(Vector2(pool[0], pool[1])) < pool[2] + 1.5:
				return false

		for i in EnvWater.POOLS.size():
			var d: = EnvWater.dock(i)
			if Vector2(x, z).distance_to(d.a) < 6.0:
				return false
		return true)


static func _grid(r: Rect2, step: float, fill: float, seed_: int, ok: Callable) -> Array[Vector3]:
	var rng: = RandomNumberGenerator.new()
	rng.seed = seed_
	var out: Array[Vector3] = []
	var inner: = r.grow(-3.0)
	var z: = inner.position.y
	while z < inner.end.y:
		var x: = inner.position.x
		while x < inner.end.x:
			var px: = x + rng.randf_range( - step * 0.4, step * 0.4)
			var pz: = z + rng.randf_range( - step * 0.4, step * 0.4)
			var s: = rng.randf_range(0.8, 1.35)
			var grow: = rng.randf() < fill
			if grow and inner.has_point(Vector2(px, pz)) and ok.call(px, pz):
				out.append(Vector3(px, s, pz))
			x += step
		z += step
	return out


# Town keep-outs stay off inside the sealed forest (the town, roads,
# warehouse, radio and old base are not loaded). Camp, the spawn grove,
# the school clearing, loot slots and the walk lane still stay open.
static func _forest_ok(_world: World, keep: Array, x: float, z: float) -> bool:
	var q: = Vector2(x, z)
	if on_walk_lane(x, z):
		return false
	for k in keep:
		if q.distance_to(k[0]) < k[1]:
			return false
	return true


static var _lane_pts: PackedVector2Array = PackedVector2Array()


static func lane_points() -> PackedVector2Array:
	if not _lane_pts.is_empty():
		return _lane_pts
	var Z = preload("res://scripts/map/zones_v1.gd")
	_lane_pts = PackedVector2Array()
	_append_lane_leg(_lane_pts, Vector2(Z.SPAWN.x, Z.SPAWN.z), Z.OMJ_CAMP, 0.6)
	_append_lane_leg(_lane_pts, Z.OMJ_CAMP, SCHOOL_GATE, 2.1)
	return _lane_pts


static func _append_lane_leg(out: PackedVector2Array, a: Vector2, b: Vector2, phase: float) -> void :
	var n: = maxi(2, int(a.distance_to(b) / 4.0))
	var dir: = (b - a).normalized()
	var perp: = Vector2( - dir.y, dir.x)
	var start: = 0 if out.is_empty() else 1
	for i in range(start, n + 1):
		var t: = float(i) / float(n)
		var fade: = sin(t * PI)
		var wob: = sin(t * PI * 2.0 + phase) * LANE_WOBBLE * fade
		out.append(a.lerp(b, t) + perp * wob)


static func on_walk_lane(x: float, z: float) -> bool:
	var q: = Vector2(x, z)
	var pts: = lane_points()
	for i in pts.size() - 1:
		if Geometry2D.get_closest_point_to_segment(q, pts[i], pts[i + 1]).distance_to(q) < LANE_HALF:
			return true
	return false


static func _near_road(x: float, z: float, margin: float) -> bool:
	var q: = Vector2(x, z)
	for r in MapLayout.ROADS:
		if Geometry2D.get_closest_point_to_segment(q, r[0], r[1]).distance_to(q) < MapLayout.ROAD_WIDTH / 2 + margin:
			return true
	return false




static func _keepouts() -> Array:
	var out: = []
	var Z = preload("res://scripts/map/zones_v1.gd")
	out.append([Z.OMJ_CAMP, Z.MENU_CLEAR])
	out.append([Vector2(Z.SPAWN.x, Z.SPAWN.z), SPAWN_CLEAR])
	out.append([SCHOOL_AT, SCHOOL_CLEAR])
	for zone in Z.SLOTS:
		for s in Z.SLOTS[zone]:
			out.append([Vector2(float(s[1]), float(s[2])), float(Z.SLOT_CLEAR[s[0]])])
	return out




# Pine grid points, undergrowth, and forest-floor patch. The patch follows the shrunk forest rect.
# With the Poly Haven set present (EnvPolyhaven) the trees, ring, ground cover and floor use it;
# otherwise the old fir/bush build below runs unchanged. Rollback: git tag pre-polyhaven-world.
static func build_forest(world: World) -> Node3D:
	var root: = Node3D.new()
	root.name = "DeepForest"
	var pts: = forest_points(world)
	_trees(root, pts, "pine")
	if EnvPolyhaven.available():
		var belt_ph: Rect2 = Expansions.REGIONS["forest"]
		var ring: = EnvPolyhaven.ring_points(belt_ph)
		root.set_meta("ph_trees", EnvPolyhaven.plant_trees(root, pts, ring))
		root.set_meta("ph_ring", ring.size())
		var keep: = _keepouts()
		root.set_meta("ph_cover", EnvPolyhaven.plant_cover(root, pts, func(x: float, z: float) -> bool:
			return _forest_ok(world, keep, x, z)))
		_ph_floor(root, belt_ph.grow(EnvPolyhaven.RING_OUT))
		root.add_child(EnvForestLoot.build(world, pts))
		root.set_meta("tree_count", pts.size())
		root.set_meta("trees", pts)
		return root

	var rng: = RandomNumberGenerator.new()
	rng.seed = SEED + 10
	var bushes: Array[Transform3D] = []
	for p in pts:
		if rng.randf() < 0.6:
			var off: = Vector3(rng.randf_range(-2.5, 2.5), 0, rng.randf_range(-2.5, 2.5))
			var s: = rng.randf_range(0.6, 1.3)
			bushes.append(Transform3D(Basis().scaled(Vector3(s * 1.4, s * 0.8, s * 1.4)), Vector3(p.x, 0.35 * s, p.z) + off))
	var bush: = EnvAssets.tinted("nature/plant_bushLarge", Color(0.45, 0.55, 0.42))
	if bush:

		var k: = 1.6 / maxf(bush.get_aabb().size.x, 0.01)
		bushes.assign(bushes.map( func(t: Transform3D): return Transform3D(t.basis.scaled(Vector3.ONE * k), Vector3(t.origin.x, 0.0, t.origin.z))))
		EnvAssets.multi(root, bush, bushes, "Undergrowth", EnvAssets.NEAR)
	else:
		_multi(root, _sphere(0.8, Color("24361f")), bushes, "Undergrowth", false)
	var belt: Rect2 = Expansions.REGIONS["forest"]
	_tex_patch(root, belt, "forest_floor", 6.0, Color("537c69"), Color("232c1c"), 0.003)
	root.add_child(EnvForestLoot.build(world, pts))
	root.set_meta("tree_count", pts.size())
	root.set_meta("trees", pts)
	return root


static func build_village(_world: World) -> Node3D:
	var root: = Node3D.new()
	root.name = "VillageGrounds"
	var pts: = village_points()
	_trees(root, pts, "oak")

	var dirt: = Color("5a4a36")
	var road: = Rect2(EnvLayout.VILLAGE_ROAD_X.x, EnvLayout.VILLAGE_ROAD_Z - EnvLayout.VILLAGE_ROAD_WIDTH / 2, 
		EnvLayout.VILLAGE_ROAD_X.y - EnvLayout.VILLAGE_ROAD_X.x, EnvLayout.VILLAGE_ROAD_WIDTH)
	_tex_patch(root, road, "dirt", 5.0, Color("e7e5db"), dirt, 0.0035)
	for t in EnvLayout.TRACKS:
		var a: Vector2 = t[0]
		var b: Vector2 = t[1]
		var r: = Rect2(a, Vector2.ZERO).expand(b).grow_individual(EnvLayout.TRACK_WIDTH / 2, 0, EnvLayout.TRACK_WIDTH / 2, 0) if a.x == b.x else Rect2(a, Vector2.ZERO).expand(b).grow_individual(0, EnvLayout.TRACK_WIDTH / 2, 0, EnvLayout.TRACK_WIDTH / 2)
		_tex_patch(root, r, "dirt", 5.0, Color("e7e5db"), dirt, 0.0035)
	_tex_patch(root, Expansions.REGIONS["village"], "grass_ground", 8.0, Color("6d808e"), Color("3e4434"), 0.002)

	var fence: Array[Transform3D] = []
	for e in EnvLayout.village_entries():
		var t: Transform3D = e.transform
		var depth: float = e.plan.size.y
		for k in 9:
			if (k * 7 + e.id.length()) % 4 == 0:
				continue
			var local: = Vector3(-6.0 + k * 1.5, 0.45, depth / 2 + 3.5)
			fence.append(Transform3D(t.basis * Basis(Vector3.FORWARD, 0.15 * ((k % 3) - 1)), t * local))
	var picket: = BoxMesh.new()
	picket.size = Vector3(1.3, 0.9, 0.08)
	picket.material = _flat(Color("6e5c46"))
	_multi(root, picket, fence, "Fences", true)
	root.set_meta("tree_count", pts.size())
	return root


static func build_swamp(_world: World) -> Node3D:
	var root: = Node3D.new()
	root.name = "Swamp"
	var r: = EnvWater.region_rect()

	_tex_patch(root, r, "mud", 5.0, Color("8e9d8a"), Color("2b2a1e"), 0.002)
	var water: = MeshInstance3D.new()
	var pm: = PlaneMesh.new()
	pm.size = r.size
	water.mesh = pm

	water.material_override = water_material(0.0)
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.position = Vector3(r.get_center().x, EnvWater.SURFACE_Y, r.get_center().y)
	water.name = "FloodWater"
	root.add_child(water)

	for pool in EnvWater.POOLS:
		_disc(root, Vector3(pool[0], 0.01, pool[1]), pool[2], Color(0.03, 0.05, 0.04))
		_water_disc(root, Vector3(pool[0], EnvWater.SURFACE_Y + 0.004, pool[1]), pool[2], 0.65)
		_water_disc(root, Vector3(pool[0], EnvWater.SURFACE_Y + 0.008, pool[1]), pool[2] * EnvWater.SINK_SHARE, 1.0)
	for isle in EnvWater.ISLANDS:
		var mi: = MeshInstance3D.new()
		var cm: = CylinderMesh.new()
		cm.top_radius = isle[2] * 0.92
		cm.bottom_radius = isle[2]
		cm.height = 0.8
		cm.radial_segments = 20
		cm.material = _flat(Color("3a3a26"))
		mi.mesh = cm
		mi.position = Vector3(isle[0], EnvWater.SURFACE_Y + 0.4 - 0.4 + 0.02, isle[1])
		mi.scale = Vector3(1, 0.5, 1)
		root.add_child(mi)


	_water_area(root, "FloodVolume", BoxShape3D.new(), Vector3(r.get_center().x, -1.0, r.get_center().y), Vector3(r.size.x, 2.6, r.size.y), EnvWater.SHALLOW_DEPTH, "flood")
	for i in EnvWater.POOLS.size():
		var pool: Array = EnvWater.POOLS[i]
		_water_area(root, "DeepWater%d" % i, CylinderShape3D.new(), Vector3(pool[0], -1.0, pool[1]), Vector3(pool[2], 2.6, 0), EnvWater.DEEP_DEPTH, "deep")
		_water_area(root, "Sinkhole%d" % i, CylinderShape3D.new(), Vector3(pool[0], -1.0, pool[1]), Vector3(pool[2] * EnvWater.SINK_SHARE, 2.6, 0), EnvWater.SINK_DEPTH, "sinkhole")

	root.add_child(EnvWaterNode.new())
	var pts: = swamp_points()
	_trees(root, pts, "cypress")

	var rng: = RandomNumberGenerator.new()
	rng.seed = SEED + 20
	var reeds: Array[Transform3D] = []
	for i in 1800:
		var p: = Vector3(rng.randf_range(r.position.x + 2, r.end.x - 2), 0, rng.randf_range(r.position.y + 2, r.end.y - 2))
		if EnvWater.state_at(p) != "wade":
			continue
		var s: = rng.randf_range(0.7, 1.4)
		reeds.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1, s, 1)), p + Vector3(0, 0.6 * s, 0)))
	var reed: = BoxMesh.new()
	reed.size = Vector3(0.6, 1.2, 0.04)
	reed.material = _flat(Color("5d6a34"))
	var reed_model: = EnvAssets.tinted("nature/crops_bambooStageB", Color(0.55, 0.6, 0.35))
	if reed_model:
		var k: = 1.4 / maxf(reed_model.get_aabb().size.y, 0.01)
		reeds.assign(reeds.map( func(t: Transform3D): return Transform3D(t.basis.scaled(Vector3(k * 0.7, k, k * 0.7)), Vector3(t.origin.x, 0.0, t.origin.z))))
		EnvAssets.multi(root, reed_model, reeds, "Reeds", EnvAssets.NEAR)
	else:
		_multi(root, reed, reeds, "Reeds", false)

	EnvDressing.swamp_plants(root)
	root.set_meta("tree_count", pts.size())
	return root



# Trunk colliders (cylinders on layer 1) for every point, then the tree meshes by kind.
static func _trees(root: Node3D, pts: Array[Vector3], kind: String) -> void :
	var trunks: Array[Transform3D] = []
	var crowns_a: Array[Transform3D] = []
	var crowns_b: Array[Transform3D] = []
	var body: = StaticBody3D.new()
	body.name = "Trunks_" + kind
	body.collision_layer = 1
	body.collision_mask = 0
	var rng: = RandomNumberGenerator.new()
	rng.seed = SEED + kind.length()
	for p in pts:
		var s: = p.y * (EnvPolyhaven.scale_from_camp(p) if EnvPolyhaven.available() else 1.0)
		var rot: = Basis(Vector3.UP, rng.randf() * TAU)
		var at: = Vector3(p.x, 0, p.z)
		var lean: = Basis(Vector3.RIGHT, rng.randf_range(-0.06, 0.06)) if kind == "cypress" else Basis()
		trunks.append(Transform3D(rot * lean * Basis().scaled(Vector3(s, s * (1.6 if kind == "pine" else 1.0), s)), at + Vector3(0, TRUNK_H * s * (0.8 if kind == "pine" else 0.5), 0)))
		match kind:
			"pine":
				crowns_a.append(Transform3D(rot * Basis().scaled(Vector3(s, s, s)), at + Vector3(0, 4.2 * s, 0)))
				crowns_b.append(Transform3D(rot * Basis().scaled(Vector3(s * 0.75, s, s * 0.75)), at + Vector3(0, 6.6 * s, 0)))
			"oak":
				crowns_a.append(Transform3D(rot * Basis().scaled(Vector3(s * 1.2, s, s * 1.2)), at + Vector3(0, 4.6 * s, 0)))
			"cypress":
				crowns_a.append(Transform3D(rot * Basis().scaled(Vector3(s * 1.4, s * 0.35, s * 1.4)), at + Vector3(0, 4.4 * s, 0)))
		var shape: = CollisionShape3D.new()
		var cyl: = CylinderShape3D.new()
		cyl.radius = TRUNK_R * s
		cyl.height = TRUNK_H
		shape.shape = cyl
		shape.position = at + Vector3(0, TRUNK_H / 2, 0)
		body.add_child(shape)
	root.add_child(body)

	# Forest pines: colliders above, meshes come from EnvPolyhaven in build_forest.
	if kind == "pine" and EnvPolyhaven.available():
		return
	if _model_trees(root, pts, kind):
		return
	var bark: = Color("3b2c20") if kind != "cypress" else Color("4a4538")
	_multi(root, _cylinder(TRUNK_R * 0.8, TRUNK_R, TRUNK_H, bark), trunks, "TreeTrunks_" + kind, true)
	match kind:
		"pine":
			_multi(root, _cone(2.6, 4.2, Color("1c2e1c")), crowns_a, "PineLow", true)
			_multi(root, _cone(1.9, 3.4, Color("223a22")), crowns_b, "PineHigh", true)
		"oak":
			_multi(root, _sphere(2.4, Color("3e4a26")), crowns_a, "OakCrowns", true)
		"cypress":
			_multi(root, _sphere(2.2, Color("4f5a44")), crowns_a, "CypressCrowns", true)




const TREE_MODELS: = {
	"pine": [["nature/tree_pineTallA_detailed", 10.5], ["nature/tree_pineTallB_detailed", 9.5], ["nature/tree_pineDefaultA", 8.5], ["nature/tree_pineRoundC", 7.5]], 
	"oak": [["nature/tree_oak", 7.5], ["nature/tree_default", 7.0], ["nature/tree_fat", 6.5], ["nature/tree_detailed", 7.5]], 
	"cypress": [["nature/tree_tall_dark", 8.0], ["nature/tree_thin_dark", 7.0], ["graveyard/pine-crooked", 6.5], ["nature/tree_default_dark", 6.0]], 
}
const TREE_TINT: = {"pine": Color(0.55, 0.62, 0.55), "oak": Color(0.62, 0.62, 0.5), "cypress": Color(0.55, 0.58, 0.48)}

const MOSS_SHARE: = 0.45



static func _model_trees(root: Node3D, pts: Array[Vector3], kind: String) -> bool:

	if EnvTrees.plant(root, pts, kind):
		return true
	var avail: Array = []
	for e in TREE_MODELS.get(kind, []):
		var m: = EnvAssets.tinted(e[0], TREE_TINT[kind])
		if m:
			avail.append([m, e[1], e[0]])
	if avail.is_empty():
		return false
	var rng: = RandomNumberGenerator.new()
	rng.seed = SEED + kind.length() + 100
	var buckets: Array = []
	for a in avail:
		buckets.append([])
	var moss: Array = []
	for p in pts:
		var i: = rng.randi() % avail.size()
		var m: Mesh = avail[i][0]
		var aabb: = m.get_aabb()
		var s: float = float(avail[i][1]) / maxf(aabb.size.y, 0.01) * p.y
		var rot: = Basis(Vector3.UP, rng.randf() * TAU)
		var lean: = Basis(Vector3.RIGHT, rng.randf_range(-0.05, 0.05)) if kind == "cypress" else Basis()
		buckets[i].append(Transform3D(rot * lean * Basis().scaled(Vector3.ONE * s), Vector3(p.x, - aabb.position.y * s, p.z)))
		if kind == "cypress" and rng.randf() < MOSS_SHARE:
			moss.append(Transform3D(rot * Basis().scaled(Vector3(2.2, 2.6, 2.2) * p.y), Vector3(p.x, 3.4 * p.y, p.z)))
	for i in avail.size():
		EnvAssets.multi(root, avail[i][0], buckets[i], "Trees_%s_%d" % [kind, i], EnvAssets.FAR, true)
	if not moss.is_empty():
		EnvAssets.props(root, "nature/hanging_moss", moss, "HangingMoss", _cone(0.6, 1.6, Color("4f5a44")), EnvAssets.MID)
	root.set_meta("tree_models", avail.map( func(a): return a[2]))
	return true


static func _multi(root: Node3D, mesh: Mesh, xforms: Array[Transform3D], node_name: String, shadows: bool) -> MultiMeshInstance3D:
	var mm: = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi: = MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)
	return mmi


static func _flat(c: Color) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.95
	return m


static func _cylinder(top: float, bottom: float, h: float, c: Color) -> CylinderMesh:
	var cm: = CylinderMesh.new()
	cm.top_radius = top
	cm.bottom_radius = bottom
	cm.height = h
	cm.radial_segments = 7
	cm.rings = 1
	cm.material = _flat(c)
	return cm


static func _cone(r: float, h: float, c: Color) -> CylinderMesh:
	var cm: = _cylinder(0.0, r, h, c)
	cm.radial_segments = 8
	return cm


static func _sphere(r: float, c: Color) -> SphereMesh:
	var sm: = SphereMesh.new()
	sm.radius = r
	sm.height = r * 1.6
	sm.radial_segments = 8
	sm.rings = 4
	sm.material = _flat(c)
	return sm




# Forest floor under the zone ground: same splat shader as ZonesV1Node, so east of the zone planes
# and under the ring the Poly Haven layers continue without a seam.
static func _ph_floor(root: Node3D, r: Rect2) -> void :
	var zs: GDScript = preload("res://scripts/map/zones_v1_node.gd")
	var Z: = preload("res://scripts/map/zones_v1.gd")
	var mat: = ShaderMaterial.new()
	mat.shader = preload("res://scripts/map/map_ground_v1.gdshader")
	mat.set_shader_parameter("tex_dead", EnvAssets.texture("scorched"))
	mat.set_shader_parameter("tex_mud", EnvAssets.texture("mud"))
	mat.set_shader_parameter("noise_tex", zs._make_noise())
	mat.set_shader_parameter("borders", Vector4(Z.BORDERS[0], Z.BORDERS[1], Z.BORDERS[2], Z.BORDERS[3]))
	mat.set_shader_parameter("blends", Vector4(Z.BLEND[0], Z.BLEND[1], Z.BLEND[2], Z.BLEND[3]))
	mat.set_shader_parameter("barren_x_end", Z.BARREN.end.x)
	mat.set_shader_parameter("barren_x_start", Z.BARREN.position.x)
	mat.set_shader_parameter("barren_x_blend", Z.BARREN_X_BLEND)
	EnvPolyhaven.apply_ground(mat)
	var mi: = MeshInstance3D.new()
	var pm: = PlaneMesh.new()
	pm.size = r.size
	mi.mesh = pm
	mi.material_override = mat
	mi.position = Vector3(r.get_center().x, 0.003, r.get_center().y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "PH_ForestFloor"
	root.add_child(mi)


static func _tex_patch(root: Node3D, r: Rect2, tex: String, tile: float, tint: Color, fallback: Color, y: float) -> void :
	var mi: = MeshInstance3D.new()
	var pm: = PlaneMesh.new()
	pm.size = r.size
	pm.material = EnvAssets.ground(tex, r.size, tile, tint) if EnvAssets.texture(tex) else _flat(fallback)
	mi.mesh = pm
	mi.position = Vector3(r.get_center().x, y, r.get_center().y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


static func _patch(root: Node3D, r: Rect2, c: Color, y: float) -> void :
	var mi: = MeshInstance3D.new()
	var pm: = PlaneMesh.new()
	pm.size = r.size
	pm.material = _flat(c)
	mi.mesh = pm
	mi.position = Vector3(r.get_center().x, y, r.get_center().y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


static func _disc(root: Node3D, at: Vector3, r: float, c: Color) -> void :
	var mi: = MeshInstance3D.new()
	var cm: = CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.01
	cm.radial_segments = 24
	var m: = StandardMaterial3D.new()
	m.albedo_color = c
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05
	cm.material = m
	mi.mesh = cm
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


static func _water_area(root: Node3D, node_name: String, shape: Shape3D, at: Vector3, dims: Vector3, depth: float, kind: String) -> void :
	var area: = Area3D.new()
	area.name = node_name
	area.collision_layer = 0
	area.collision_mask = 4
	area.monitorable = false
	area.add_to_group("env_water")
	area.set_meta("depth", depth)
	area.set_meta("kind", kind)
	if shape is BoxShape3D:
		(shape as BoxShape3D).size = dims
	elif shape is CylinderShape3D:
		(shape as CylinderShape3D).radius = dims.x
		(shape as CylinderShape3D).height = dims.y
	var cs: = CollisionShape3D.new()
	cs.shape = shape
	area.add_child(cs)
	area.position = at
	root.add_child(area)


static var _ripples: NoiseTexture2D
static var _water_mats: = {}




static func water_material(depth_mix: float) -> ShaderMaterial:
	var k: = snappedf(depth_mix, 0.05)
	if _water_mats.has(k):
		return _water_mats[k]
	if _ripples == null:
		_ripples = NoiseTexture2D.new()
		_ripples.width = 256
		_ripples.height = 256
		_ripples.seamless = true
		_ripples.as_normal_map = true
		_ripples.bump_strength = 6.0
		_ripples.generate_mipmaps = true
		var fn: = FastNoiseLite.new()
		fn.frequency = 0.035
		fn.fractal_octaves = 3
		_ripples.noise = fn
	var m: = ShaderMaterial.new()
	m.shader = load("res://scripts/env/env_swamp_water.gdshader")
	m.set_shader_parameter("ripples", _ripples)
	m.set_shader_parameter("depth_mix", k)
	_water_mats[k] = m
	return m


static func _water_disc(root: Node3D, at: Vector3, r: float, depth_mix: float) -> void :
	var mi: = MeshInstance3D.new()
	var cm: = CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = 0.01
	cm.radial_segments = 32
	cm.cap_bottom = false
	mi.mesh = cm
	mi.material_override = water_material(depth_mix)
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
