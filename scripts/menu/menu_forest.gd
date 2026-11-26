extends RefCounted












const PUSH_MAX: = 34.0
const PUSH_LEFT: = 0.75
const FIRS: = {"low": 70, "high": 150}
const YEWS: = {"low": 26, "high": 56}
const FLANK: = {"low": 8, "high": 14}
const MANGROVES: = {"low": 16, "high": 30}
const BARE_ISLAND: = {"low": 3, "high": 6}
const ROCKS: = {"low": 28, "high": 60}
const DEADFALL: = {"low": 4, "high": 8}
const MUD_R: = 40.0
const NEAR: = 34.0
const SEED: = 9127
const ROCK_NAMES: = ["mossy_rock_01", "mossy_rock_02", "mossy_rock_03", "mossy_rock_04", "mossy_rock_05", 
	"mossy_rock_formation_01", "mossy_rock_formation_02", "mossy_rock_formation_03", "mossy_rock_formation_04"]
const ROCK_DIR: = "res://assets/env/rocks_mossy/"
const TF: = preload("res://scripts/map/thick_forest.gd")


static func pan_dir(fwd: Vector3, right: Vector3) -> Vector3:
	return (fwd - right * PUSH_LEFT).normalized()



static func swamp_centre(eye: Vector3, fwd: Vector3, right: Vector3) -> Vector3:
	var e: = Vector3(eye.x, 0, eye.z)
	return e + pan_dir(fwd, right) * (PUSH_MAX + 14.0)


static func build(root: Node3D, eye: Vector3, fwd: Vector3, right: Vector3, lane_end: Vector3, camp: Vector3, low: bool) -> Dictionary:
	var key: = "low" if low else "high"
	var rng: = RandomNumberGenerator.new()
	rng.seed = SEED
	var stats: = {}
	var e: = Vector3(eye.x, 0, eye.z)
	var pd: = pan_dir(fwd, right)
	var path_a: = Vector2(e.x, e.z)
	var path_b: = Vector2(e.x + pd.x * (PUSH_MAX + 6.0), e.z + pd.z * (PUSH_MAX + 6.0))
	var sc: = swamp_centre(eye, fwd, right)
	var lane_a: = Vector2(e.x, e.z)
	var lane_b: = Vector2(lane_end.x, lane_end.z)
	var firs: Array = []
	var tries: = 0
	while firs.size() < int(FIRS[key]) and tries < 9000:
		tries += 1
		var d: = rng.randf_range(4.0, 72.0)
		var side: = rng.randf_range(-1.0, 1.0)
		var p: = e + fwd * d + right * side * (4.0 + d * 0.95)
		var q: = Vector2(p.x, p.z)
		if not TF._menu_ok(p, side, d, lane_a, lane_b, camp, 3.4):
			continue
		if side < 0.0 and d < TF.LEFT_MIN_DIST:
			continue
		if Geometry2D.get_closest_point_to_segment(q, path_a, path_b).distance_to(q) < 5.0:
			continue
		if d < 13.0 and absf(side) < 0.55:
			continue
		if q.distance_to(Vector2(sc.x, sc.z)) < MUD_R + 4.0:
			continue
		var clash: = false
		for f in firs:
			if Vector2(f[0].x, f[0].z).distance_to(q) < 2.6:
				clash = true
				break
		if clash:
			continue
		var s: = rng.randf_range(1.05, 1.9)
		firs.append([p, s, rng.randi() % 3])
		if rng.randf() < 0.55:
			var off: = Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU) * rng.randf_range(0.7, 1.3)
			firs.append([p + off, s * rng.randf_range(0.55, 0.75), rng.randi() % 3])
	var yews: Array = []
	tries = 0
	while yews.size() < int(YEWS[key]) and tries < 4000:
		tries += 1
		var d: = rng.randf_range(52.0, 96.0)
		var side: = rng.randf_range(-1.25, 1.25)
		var p: = e + fwd * d + right * side * d * 0.9
		var q: = Vector2(p.x, p.z)
		if q.distance_to(Vector2(sc.x, sc.z)) < MUD_R + 2.0:
			continue
		var clash: = false
		for y in yews:
			if Vector2(y[0].x, y[0].z).distance_to(q) < 5.0:
				clash = true
				break
		if not clash:
			yews.append([p, rng.randf_range(2.15, 2.8), rng.randi() % 2])

	for i in int(FLANK[key]):
		var t: = lerpf(8.0, PUSH_MAX - 2.0, float(i) / maxf(float(FLANK[key]) - 1.0, 1.0))
		var lat: = (rng.randf_range(5.5, 9.0)) * (1.0 if i % 2 == 0 else -1.0)
		var p: = e + pd * t + pd.cross(Vector3.UP).normalized() * lat
		yews.append([p, rng.randf_range(2.0, 2.6), rng.randi() % 2])
	stats["firs"] = firs.size()
	stats["yews"] = yews.size()
	stats.merge(_plant_firs(root, firs, yews, e, low))
	stats.merge(_build_swamp(root, sc, e + pd * PUSH_MAX, rng, key, low))
	root.set_meta("forest_counts", stats)
	return stats


static func _fir_meshes() -> Array:
	var out: Array = []
	for v in [["fir_a", 8.8, 5.36, 10.73], ["fir_b", 7.8, 4.36, 8.71], ["fir_c", 5.9, 4.39, 8.77]]:
		var m: = EnvPBR.tree(v[0], "fir", Color(0.82, 0.9, 0.82))
		if m == null:
			continue
		var imp: = EnvPBR.impostor(v[0], float(v[2]), float(v[3]), Color(0.82, 0.9, 0.82))
		var dark: = EnvPBR.tree(v[0], "fir", Color(0.5, 0.58, 0.5))
		var dimp: = EnvPBR.impostor(v[0], float(v[2]), float(v[3]), Color(0.5, 0.58, 0.5))
		out.append({"name": v[0], "m": m, "imp": imp, "dark": dark, "dimp": dimp, "h": float(v[1])})
	return out


static func _plant_firs(root: Node3D, firs: Array, yews: Array, e: Vector3, low: bool) -> Dictionary:
	var lib: = _fir_meshes()
	if lib.is_empty():
		return {"firs_missing": true}
	var near_n: = 0
	var calls: = 0
	for pass_i in 2:
		var list: Array = firs if pass_i == 0 else yews
		var near: Array = []
		var far: Array = []
		for i in lib.size():
			near.append([])
			far.append([])
		var i2: = 0
		for f in list:
			var vi: int = int(f[2]) % lib.size()
			var L: Dictionary = lib[vi]
			var m: Mesh = L.m
			var aabb: = m.get_aabb()
			var s: float = L.h / maxf(aabb.size.y, 0.01) * float(f[1])
			var rot: = Basis(Vector3.UP, float(i2) * 2.399)
			i2 += 1
			var p: Vector3 = f[0]
			var d: = Vector2(p.x - e.x, p.z - e.z).length()
			var xf: = Transform3D(rot * Basis().scaled(Vector3.ONE * s), Vector3(p.x, - aabb.position.y * s, p.z))

			var ixf: = Transform3D(rot * Basis().scaled(Vector3.ONE * float(f[1])), Vector3(p.x, 0, p.z))

			if d < NEAR or (pass_i == 1 and d < 45.0):
				near[vi].append(xf)
				far[vi].append(ixf)
			else:
				far[vi].append(ixf)
		for vi in lib.size():
			var L: Dictionary = lib[vi]
			var tag: = "MenuFir" if pass_i == 0 else "MenuYew"
			var mm_mesh: Mesh = L.m if pass_i == 0 else L.dark
			var imp_mesh: Mesh = L.imp if pass_i == 0 else L.dimp
			if not (near[vi] as Array).is_empty():
				var mmi: = TF.multi(root, mm_mesh, near[vi], "%s_%s_near" % [tag, L.name], NEAR + 8.0)
				if pass_i == 0 and not low:
					mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				near_n += (near[vi] as Array).size()
				calls += 1
			if imp_mesh and not (far[vi] as Array).is_empty():
				var fm: = TF.multi(root, imp_mesh, far[vi], "%s_%s_far" % [tag, L.name], 400.0)
				fm.visibility_range_begin = NEAR if pass_i == 0 else 40.0
				fm.visibility_range_begin_margin = 3.0
				calls += 1
	return {"tree_mesh_instances": near_n, "tree_multimeshes": calls}



static func _bare_island() -> Mesh:
	var full: = EnvPBR.tree("island_02", "island", Color(0.55, 0.5, 0.46))
	if full == null:
		return null
	var out: = ArrayMesh.new()
	var leaf_name: = ""
	for i in full.get_surface_count():
		var mat: = full.surface_get_material(i) as BaseMaterial3D
		if mat and mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR:
			continue
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, full.surface_get_arrays(i))
		out.surface_set_material(out.get_surface_count() - 1, mat)
	return out if out.get_surface_count() > 0 else null


static func _mud_material() -> Material:
	var m: = StandardMaterial3D.new()
	var d: = ThemePBR._tex("res://assets/cc0/materials/brown_mud/diff.jpg")
	if d == null:
		d = load("res://assets/env/textures/mud.jpg") as Texture2D
	m.albedo_texture = d
	m.albedo_color = Color(0.34, 0.31, 0.28)
	var n: = ThemePBR._tex("res://assets/cc0/materials/brown_mud/nor_gl.jpg")
	if n:
		m.normal_enabled = true
		m.normal_texture = n
	m.roughness = 0.22
	m.metallic_specular = 0.7
	m.uv1_scale = Vector3(14, 14, 1)
	return m


static func _rock_lib() -> Array:
	var out: Array = []
	for nm in ROCK_NAMES:
		var p: String = ROCK_DIR + nm + ".glb"
		if not ResourceLoader.exists(p):
			continue
		var ps: = load(p) as PackedScene
		if ps == null:
			continue
		var inst: = ps.instantiate()
		var lods: = [null, null, null]
		for mi in inst.find_children("*", "MeshInstance3D", true, false):
			var n: = String(mi.name)
			var li: = 1 if n.ends_with("LOD_1") else (2 if n.ends_with("LOD_2") else 0)
			lods[li] = (mi as MeshInstance3D).mesh
		inst.free()
		if lods[0] == null:
			continue
		var mat: = StandardMaterial3D.new()
		mat.albedo_texture = load(ROCK_DIR + nm + "_diff.jpg") as Texture2D
		mat.albedo_color = Color(0.92, 0.94, 0.9)
		var nt: = load(ROCK_DIR + nm + "_nor.jpg") as Texture2D
		if nt:
			mat.normal_enabled = true
			mat.normal_texture = nt
		mat.roughness = 0.88
		for li in 3:
			if lods[li] == null:
				lods[li] = lods[maxi(li - 1, 0)]
		out.append({"name": nm, "lods": lods, "mat": mat})
	return out


static func _build_swamp(root: Node3D, sc: Vector3, cam_end: Vector3, rng: RandomNumberGenerator, key: String, low: bool) -> Dictionary:
	var st: = {}
	var swamp: = Node3D.new()
	swamp.name = "MenuSwamp"
	root.add_child(swamp)

	var mud: = MeshInstance3D.new()
	mud.name = "SwampMud"
	var pm: = PlaneMesh.new()
	pm.size = Vector2(MUD_R * 2.0, MUD_R * 2.0)
	mud.mesh = pm
	mud.material_override = _mud_material()
	mud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mud.position = Vector3(sc.x, 0.04, sc.z) + (cam_end - sc) * 0.35
	swamp.add_child(mud)
	var mud_c: = Vector2(mud.position.x, mud.position.z)
	var ce: = Vector2(cam_end.x, cam_end.z)
	var spots: Array = []
	var pick: = func(min_gap: float, r_max: float) -> Vector3:
		for _t in 200:
			var a: = rng.randf() * TAU
			var r: = sqrt(rng.randf()) * r_max
			var q: = Vector2(sc.x, sc.z) + Vector2(cos(a), sin(a)) * r
			if q.distance_to(ce) < 4.5 or q.distance_to(mud_c) > MUD_R * 0.8:
				continue
			var ok: = true
			for s in spots:
				if (s as Vector2).distance_to(q) < min_gap:
					ok = false
					break
			if ok:
				spots.append(q)
				return Vector3(q.x, 0, q.y)
		return Vector3.INF
	var bare: = _bare_island()

	var root_meshes: Array = []
	for rp in ["res://assets/cc0/models/single_root/single_root_1k.gltf", "res://assets/cc0/models/root_cluster_02/root_cluster_02_1k.gltf"]:
		var ms: Array = preload("res://scripts/menu/menu_shrubs.gd")._meshes(rp)
		if not ms.is_empty():
			root_meshes.append(ms[0])
	var crowns: Array = []
	var root_x: Array = []
	for r in root_meshes:
		root_x.append([])
	var n_m: = 0
	for i in int(MANGROVES[key]):
		var p: Vector3 = pick.call(3.2, MUD_R * 0.75)
		if p == Vector3.INF:
			continue
		n_m += 1
		var s: = rng.randf_range(0.85, 1.35)
		var yaw: = rng.randf() * TAU
		var hb: = 0.0
		if not root_meshes.is_empty():
			var nr: = rng.randi_range(6, 9)
			for k in nr:
				var a: = yaw + TAU * k / nr + rng.randf_range(-0.25, 0.25)
				var v: = 0 if (k % 3 != 2 or root_meshes.size() < 2) else 1
				var pitch: = rng.randf_range(0.38, 0.55) if v == 0 else rng.randf_range(0.15, 0.3)
				var rs: = s * rng.randf_range(1.2, 1.6)
				var len: = 2.1 * rs
				hb = maxf(hb, sin(pitch) * len * 0.8)
				var b: = Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, pitch) * Basis().scaled(Vector3.ONE * rs)
				var md: Dictionary = root_meshes[v]
				(root_x[v] as Array).append(Transform3D(b, p + Vector3(0, sin(pitch) * len * 0.85, 0)) * (md.xf as Transform3D))
		if bare:
			var aabb: = bare.get_aabb()
			var cs: = rng.randf_range(1.6, 2.2) * s
			crowns.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * cs), p + Vector3(0, hb * 0.8 - aabb.position.y * cs, 0)))
	for v in root_meshes.size():
		if not (root_x[v] as Array).is_empty():
			var mmi: = TF.multi(swamp, root_meshes[v].mesh, root_x[v], "MangroveRoots_%d" % v, 120.0)
			if root_meshes[v].mat:
				mmi.material_override = root_meshes[v].mat
	var n_bi: = 0
	if bare:
		var bi: = 0
		for i in int(BARE_ISLAND[key]):
			var p: Vector3 = pick.call(4.0, MUD_R * 0.8)
			if p == Vector3.INF:
				continue
			var cs: = rng.randf_range(2.4, 3.0)
			crowns.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * cs), p - Vector3(0, bare.get_aabb().position.y * cs, 0)))
			bi += 1
		n_bi = bi
		TF.multi(swamp, bare, crowns, "MangroveCrownsBare", 140.0)

	var log: = EnvPBR.model("dead_tree_trunk_02")
	var n_log: = 0
	if log:
		var lx: Array = []
		for i in int(DEADFALL[key]):
			var p: Vector3 = pick.call(2.5, MUD_R * 0.8)
			if p == Vector3.INF:
				continue
			var s: = rng.randf_range(1.0, 1.6)
			lx.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).rotated(Vector3.FORWARD, rng.randf_range(-0.12, 0.12)).scaled(Vector3.ONE * s), p + Vector3(0, -0.05, 0)))
		n_log = lx.size()
		if n_log > 0:
			TF.multi(swamp, log, lx, "SwampDeadfall", 90.0)

	var lib: = _rock_lib()
	var n_r: = 0
	if not lib.is_empty():
		var bands: = [[0.0, 14.0], [14.0, 32.0], [32.0, 110.0]]
		var groups: Array = []
		for r in lib.size():
			groups.append([[], [], []])
		for i in int(ROCKS[key]):
			var p: Vector3 = pick.call(1.4, MUD_R * 0.82)
			if p == Vector3.INF:
				continue
			var r: = rng.randi() % lib.size()
			var s: = rng.randf_range(1.3, 3.6) if r < 5 else rng.randf_range(1.6, 3.0)
			var b: = Basis(Vector3.UP, rng.randf() * TAU).rotated(Vector3.RIGHT, rng.randf_range(-0.15, 0.15)).scaled(Vector3.ONE * s)
			var aabb: AABB = (lib[r].lods[0] as Mesh).get_aabb()
			var xf: = Transform3D(b, p + Vector3(0, - aabb.position.y * s - aabb.size.y * s * 0.18, 0))
			var d: = Vector2(p.x, p.z).distance_to(ce)
			var band: = 0 if d < bands[0][1] else (1 if d < bands[1][1] else 2)
			(groups[r][band] as Array).append(xf)
			n_r += 1
		for r in lib.size():
			for band in 3:
				var xs: Array = groups[r][band]
				if xs.is_empty():
					continue
				var mmi: = TF.multi(swamp, lib[r].lods[band], xs, "%s_band%d" % [lib[r].name, band], 140.0)
				mmi.material_override = lib[r].mat
	st["mangroves"] = n_m
	st["bare_island_trees"] = n_bi
	st["deadfall_logs"] = n_log
	st["mossy_rocks"] = n_r
	st["mud_disc_m"] = MUD_R * 2.0
	return st
