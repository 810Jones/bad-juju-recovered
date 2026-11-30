extends RefCounted







const MENU_TREES: = {"low": 16, "high": 28}
const MENU_BUSHES: = {"low": 70, "high": 150}
const MENU_FERNS: = {"low": 160, "high": 340}
const MENU_SEED: = 6371

const LEFT_MIN_DIST: = 26.0
const LANE_CLEAR: = 3.2


static func vc_mat(fade_near: = 0.0, fade_far: = 0.0) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	if fade_far > 0.0:
		m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
		m.distance_fade_min_distance = fade_near
		m.distance_fade_max_distance = fade_far
	return m



static func trunk_mesh(height: = 16.0) -> ArrayMesh:
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: = [[0.0, 1.9], [0.5, 1.35], [1.6, 1.05], [5.0, 0.92], [height * 0.6, 0.72], [height, 0.45]]
	_tube(st, Vector3.ZERO, Vector3.UP, rings, 10, 0.6)

	for b in [[0.6, 1.0, Vector3(0.8, 0.9, 0.2)], [0.72, 2.6, Vector3(-0.7, 0.8, -0.4)], [0.82, 4.4, Vector3(0.1, 0.9, 0.8)]]:
		var y0: float = height * float(b[0])
		var dir: Vector3 = (b[2] as Vector3).normalized()
		_tube(st, Vector3(0, y0, 0), dir, [[0.0, 0.32], [4.5, 0.12]], 6, 0.0)
	st.generate_normals()
	return st.commit()


static func _tube(st: SurfaceTool, base: Vector3, axis: Vector3, rings: Array, sides: int, moss_amt: float) -> void :
	var up: = axis.normalized()
	var side: = up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var fwd: = up.cross(side).normalized()
	var top: float = rings[rings.size() - 1][0]
	for i in rings.size() - 1:
		var y0: float = rings[i][0]
		var y1: float = rings[i + 1][0]
		var r0: float = rings[i][1]
		var r1: float = rings[i + 1][1]
		for k in sides:
			var a0: = TAU * k / sides
			var a1: = TAU * (k + 1) / sides
			var cols: Array[Color] = []
			for a in [a0, a1]:
				var moss: = clampf(0.5 + 0.5 * cos(a - 0.6), 0.0, 1.0) * (1.0 - y0 / maxf(top, 0.01)) * moss_amt
				var bark: = Color(0.2, 0.15, 0.11).lerp(Color(0.28, 0.22, 0.16), 0.5 + 0.5 * sin(a * 3.0))
				cols.append(bark.lerp(Color(0.2, 0.3, 0.11), moss))
			var p00: = base + up * y0 + (side * cos(a0) + fwd * sin(a0)) * r0
			var p01: = base + up * y0 + (side * cos(a1) + fwd * sin(a1)) * r0
			var p10: = base + up * y1 + (side * cos(a0) + fwd * sin(a0)) * r1
			var p11: = base + up * y1 + (side * cos(a1) + fwd * sin(a1)) * r1
			for v in [[p00, cols[0]], [p10, cols[0]], [p11, cols[1]], [p00, cols[0]], [p11, cols[1]], [p01, cols[1]]]:
				st.set_color(v[1])
				st.add_vertex(v[0])



static func canopy_mesh(top: = 16.0, seed: = 77) -> ArrayMesh:
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng: = RandomNumberGenerator.new()
	rng.seed = seed
	var blobs: = [[Vector3(0, top + 1.5, 0), 4.2]]
	for i in 6:
		var a: = TAU * i / 6.0 + rng.randf_range(-0.3, 0.3)
		var r: = rng.randf_range(3.0, 4.6)
		blobs.append([Vector3(cos(a) * r, top - rng.randf_range(1.5, 0.0) - 0.5, sin(a) * r), rng.randf_range(2.6, 3.6)])
	for b in blobs:
		_blob(st, b[0], b[1], rng, Color(0.12, 0.22, 0.08), Color(0.05, 0.1, 0.04))
	st.generate_normals()
	return st.commit()



static func bush_mesh(seed: = 91) -> ArrayMesh:
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng: = RandomNumberGenerator.new()
	rng.seed = seed
	for c in [Vector3(0, 0.45, 0), Vector3(0.55, 0.35, 0.2), Vector3(-0.45, 0.32, -0.25)]:
		_blob(st, c, 0.6, rng, Color(0.14, 0.25, 0.09), Color(0.06, 0.12, 0.05))
	st.generate_normals()
	return st.commit()



static func fern_mesh() -> ArrayMesh:
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var a: = TAU * i / 7.0
		var d: = Vector3(cos(a), 0, sin(a))
		var s: = Vector3( - d.z, 0, d.x) * 0.16
		var prev: = Vector3.ZERO
		for k in 4:
			var t: = float(k + 1) / 4.0
			var p: = d * (0.95 * t) + Vector3.UP * (0.6 * sin(t * 2.2))
			var w0: = s * (1.0 - float(k) / 4.0)
			var w1: = s * (1.0 - t)
			var c: = Color(0.16, 0.34, 0.11).lerp(Color(0.25, 0.42, 0.14), t)
			for v in [prev - w0, prev + w0, p + w1, prev - w0, p + w1, p - w1]:
				st.set_color(c)
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
			prev = p
	return st.commit()


static func _blob(st: SurfaceTool, c: Vector3, r: float, rng: RandomNumberGenerator, lit: Color, dark: Color) -> void :
	var sm: = SphereMesh.new()
	sm.radius = r
	sm.height = r * 1.6
	sm.radial_segments = 9
	sm.rings = 5
	var arr: = sm.get_mesh_arrays()
	var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var jit: = PackedFloat32Array()
	jit.resize(verts.size())
	for i in verts.size():
		var v: = verts[i]
		jit[i] = 1.0 + 0.22 * sin(v.x * 2.1 + v.z * 1.7 + float(rng.seed % 13)) * cos(v.y * 2.3 + v.x)
	for i in idx.size():
		var v: = verts[idx[i]] * jit[idx[i]]
		var shade: = clampf(0.5 + v.y / (r * 1.6), 0.0, 1.0)
		st.set_color(dark.lerp(lit, shade).lerp(Color(0.16, 0.26, 0.1), rng.randf() * 0.15))
		st.add_vertex(c + v)


static func multi(parent: Node3D, mesh: Mesh, xforms: Array, name: String, reach: float) -> MultiMeshInstance3D:
	var mm: = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi: = MultiMeshInstance3D.new()
	mmi.name = name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = reach
	parent.add_child(mmi)
	return mmi




static func menu_layout(eye: Vector3, fwd: Vector3, right: Vector3, lane_end: Vector3, camp: Vector3, low: bool) -> Dictionary:
	var key: = "low" if low else "high"
	var rng: = RandomNumberGenerator.new()
	rng.seed = MENU_SEED
	var out: = {"trees": [], "bushes": [], "ferns": []}
	var a2: = Vector2(eye.x, eye.z)
	var b2: = Vector2(lane_end.x, lane_end.z)
	var tries: = 0
	while out.trees.size() < int(MENU_TREES[key]) and tries < 3000:
		tries += 1
		var d: = rng.randf_range(20.0, 55.0)
		var side: = rng.randf_range(-1.0, 1.0)
		var p: = eye + fwd * d + right * side * (4.0 + d * 0.9)
		if not _menu_ok(p, side, d, a2, b2, camp, 5.0):
			continue
		if side < 0.0 and d < LEFT_MIN_DIST:
			continue
		var clash: = false
		for t in out.trees:
			if Vector2(t.x, t.z).distance_to(Vector2(p.x, p.z)) < 5.5:
				clash = true
				break
		if clash:
			continue
		out.trees.append(Vector3(p.x, rng.randf_range(0.85, 1.35), p.z))
	for kind in ["bushes", "ferns"]:
		var want: = int((MENU_BUSHES if kind == "bushes" else MENU_FERNS)[key])
		tries = 0
		while (out[kind] as Array).size() < want and tries < want * 20:
			tries += 1
			var d: = rng.randf_range(16.0, 40.0)
			var side: = rng.randf_range(-1.0, 1.0)
			var p: = eye + fwd * d + right * side * (3.0 + d * 0.9)
			if not _menu_ok(p, side, d, a2, b2, camp, 1.6):
				continue
			(out[kind] as Array).append(Vector3(p.x, rng.randf_range(0.7, 1.5), p.z))
	return out


static func _menu_ok(p: Vector3, side: float, d: float, a2: Vector2, b2: Vector2, camp: Vector3, lane_clear: float) -> bool:
	var q: = Vector2(p.x, p.z)
	if Geometry2D.get_closest_point_to_segment(q, a2, b2).distance_to(q) < maxf(lane_clear, LANE_CLEAR):
		return false
	if q.distance_to(Vector2(camp.x, camp.z)) < 9.0:
		return false
	return true



static func build_menu(parent: Node3D, eye: Vector3, fwd: Vector3, right: Vector3, lane_end: Vector3, camp: Vector3, low: bool) -> Node3D:
	var lay: = menu_layout(eye, fwd, right, lane_end, camp, low)
	var root: = Node3D.new()
	root.name = "MenuThickForest"
	parent.add_child(root)

	var shrubs: Node3D = preload("res://scripts/menu/menu_shrubs.gd").build(root, lay.bushes, eye, low)


	var fc: Dictionary = preload("res://scripts/menu/menu_forest.gd").build(root, eye, fwd, right, lane_end, camp, low)
	var trees: Array = [] if int(fc.get("firs", 0)) > 0 and not fc.has("firs_missing") else lay.trees
	_dress(root, trees, [] if shrubs.get_child_count() > 0 else lay.bushes, lay.ferns, 0.0, 0.0, 160.0)
	root.set_meta("counts", {"trees": lay.trees.size(), "bushes": lay.bushes.size(), "ferns": lay.ferns.size()})
	return root



static func _dress(root: Node3D, trees: Array, bushes: Array, ferns: Array, fade_near: float, fade_far: float, reach: float) -> void :
	var tm: = trunk_mesh()
	tm.surface_set_material(0, vc_mat())
	var cm: = canopy_mesh()
	cm.surface_set_material(0, vc_mat(fade_near, fade_far))
	var tx: Array = []
	var cx: Array = []
	for t in trees:
		var b: = Basis.from_scale(Vector3(t.y, t.y, t.y)).rotated(Vector3.UP, t.x * 0.31 + t.z * 0.17)
		tx.append(Transform3D(b, Vector3(t.x, 0.0, t.z)))
		cx.append(Transform3D(b, Vector3(t.x, 0.0, t.z)))
	if not tx.is_empty():
		multi(root, tm, tx, "ThickTrunks", reach)
		multi(root, cm, cx, "ThickCanopies", reach)
	if not bushes.is_empty():
		var bm: = bush_mesh()
		bm.surface_set_material(0, vc_mat())
		var bx: Array = []
		for b in bushes:
			bx.append(Transform3D(Basis.from_scale(Vector3(b.y * 1.3, b.y, b.y * 1.3)).rotated(Vector3.UP, b.x + b.z), Vector3(b.x, 0.0, b.z)))
		multi(root, bm, bx, "ThickBushes", minf(reach, 70.0))
	if not ferns.is_empty():
		var fm: = fern_mesh()
		var fmat: = vc_mat()
		fmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		fm.surface_set_material(0, fmat)
		var fx: Array = []
		for f in ferns:
			fx.append(Transform3D(Basis.from_scale(Vector3.ONE * f.y).rotated(Vector3.UP, f.x * 1.7 + f.z), Vector3(f.x, 0.0, f.z)))
		multi(root, fm, fx, "ThickFerns", minf(reach, 50.0))



class MenuRoot extends Node3D:
	var game: Node

	func _process(_dt: float) -> void :
		visible = game != null and is_instance_valid(game) and str(game.get("mode")) == "menu"



static func ensure_menu(game: Node) -> Node3D:
	if game == null or game.get("world") == null or not bool(game.get("menu_view_ready")):
		return null
	var w: Node3D = game.world
	var old: = w.get_node_or_null("MenuThickForestRoot")
	if old:
		return old
	var holder: = MenuRoot.new()
	holder.name = "MenuThickForestRoot"
	holder.game = game
	w.add_child(holder)
	var fwd: Vector3 = game.menu_fwd
	var camp: Vector3 = Omj.MENU_CAMP
	build_menu(holder, game.menu_eye - Vector3(0, game.menu_eye.y, 0), fwd, game.menu_right, camp + fwd * 9.0, camp, preload("res://scripts/map/zones_v1.gd").low_quality())
	return holder
