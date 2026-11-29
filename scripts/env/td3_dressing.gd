extends RefCounted
# 3TD Starter Pack #1 (CC0, Ron Kapaun / 3TD Studios): placement only.
const DIR: = "res://assets/env/3td/"
const TEX: = {
	"Rock01a_jpg": ["stone.jpg", false], "BroadPine01": ["conifer_needles.png", true], "ConBare01": ["conifer_bare.png", true],
	"BarkConif04": ["conifer_bark.jpg", false], "WoodPost01": ["wood_post.jpg", false], "BarbedWire": ["barbed_wire.png", true],
	"FieldGrass01": ["field_grass.png", true], "MossRock01_jpg": ["moss_granite.jpg", false], "Wood_23_jpg": ["wagon_planks.jpg", false],
	"Rusty01_jpg": ["wagon_rust.jpg", false], "DecayWood01_jpg": ["wagon_oldwood.jpg", false], "Metal_19_jpg": ["wagon_metal.jpg", false],
	"YelloPrarieLeaf": ["prairie_flower.png", true], "Rock02a_jpg": ["small_rock.jpg", false], "WhiteBirch01Bark": ["birch_bark.jpg", false],
	"WhiteBirch01Leaf": ["birch_leaf.png", true], "WindMillFrame01": ["windmill_frame01.jpg", false], "WindMillFrame02": ["windmill_frame02.jpg", false],
	"WindMillBlades01": ["windmill_blades.jpg", false],
}
const FOREST_CLEAR: = 130.0
const CLEARINGS: = [Vector3(-410, 0, -150), Vector3(-80, 0, -160)]
const FIELD: = Vector3(-405, 0, -300)

static var _mats: = {}


static func _mat(name: String) -> Material:
	if _mats.has(name):
		return _mats[name]
	var m: = StandardMaterial3D.new()
	var t: Array = TEX.get(name, [])
	if not t.is_empty():
		m.albedo_texture = load(DIR + "tex/" + str(t[0])) as Texture2D
		if bool(t[1]):
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.5
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.9
	_mats[name] = m
	return m


# Bake the highest-detail visible meshes of a pack glb (skips Collision / billboard / LOD copies).
# Returns {"mesh": ArrayMesh, "blades": ArrayMesh or null, "aabb": AABB}.
static func _bake(name: String) -> Dictionary:
	var ps: = load(DIR + name + ".glb") as PackedScene
	if ps == null:
		return {}
	var inst: = ps.instantiate()
	var cands: Array = []
	var best_suffix: = -1
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var n: = String(mi.name)
		if n.contains("Collision") or n.begins_with("BB__") or n.contains("null") or (mi as MeshInstance3D).mesh == null:
			continue
		var digits: = ""
		for c in n:
			digits = digits + c if c >= "0" and c <= "9" else ""
		var suf: = int(digits) if digits.length() >= 2 else -1
		cands.append([mi, suf])
		best_suffix = maxi(best_suffix, suf)
	var keep: Array = []
	if best_suffix >= 64:
		for c in cands:
			if c[1] == best_suffix:
				keep.append(c[0])
	else:
		var top: MeshInstance3D = null
		var top_n: = -1
		for c in cands:
			var mesh: Mesh = (c[0] as MeshInstance3D).mesh
			var cnt: = 0
			for s in mesh.get_surface_count():
				cnt += (mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
			if cnt > top_n:
				top_n = cnt
				top = c[0]
		if top:
			keep.append(top)
	var st_main: = {}
	var st_blades: = {}
	for mi in keep:
		var xf: Transform3D = (mi as MeshInstance3D).global_transform if mi.is_inside_tree() else _xf(mi, inst)
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		for s in mesh.get_surface_count():
			var mat: = mesh.surface_get_material(s)
			var mn: = String(mat.resource_name) if mat else ""
			var dst: Dictionary = st_blades if mn == "WindMillBlades01" else st_main
			if not dst.has(mn):
				var st: = SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				dst[mn] = st
			(dst[mn] as SurfaceTool).append_from(mesh, s, xf)
	inst.free()
	var out: = {"mesh": _commit(st_main), "blades": _commit(st_blades) if not st_blades.is_empty() else null}
	var ab: AABB = (out.mesh as Mesh).get_aabb() if out.mesh != null else AABB()
	if out.blades:
		ab = ab.merge((out.blades as Mesh).get_aabb())
	out["aabb"] = ab
	return out


static func _xf(n: Node, top: Node) -> Transform3D:
	var xf: = Transform3D.IDENTITY
	var p: Node = n
	while p != null and p != top:
		if p is Node3D:
			xf = (p as Node3D).transform * xf
		p = p.get_parent()
	return xf


static func _commit(sts: Dictionary) -> ArrayMesh:
	var am: = ArrayMesh.new()
	for mn in sts:
		var st: SurfaceTool = sts[mn]
		st.generate_normals()
		st.commit(am)
		am.surface_set_material(am.get_surface_count() - 1, _mat(mn))
	return am if am.get_surface_count() > 0 else null


static func _fit(d: Dictionary, height: float) -> float:
	var ab: AABB = d.get("aabb", AABB())
	return height / maxf(ab.size.y, 0.001)


static func _place(root: Node3D, d: Dictionary, xs: Array, tag: String, reach: float) -> void:
	if d.is_empty() or d.mesh == null or xs.is_empty():
		return
	preload("res://scripts/map/thick_forest.gd").multi(root, d.mesh, xs, tag, reach)


static func _xf_at(d: Dictionary, p: Vector3, s: float, yaw: float) -> Transform3D:
	var ab: AABB = d.aabb
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), Vector3(p.x, - ab.position.y * s, p.z))


static var _space: PhysicsDirectSpaceState3D
static var _probe: = SphereShape3D.new()


# Keeps the scatter off roads, zone centres, loot slots and anything that already has a collider (buildings, trunks).
static func _site_ok(q: Vector2, rad: float) -> bool:
	for r in MapLayout.ROADS:
		if Geometry2D.get_closest_point_to_segment(q, r[0], r[1]).distance_to(q) < MapLayout.ROAD_WIDTH * 0.5 + 3.0 + rad:
			return false
	for zn in MapLayout.ZONES:
		var z: Dictionary = MapLayout.ZONES[zn]
		if zn != "overview" and q.distance_to(Vector2(z.center.x, z.center.z)) < float(z.radius) + 4.0 + rad:
			return false
	var Z: = preload("res://scripts/map/zones_v1.gd")
	for area in Z.SLOTS:
		for sl in Z.SLOTS[area]:
			if q.distance_to(Vector2(float(sl[1]), float(sl[2]))) < float(Z.SLOT_CLEAR.get(str(sl[0]), 6.0)) + rad:
				return false
	if _space:
		_probe.radius = 1.2 + rad
		var qp: = PhysicsShapeQueryParameters3D.new()
		qp.shape = _probe
		qp.transform = Transform3D(Basis(), Vector3(q.x, 1.6 + rad, q.y))
		qp.collision_mask = 0xFFFFFFFF
		if not _space.intersect_shape(qp, 1).is_empty():
			return false
	return true


static func _collide(body: StaticBody3D, xf: Transform3D, size: Vector3, cylinder: bool) -> void:
	var cs: = CollisionShape3D.new()
	if cylinder:
		var c: = CylinderShape3D.new()
		c.radius = size.x
		c.height = size.y
		cs.shape = c
	else:
		var b: = BoxShape3D.new()
		b.size = size
		cs.shape = b
	cs.transform = Transform3D(xf.basis.orthonormalized(), xf.origin + Vector3(0, size.y * 0.5, 0))
	body.add_child(cs)


static func _forest_ok(q: Vector2) -> bool:
	var Z: = preload("res://scripts/map/zones_v1.gd")
	if q.distance_to(Vector2(Omj.MENU_CAMP.x, Omj.MENU_CAMP.z)) < FOREST_CLEAR:
		return false
	if q.distance_to(Vector2(Z.SPAWN.x, Z.SPAWN.z)) < 30.0:
		return false
	if q.distance_to(Vector2(-200, 0)) < 48.0:
		return false
	for c in CLEARINGS:
		if q.distance_to(Vector2(c.x, c.z)) < 16.0:
			return false
	return q.y < 50.0


static func build(world: Node3D, low: bool) -> Dictionary:
	var root: = Node3D.new()
	root.name = "TD3Dressing"
	world.add_child(root)
	_space = world.get_world_3d().direct_space_state if world.is_inside_tree() else null
	var body: = StaticBody3D.new()
	body.name = "TD3Colliders"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)
	var rng: = RandomNumberGenerator.new()
	rng.seed = 3303
	var st: = {}
	# Fence along the west side of the town camp.
	var fence: = _bake("fence_01")
	if not fence.is_empty():
		var s: = _fit(fence, 1.6)
		var fab: AABB = fence.aabb
		var seg: float = fab.size.x * s
		var xs: = []
		var z0: = Omj.CAMP.z - 14.0
		var n: = int(ceil(28.0 / maxf(seg, 0.5)))
		for i in n:
			xs.append(_xf_at(fence, Vector3(Omj.CAMP.x - 13.0, 0, z0 + (i + 0.5) * seg), s, PI * 0.5 + rng.randf_range(-0.03, 0.03)))
		_place(root, fence, xs, "TD3Fence", 120.0)
		for x in xs:
			_collide(body, Transform3D((x as Transform3D).basis.orthonormalized(), (x as Transform3D).origin * Vector3(1, 0, 1)), Vector3(seg, 1.4, 0.25), false)
		st["fence_segments"] = n
	# Wagon + windmill sit in the village field, so they stay out of a forest-only start.
	var beyond: = not bool(world.get_meta("forest_only", false))
	var wagon: = _bake("old_wagon") if beyond else {}
	if beyond and not wagon.is_empty():
		var wx: = _xf_at(wagon, FIELD + Vector3(9, 0, 6), _fit(wagon, 2.2), 0.6)
		_place(root, wagon, [wx], "TD3Wagon", 160.0)
		var wab: AABB = wagon.aabb
		var wsc: = _fit(wagon, 2.2)
		_collide(body, Transform3D(Basis(Vector3.UP, 0.6), FIELD + Vector3(9, 0, 6) + Vector3(wab.get_center().x, 0, wab.get_center().z) * wsc), Vector3(wab.size.x * wsc, 2.0, wab.size.z * wsc), false)
	var mill: = _bake("windmill") if beyond else {}
	if beyond and not mill.is_empty():
		var s: = _fit(mill, 13.0)
		var xf: = _xf_at(mill, FIELD, s, -0.4)
		_place(root, mill, [xf], "TD3Windmill", 260.0)
		_collide(body, Transform3D(Basis(), FIELD), Vector3(1.6, 8.0, 0), true)
		if mill.blades:
			var bab: AABB = (mill.blades as Mesh).get_aabb()
			var c: = bab.get_center()
			var axis: Vector3 = Vector3.RIGHT if bab.size.x < minf(bab.size.y, bab.size.z) else (Vector3.BACK if bab.size.z < bab.size.y else Vector3.UP)
			var pivot: = Node3D.new()
			pivot.name = "TD3WindmillHub"
			pivot.transform = xf * Transform3D(Basis(), c)
			root.add_child(pivot)
			var spin: = Node3D.new()
			pivot.add_child(spin)
			var bm: = MeshInstance3D.new()
			bm.mesh = mill.blades
			bm.position = - c
			bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bm.visibility_range_end = 260.0
			spin.add_child(bm)
			var tw: Tween = spin.create_tween() if spin.is_inside_tree() else null
			if tw:
				tw.set_loops()
				tw.tween_property(spin, "rotation", axis * TAU, 7.0).from(Vector3.ZERO)
			st["windmill_axis"] = axis
	# Forest dressing. Poly Haven pines already fill the sealed forest, so the
	# 3TD conifer / birch / flower mix stays off in that case. Rocks can stay.
	var lists: = [["big_stone", 1.0, 1.8, 20 if low else 40, 2.0], ["moss_rock", 1.6, 2.6, 16 if low else 30, 2.0], ["small_rock", 0.4, 0.8, 30 if low else 60, 0.8]]
	if not EnvPolyhaven.available():
		lists = [["conifer", 22.0, 30.0, 40 if low else 80, 3.5], ["white_birch", 12.0, 17.0, 30 if low else 60, 2.5]] + lists
	var region: = Rect2(-436, -196, 412, 250)
	var taken: Array = []
	for L in lists:
		var d: = _bake(str(L[0]))
		if d.is_empty():
			continue
		var xs: = []
		var tries: = 0
		while xs.size() < int(L[3]) and tries < int(L[3]) * 30:
			tries += 1
			var q: = Vector2(rng.randf_range(region.position.x, region.end.x), rng.randf_range(region.position.y, region.end.y))
			var foot: = 0.6 if float(L[1]) > 5.0 else float(L[1]) * 0.6
			if not _forest_ok(q) or not _site_ok(q, foot):
				continue
			var clash: = false
			for t in taken:
				if (t as Vector2).distance_to(q) < float(L[4]):
					clash = true
					break
			if clash:
				continue
			taken.append(q)
			var sc: = _fit(d, rng.randf_range(L[1], L[2]))
			xs.append(_xf_at(d, Vector3(q.x, 0, q.y), sc, rng.randf() * TAU))
			if float(L[1]) > 5.0:
				_collide(body, Transform3D(Basis(), Vector3(q.x, 0, q.y)), Vector3(0.45 if str(L[0]) == "conifer" else 0.3, 4.0, 0), true)
			elif float(L[1]) >= 1.0:
				var ab: AABB = d.aabb
				_collide(body, Transform3D(Basis(), Vector3(q.x, 0, q.y)), Vector3(ab.size.x * sc * 0.7, ab.size.y * sc * 0.8, ab.size.z * sc * 0.7), false)
		_place(root, d, xs, "TD3_" + str(L[0]), 220.0 if float(L[1]) > 5.0 else 110.0)
		st[str(L[0])] = xs.size()
	# Grass and flower MultiMesh in two clearings (not used with the Poly Haven forest).
	var grass: = {} if EnvPolyhaven.available() else _bake("field_grass")
	var flower: = {} if EnvPolyhaven.available() else _bake("prairie_flower")
	for ci in CLEARINGS.size():
		var c: Vector3 = CLEARINGS[ci]
		for pair in [[grass, 220 if low else 420, 0.7, "TD3Grass"], [flower, 60 if low else 130, 0.55, "TD3Flowers"]]:
			var d: Dictionary = pair[0]
			if d.is_empty():
				continue
			var xs: = []
			for i in int(pair[1]):
				var a: = rng.randf() * TAU
				var r: = sqrt(rng.randf()) * 14.0
				xs.append(_xf_at(d, c + Vector3(cos(a) * r, 0, sin(a) * r), _fit(d, float(pair[2]) * rng.randf_range(0.7, 1.3)), rng.randf() * TAU))
			_place(root, d, xs, "%s_%d" % [pair[3], ci], 70.0)
	root.set_meta("td3_counts", st)
	return st
