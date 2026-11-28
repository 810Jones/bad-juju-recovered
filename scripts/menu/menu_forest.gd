extends RefCounted












const PUSH_MAX: = 34.0
const PUSH_LEFT: = 0.75
const FIRS: = {"low": 70, "high": 150}
const YEWS: = {"low": 26, "high": 56}
const FLANK: = {"low": 8, "high": 14}

# Swamp trunks per depth band from the pan end (8-15 / 15-35 / 35-70 m), Brandon Nov 26: "needs to appear like a forest".
const BANDS: = [[8.0, 15.0], [15.0, 35.0], [35.0, 70.0]]
const MANGROVES: = {"low": [5, 12, 16], "high": [8, 20, 30]}
const BARE_ISLAND: = {"low": [3, 6, 8], "high": [5, 10, 14]}
# Straight cypress-like trunks: the fir model with its needle cards stripped (existing asset, bark surfaces only).
const BARE_FIR: = {"low": [4, 10, 14], "high": [7, 18, 26]}
const ROCKS: = {"low": 30, "high": 64}
const DEADFALL: = {"low": 4, "high": 8}
const BACK_YEWS: = {"low": 12, "high": 22}
const MUD_R: = 46.0
const LENS_CLEAR: = 5.0
const CORRIDOR_HALF: = 3.5
const VIEW_LOOK: = 20.0
const VIEW_TURN: = 6.0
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


# Camera heading at the end of the push (main.gd: look = camp ~18 m ahead, turned MENU_PUSH_TURN left).
static func view_dir(fwd: Vector3, right: Vector3) -> Vector3:
	return (fwd * VIEW_LOOK - right * VIEW_TURN).normalized()


# True when a footprint of radius rad at q keeps 5 m off the lens path and out of the 7 m corridor ahead.
static func clear_of_path(q: Vector2, rad: float, e2: Vector2, ce2: Vector2, vd2: Vector2, pd2: Vector2) -> bool:
	if Geometry2D.get_closest_point_to_segment(q, e2, ce2).distance_to(q) < LENS_CLEAR + rad:
		return false
	if Geometry2D.get_closest_point_to_segment(q, ce2, ce2 + vd2 * 18.0).distance_to(q) < CORRIDOR_HALF + rad:
		return false
	if Geometry2D.get_closest_point_to_segment(q, e2 - pd2 * 4.0, ce2 + pd2 * 18.0).distance_to(q) < CORRIDOR_HALF + rad:
		return false
	return true


# Swamp view cone from the pan end: firs/yews stay out of it so the trunks read, fir line sits behind.
static func in_swamp_cone(q: Vector2, ce2: Vector2, vd2: Vector2, reach: float) -> bool:
	var r: = q - ce2
	var d: = r.length()
	return d < reach and d > 0.01 and r.normalized().dot(vd2) > 0.42


# Drop pine-grid and bush instances sitting in the menu lens. The grid is a MultiMesh, so near copies are rebuilt without those transforms.
static func clear_near(world: Node3D, eye: Vector3, radius: float) -> void:
	if world == null:
		return
	_cull_lens(world, eye, radius * radius)


static func _cull_lens(n: Node, eye: Vector3, r2: float) -> void:
	if n is Zombie:
		return
	if n is MultiMeshInstance3D:
		var mmi: = n as MultiMeshInstance3D
		var mm: = mmi.multimesh
		if mm and mm.instance_count > 0:
			var keep: Array[Transform3D] = []
			var changed: = false
			for i in mm.instance_count:
				var xf: = mm.get_instance_transform(i)
				var gp: Vector3 = mmi.global_transform * xf.origin
				var d: = Vector2(gp.x - eye.x, gp.z - eye.z)
				if d.length_squared() < r2:
					changed = true
				else:
					keep.append(xf)
			if changed:
				var next: = MultiMesh.new()
				next.transform_format = MultiMesh.TRANSFORM_3D
				next.mesh = mm.mesh
				next.instance_count = keep.size()
				for i in keep.size():
					next.set_instance_transform(i, keep[i])
				mmi.multimesh = next
	elif n is MeshInstance3D:
		var mi: = n as MeshInstance3D
		var gp: Vector3 = mi.global_position
		var box: = mi.get_aabb().size
		if box.x < 24.0 and box.z < 24.0 and Vector2(gp.x - eye.x, gp.z - eye.z).length_squared() < r2:
			mi.visible = false
	for c in n.get_children():
		_cull_lens(c, eye, r2)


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
	var vd: = view_dir(fwd, right)
	var e2: = Vector2(e.x, e.z)
	var ce: = e + pd * PUSH_MAX
	var ce2: = Vector2(ce.x, ce.z)
	var vd2: = Vector2(vd.x, vd.z)
	var pd2: = Vector2(pd.x, pd.z)
	var lane_a: = Vector2(e.x, e.z)
	var lane_b: = Vector2(lane_end.x, lane_end.z)
	var firs: Array = []
	var tries: = 0
	while firs.size() < int(FIRS[key]) and tries < 9000:
		tries += 1
		var d: = rng.randf_range(22.0, 72.0)
		var side: = rng.randf_range(-1.0, 1.0)
		var p: = e + fwd * d + right * side * (4.0 + d * 0.95)
		var q: = Vector2(p.x, p.z)
		if not TF._menu_ok(p, side, d, lane_a, lane_b, camp, 3.4):
			continue
		if side < 0.0 and d < TF.LEFT_MIN_DIST:
			continue
		if d < 13.0 and absf(side) < 0.55:
			continue
		if in_swamp_cone(q, ce2, vd2, 76.0):
			continue
		var s: = rng.randf_range(1.05, 1.9)
		if not clear_of_path(q, 2.7 * s, e2, ce2, vd2, pd2):
			continue
		var clash: = false
		for f in firs:
			if Vector2(f[0].x, f[0].z).distance_to(q) < 2.6:
				clash = true
				break
		if clash:
			continue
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
		if in_swamp_cone(q, ce2, vd2, 76.0):
			continue
		if not clear_of_path(q, 7.5, e2, ce2, vd2, pd2):
			continue
		var clash: = false
		for y in yews:
			if Vector2(y[0].x, y[0].z).distance_to(q) < 5.0:
				clash = true
				break
		if not clash:
			yews.append([p, rng.randf_range(2.15, 2.8), rng.randi() % 2])

	for i in int(FLANK[key]):
		var t: = lerpf(24.0, PUSH_MAX - 2.0, float(i) / maxf(float(FLANK[key]) - 1.0, 1.0))
		var lat: = (rng.randf_range(13.0, 17.0)) * (1.0 if i % 2 == 0 else -1.0)
		var p: = e + pd * t + pd.cross(Vector3.UP).normalized() * lat
		var ys: = rng.randf_range(1.8, 2.3)
		if clear_of_path(Vector2(p.x, p.z), 2.7 * ys, e2, ce2, vd2, pd2) and not in_swamp_cone(Vector2(p.x, p.z), ce2, vd2, 76.0):
			yews.append([p, ys, rng.randi() % 2])
	# Dark fir silhouette line far behind the swamp; impostor cards turned 45 deg to the pan end so they never go edge-on (the "black pillars").
	tries = 0
	var back_n: = 0
	while back_n < int(BACK_YEWS[key]) and tries < 2000:
		tries += 1
		var a: = rng.randf_range(-0.95, 0.95)
		var dist: = rng.randf_range(78.0, 104.0)
		var dir2: = vd2.rotated(a)
		var q: = ce2 + dir2 * dist
		var clash: = false
		for y in yews:
			if Vector2(y[0].x, y[0].z).distance_to(q) < 6.0:
				clash = true
				break
		if clash:
			continue
		yews.append([Vector3(q.x, 0, q.y), rng.randf_range(2.2, 2.9), rng.randi() % 3, atan2(dir2.x, dir2.y) + PI * 0.25])
		back_n += 1
	stats["back_yews"] = back_n
	stats["firs"] = firs.size()
	stats["yews"] = yews.size()
	stats.merge(_plant_firs(root, firs, yews, e, low))
	stats.merge(_build_swamp(root, ce, vd, e, pd, rng, key, low))
	root.set_meta("forest_counts", stats)
	return stats


static func _fir_meshes() -> Array:
	var out: Array = []
	for v in [["fir_a", 8.8, 5.36, 10.73], ["fir_b", 7.8, 4.36, 8.71], ["fir_c", 5.9, 4.39, 8.77]]:
		var m: = EnvPBR.tree(v[0], "fir", Color(0.82, 0.9, 0.82))
		if m == null:
			continue
		var imp: = EnvPBR.impostor(v[0], float(v[2]), float(v[3]), Color(0.82, 0.9, 0.82))
		var dark: = EnvPBR.tree(v[0], "fir", Color(0.34, 0.4, 0.34))
		var dimp: = EnvPBR.impostor(v[0], float(v[2]), float(v[3]), Color(0.22, 0.27, 0.23))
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
			var rot: = Basis(Vector3.UP, float(f[3]) if (f as Array).size() > 3 else float(i2) * 2.399)
			i2 += 1
			var p: Vector3 = f[0]
			var d: = Vector2(p.x - e.x, p.z - e.z).length()
			var xf: = Transform3D(rot * Basis().scaled(Vector3.ONE * s), Vector3(p.x, - aabb.position.y * s, p.z))

			var ixf: = Transform3D(rot * Basis().scaled(Vector3.ONE * float(f[1])), Vector3(p.x, 0, p.z))

			near[vi].append(xf)
			far[vi].append(ixf)
		for vi in lib.size():
			var L: Dictionary = lib[vi]
			var tag: = "MenuFir" if pass_i == 0 else "MenuYew"
			var mm_mesh: Mesh = L.m if pass_i == 0 else L.dark
			var imp_mesh: Mesh = L.imp if pass_i == 0 else L.dimp
			# Swamp pass 2: per-cell LOD. One forest-wide MultiMesh measured its range from the forest centre, so mid-pan
			# the far cards ("MenuFir/MenuYew *_far") switched on right beside the lens = the dark blocky shapes.
			var lod_at: = NEAR + EnvPBR.CELL * 0.71
			if not (near[vi] as Array).is_empty():
				calls += EnvPBR.cells(root, mm_mesh, near[vi], "%s_%s_near" % [tag, L.name], 0.0, lod_at, pass_i == 0 and not low)
				near_n += (near[vi] as Array).size()
			if imp_mesh and not (far[vi] as Array).is_empty():
				calls += EnvPBR.cells(root, imp_mesh, far[vi], "%s_%s_far" % [tag, L.name], lod_at, 400.0)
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


static func _bare_fir(name: String) -> Mesh:
	var full: = EnvPBR.tree(name, "fir", Color(0.42, 0.38, 0.34))
	if full == null:
		return null
	var out: = ArrayMesh.new()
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
	m.albedo_color = Color(0.3, 0.27, 0.24)
	var n: = ThemePBR._tex("res://assets/cc0/materials/brown_mud/nor_gl.jpg")
	if n:
		m.normal_enabled = true
		m.normal_texture = n
	m.roughness = 0.6
	m.metallic_specular = 0.3
	m.uv1_scale = Vector3(16, 16, 1)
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


static func _build_swamp(root: Node3D, ce: Vector3, vd: Vector3, e: Vector3, pd: Vector3, rng: RandomNumberGenerator, key: String, low: bool) -> Dictionary:
	var st: = {}
	var swamp: = Node3D.new()
	swamp.name = "MenuSwamp"
	root.add_child(swamp)
	var ce2: = Vector2(ce.x, ce.z)
	var vd2: = Vector2(vd.x, vd.z)
	var pd2: = Vector2(pd.x, pd.z)
	var e2: = Vector2(e.x, e.z)

	var mud: = MeshInstance3D.new()
	mud.name = "SwampMud"
	var pm: = PlaneMesh.new()
	pm.size = Vector2(MUD_R * 2.0, MUD_R * 2.0)
	mud.mesh = pm
	mud.material_override = _mud_material()
	mud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mud.position = Vector3(ce.x, 0.04, ce.z) + vd * (MUD_R - 10.0)
	mud.rotation.y = atan2(vd.x, vd.z)
	swamp.add_child(mud)
	var mud_c: = Vector2(mud.position.x, mud.position.z)

	# Faint cold moon rim from behind the far trunks; main.gd shows it only at deep night.
	var rim: = OmniLight3D.new()
	rim.name = "SwampMoonRim"
	rim.light_color = Color(0.62, 0.7, 0.95)
	rim.light_energy = 0.45
	rim.light_specular = 0.6
	rim.omni_range = 62.0
	rim.omni_attenuation = 1.4
	rim.shadow_enabled = false
	rim.position = ce + vd * 74.0 + Vector3(0, 16.0, 0)
	rim.visible = false
	swamp.add_child(rim)

	var spots: Array = []
	var in_mud: = func(q: Vector2) -> bool:
		var r: = (q - mud_c).rotated(-atan2(vd.x, vd.z))
		return absf(r.x) < MUD_R - 2.0 and absf(r.y) < MUD_R - 2.0
	var take: = func(q: Vector2, rad: float, gap: float) -> bool:
		if not in_mud.call(q) or not clear_of_path(q, rad, e2, ce2, vd2, pd2):
			return false
		for s in spots:
			if (s as Vector2).distance_to(q) < gap:
				return false
		spots.append(q)
		return true
	# Point in band b, inside the visible cone, staggered by a golden-angle walk plus jitter.
	var band_pt: = func(b: int, k: int) -> Vector2:
		var lo: float = BANDS[b][0]
		var hi: float = BANDS[b][1]
		var a: = fposmod(float(k) * 0.618034 + rng.randf_range(-0.12, 0.12), 1.0) * 2.0 - 1.0
		return ce2 + vd2.rotated(a * 0.98) * rng.randf_range(lo, hi)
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
	var per_band: = [0, 0, 0]
	var counts: Array = MANGROVES[key]
	for b in 3:
		var k: = 0
		var got: = 0
		var tries: = 0
		while got < int(counts[b]) and tries < 400:
			tries += 1
			k += 1
			var s: = rng.randf_range(0.75, 1.05) + 0.2 * b + rng.randf_range(-0.1, 0.1)
			var q: Vector2 = band_pt.call(b, k)
			if not take.call(q, 2.6 * s, 3.4 + b * 0.8):
				continue
			got += 1
			var p: = Vector3(q.x, 0, q.y)
			var yaw: = rng.randf() * TAU
			var hb: = 0.0
			if not root_meshes.is_empty():
				var nr: = rng.randi_range(6, 9)
				for j in nr:
					var a: = yaw + TAU * j / nr + rng.randf_range(-0.25, 0.25)
					var v: = 0 if (j % 3 != 2 or root_meshes.size() < 2) else 1
					var pitch: = rng.randf_range(0.38, 0.55) if v == 0 else rng.randf_range(0.15, 0.3)
					var rs: = s * rng.randf_range(1.2, 1.6)
					var len: = 2.1 * rs
					hb = maxf(hb, sin(pitch) * len * 0.8)
					var bs: = Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, pitch) * Basis().scaled(Vector3.ONE * rs)
					var md: Dictionary = root_meshes[v]
					(root_x[v] as Array).append(Transform3D(bs, p + Vector3(0, sin(pitch) * len * 0.85, 0)) * (md.xf as Transform3D))
			if bare:
				var aabb: = bare.get_aabb()
				var cs: = rng.randf_range(1.5, 2.3) * s
				crowns.append(Transform3D(Basis(Vector3.UP, yaw).rotated(Vector3.RIGHT, rng.randf_range(-0.05, 0.05)).scaled(Vector3.ONE * cs), p + Vector3(0, hb * 0.8 - aabb.position.y * cs, 0)))
		per_band[b] = got
		n_m += got
	for v in root_meshes.size():
		if not (root_x[v] as Array).is_empty():
			var mmi: = TF.multi(swamp, root_meshes[v].mesh, root_x[v], "MangroveRoots_%d" % v, 150.0)
			if root_meshes[v].mat:
				mmi.material_override = root_meshes[v].mat
	var n_bi: = 0
	if bare:
		var bcounts: Array = BARE_ISLAND[key]
		for b in 3:
			var k: = 50
			var got: = 0
			var tries: = 0
			while got < int(bcounts[b]) and tries < 300:
				tries += 1
				k += 1
				var cs: = rng.randf_range(2.6, 3.6) + 0.35 * b
				var q: Vector2 = band_pt.call(b, k)
				if not take.call(q, 2.1 * cs, 4.0 + b):
					continue
				got += 1
				var lean: = rng.randf_range(-0.07, 0.07)
				crowns.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).rotated(Vector3.FORWARD, lean).scaled(Vector3.ONE * cs), Vector3(q.x, - bare.get_aabb().position.y * cs - 0.1, q.y)))
			n_bi += got
		TF.multi(swamp, bare, crowns, "MangroveCrownsBare", 160.0)

	var n_bf: = 0
	var bf_counts: Array = BARE_FIR[key]
	for fv in ["fir_a", "fir_b"]:
		var bfm: = _bare_fir(fv)
		if bfm == null:
			continue
		var bab: = bfm.get_aabb()
		var bx: Array = []
		for b in 3:
			var want: = int(ceil(float(bf_counts[b]) * 0.5))
			var got: = 0
			var tries: = 0
			var k: = 200 + b * 40 + (0 if fv == "fir_a" else 20)
			while got < want and tries < 300:
				tries += 1
				k += 1
				var h: = rng.randf_range(11.0, 17.0) + 2.5 * b
				var s: = h / maxf(bab.size.y, 0.01)
				var q: Vector2 = band_pt.call(b, k)
				if not take.call(q, maxf(bab.size.x, bab.size.z) * s * 0.3, 2.6 + b * 0.6):
					continue
				got += 1
				bx.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).rotated(Vector3.FORWARD, rng.randf_range(-0.06, 0.06)).scaled(Vector3.ONE * s), Vector3(q.x, - bab.position.y * s - 0.2, q.y)))
		if not bx.is_empty():
			TF.multi(swamp, bfm, bx, "SwampBareFir_" + fv, 170.0)
			n_bf += bx.size()
	st["bare_fir_trunks"] = n_bf

	var log: = EnvPBR.model("dead_tree_trunk_02")
	var n_log: = 0
	if log:
		var lx: Array = []
		for i in int(DEADFALL[key]):
			var s: = rng.randf_range(1.0, 1.6)
			var q: Vector2 = band_pt.call(1 if i % 2 == 0 else 2, 90 + i)
			if not take.call(q, 2.2 * s, 2.5):
				continue
			lx.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).rotated(Vector3.FORWARD, rng.randf_range(-0.12, 0.12)).scaled(Vector3.ONE * s), Vector3(q.x, -0.05, q.y)))
		n_log = lx.size()
		if n_log > 0:
			TF.multi(swamp, log, lx, "SwampDeadfall", 110.0)

	# Mossy rocks break up the mud; formations stay small and sunk so they never stand up as dark slabs.
	var lib: = _rock_lib()
	var n_r: = 0
	if not lib.is_empty():
		var groups: Array = []
		for r in lib.size():
			groups.append([[], [], []])
		var tries: = 0
		while n_r < int(ROCKS[key]) and tries < 2000:
			tries += 1
			var r: = rng.randi() % lib.size()
			var formation: = String(lib[r].name).contains("formation")
			var s: = rng.randf_range(0.8, 1.3) if formation else rng.randf_range(1.2, 3.0)
			var dist: = 2.0 + pow(rng.randf(), 1.4) * 66.0
			var q: = ce2 + vd2.rotated(rng.randf_range(-1.1, 1.1)) * dist
			if not take.call(q, 0.9 * s, 1.3):
				continue
			var b: = Basis(Vector3.UP, rng.randf() * TAU).rotated(Vector3.RIGHT, rng.randf_range(-0.15, 0.15)).scaled(Vector3.ONE * s)
			var aabb: AABB = (lib[r].lods[0] as Mesh).get_aabb()
			var sink: = 0.38 if formation else 0.22
			var xf: = Transform3D(b, Vector3(q.x, - aabb.position.y * s - aabb.size.y * s * sink, q.y))
			var band: = 0 if dist < 14.0 else (1 if dist < 32.0 else 2)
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
	st["mangroves_per_band"] = per_band
	st["bare_island_trees"] = n_bi
	st["deadfall_logs"] = n_log
	st["mossy_rocks"] = n_r
	st["mud_m"] = MUD_R * 2.0
	return st
