class_name LootPropKit
extends RefCounted






const VIS_END: = 160.0
const VIS_MARGIN: = 10.0
const DRAW_BUDGET: = 10
const TRI_BUDGET: = 5000
const MODEL_TRI_BUDGET: = 3000

static var _mats: = {}


static func mat_rusty() -> StandardMaterial3D:
	return _cached("rusty", func() -> StandardMaterial3D: return Cc0Surfaces.mat("rusty_metal"))


static func mat_wood() -> StandardMaterial3D:
	return _cached("wood", func() -> StandardMaterial3D: return Cc0Surfaces.mat("wooden_planks"))


static func mat_paint(tint: Color) -> StandardMaterial3D:
	var key: = "paint:%s" % tint.to_html(false)
	if _mats.has(key):
		return _mats[key]
	var m: StandardMaterial3D = Cc0Surfaces.copy("rusty_metal")
	m.albedo_color = tint
	_mats[key] = m
	return m


static func mat_rubber() -> StandardMaterial3D:
	return _plain("rubber", Color("1a1a1a"), 0.95, 0.0)


static func mat_glass() -> StandardMaterial3D:
	return _plain("glass", Color("1c2428"), 0.18, 0.15)


static func mat_dark() -> StandardMaterial3D:
	return _plain("dark", Color("1a1614"), 0.92, 0.0)


static func mat_canvas(tint: = Color("5a6248")) -> StandardMaterial3D:
	var key: = "canvas:%s" % tint.to_html(false)
	if _mats.has(key):
		return _mats[key]
	var m: StandardMaterial3D = EnvPBR.material("res://assets/env/pbr/acg_fabric047/", {"tint": tint, "uv": Vector2(2, 2)})
	if m == null:
		m = StandardMaterial3D.new()
		m.albedo_color = tint
		m.roughness = 0.9
	_mats[key] = m
	return m


static func mat_jerry() -> StandardMaterial3D:
	return _cached("jerry", func() -> StandardMaterial3D:
		return EnvPBR.material("res://assets/env/pbr/metal_jerrycan_green/"))


static func mat_ammo() -> StandardMaterial3D:
	return _cached("ammo", func() -> StandardMaterial3D:
		return EnvPBR.material("res://assets/env/pbr/ammo_box/"))


static func mat_med() -> StandardMaterial3D:
	return _cached("med", func() -> StandardMaterial3D:
		return EnvPBR.material("res://assets/env/pbr/medical_box/"))


static func _plain(key: String, color: Color, rough: float, metal: float) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m: = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = 0.25
	_mats[key] = m
	return m


static func _cached(key: String, make: Callable) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m: StandardMaterial3D = make.call()
	if m == null:
		m = StandardMaterial3D.new()
		m.albedo_color = Color("5a4a40")
		m.roughness = 0.9
	_mats[key] = m
	return m


static func xf(pos: Vector3, rot: = Vector3.ZERO, scl: = Vector3.ONE) -> Transform3D:
	var b: = Basis.from_euler(rot)
	b = b.scaled(scl)
	return Transform3D(b, pos)


class Batch:
	var _st: Dictionary = {}

	func add_box(size: Vector3, xform: Transform3D, mat: Material) -> void :
		var mesh: = BoxMesh.new()
		mesh.size = size
		_append(mesh, xform, mat)

	func add_cyl(radius: float, height: float, xform: Transform3D, mat: Material, segs: = 10) -> void :
		var mesh: = CylinderMesh.new()
		mesh.top_radius = radius
		mesh.bottom_radius = radius
		mesh.height = height
		mesh.radial_segments = segs
		mesh.rings = 1
		_append(mesh, xform, mat)

	func _append(mesh: PrimitiveMesh, xform: Transform3D, mat: Material) -> void :
		if not _st.has(mat):
			var st: = SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			_st[mat] = st
		(_st[mat] as SurfaceTool).append_from(mesh, 0, xform)

	func commit(root: Node3D, vis_end: float = VIS_END) -> int:
		var n: = 0
		for mat in _st:
			var st: SurfaceTool = _st[mat]
			st.generate_normals()
			st.generate_tangents()
			var mi: = MeshInstance3D.new()
			mi.mesh = st.commit()
			mi.material_override = mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			mi.visibility_range_end = vis_end
			mi.visibility_range_end_margin = VIS_MARGIN
			root.add_child(mi)
			n += 1
		return n


static func add_body(root: Node3D, boxes: Array) -> StaticBody3D:
	var body: = StaticBody3D.new()
	body.name = "Collision"
	body.collision_layer = 1
	body.collision_mask = 0
	for e in boxes:
		var col: = CollisionShape3D.new()
		var sh: = BoxShape3D.new()
		sh.size = e[0]
		col.shape = sh
		col.transform = e[1]
		body.add_child(col)
	root.add_child(body)
	return body


static func measure(node: Node) -> Dictionary:
	return _measure_walk(node)


static func _measure_walk(node: Node) -> Dictionary:
	var draws: = 0
	var tris: = 0
	var mats: = {}
	var bodies: = 0
	var shapes: = 0
	var stack: Array = [node]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is StaticBody3D:
			bodies += 1
		if n is CollisionShape3D and (n as CollisionShape3D).shape != null:
			shapes += 1
		if n is MeshInstance3D:
			var mi: = n as MeshInstance3D
			if mi.mesh:
				draws += 1
				tris += _mesh_tris(mi.mesh)
				var mat: = mi.material_override
				if mat == null and mi.mesh.get_surface_count() > 0:
					mat = mi.mesh.surface_get_material(0)
				if mat:
					mats[mat] = true
		for c in n.get_children():
			stack.append(c)
	return {"draws": draws, "tris": tris, "materials": mats.size(), "bodies": bodies, "shapes": shapes}


static func _mesh_tris(mesh: Mesh) -> int:
	var tris: = 0
	for i in mesh.get_surface_count():
		var arr: Array = mesh.surface_get_arrays(i)
		if arr.is_empty():
			continue
		var idx = arr[Mesh.ARRAY_INDEX]
		if idx and idx.size() > 0:
			tris += int(idx.size() / 3)
		else:
			var verts = arr[Mesh.ARRAY_VERTEX]
			if verts:
				tris += int(verts.size() / 3)
	return tris



static func add_env_model(parent: Node3D, key: String, tint: Color, length_m: = 0.0) -> MeshInstance3D:
	var mesh: Mesh = EnvAssets.tinted(key, tint, 0.95)
	if mesh == null:
		push_warning("LootPropKit: missing model %s" % key)
		return null
	var mi: = MeshInstance3D.new()
	mi.name = key.get_file()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mi.visibility_range_end = VIS_END
	mi.visibility_range_end_margin = VIS_MARGIN
	var a: = mesh.get_aabb()
	var s: = 1.0
	if length_m > 0.0:
		s = length_m / maxf(maxf(a.size.x, a.size.z), 0.01)
		mi.scale = Vector3(s, s, s)
	mi.position.y = - a.position.y * s
	parent.add_child(mi)
	return mi





static func add_glb_model(parent: Node3D, path: String, tint: Color, length_m: = 0.0) -> MeshInstance3D:
	if not ResourceLoader.exists(path):
		push_warning("LootPropKit: missing model %s" % path)
		return null
	var ck: = "%s#%s#%s" % [path, tint.to_html(), str(length_m)]
	if not _mats.has("mesh:" + ck):
		var ps: = load(path) as PackedScene
		if ps == null:
			push_warning("LootPropKit: could not load %s" % path)
			return null
		var scene: = ps.instantiate()
		var baked: Mesh = EnvAssets.bake(scene)
		scene.free()
		if baked == null:
			push_warning("LootPropKit: no mesh in %s" % path)
			return null
		var tinted: Mesh = baked.duplicate()
		for i in tinted.get_surface_count():
			var mat: = tinted.surface_get_material(i)
			if mat is BaseMaterial3D:
				var m2: BaseMaterial3D = mat.duplicate()
				m2.albedo_color = m2.albedo_color * tint
				m2.roughness = maxf(m2.roughness, 0.95)
				m2.metallic_specular = 0.25
				tinted.surface_set_material(i, m2)
		_mats["mesh:" + ck] = tinted
	var mesh: Mesh = _mats["mesh:" + ck]
	var mi: = MeshInstance3D.new()
	mi.name = path.get_file().get_basename()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mi.visibility_range_end = VIS_END
	mi.visibility_range_end_margin = VIS_MARGIN
	var a: = mesh.get_aabb()
	var s: = 1.0
	if length_m > 0.0:
		s = length_m / maxf(maxf(a.size.x, a.size.z), 0.01)
		mi.scale = Vector3(s, s, s)
	mi.position.y = - a.position.y * s
	parent.add_child(mi)
	return mi


static func add_model_body(parent: Node3D, mi: MeshInstance3D, shrink: = 0.9) -> StaticBody3D:
	if mi == null or mi.mesh == null:
		return null
	var a: = mi.mesh.get_aabb()
	var s: = mi.scale
	var size: = Vector3(a.size.x * s.x * shrink, a.size.y * s.y, a.size.z * s.z * shrink)
	var center: = Vector3(
		(a.position.x + a.size.x * 0.5) * s.x + mi.position.x, 
		(a.position.y + a.size.y * 0.5) * s.y + mi.position.y, 
		(a.position.z + a.size.z * 0.5) * s.z + mi.position.z
	)
	return add_body(parent, [[size, xf(center)]])



static func sit_on_ground(body: Node3D) -> void :
	var min_y: = 1000000000.0
	var found: = false
	for node in body.find_children("*", "MeshInstance3D", true, false):
		var mi: = node as MeshInstance3D
		if mi.mesh == null:
			continue
		var a: = mi.mesh.get_aabb()
		var local: = mi.transform
		for i in 8:
			var p: = Vector3(
				a.position.x + (a.size.x if (i & 1) else 0.0), 
				a.position.y + (a.size.y if (i & 2) else 0.0), 
				a.position.z + (a.size.z if (i & 4) else 0.0)
			)
			var q: Vector3 = local * p
			if q.y < min_y:
				min_y = q.y
			found = true
	if found:
		body.position.y -= min_y
