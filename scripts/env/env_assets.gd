class_name EnvAssets
extends RefCounted







const MODELS: = "res://assets/env/models/"
const TEXTURES: = "res://assets/env/textures/"

const NEAR: = 90.0
const MID: = 160.0
const FAR: = 320.0

static var _meshes: = {}
static var _mats: = {}
static var missing: Array[String] = []


static func has_model(key: String) -> bool:
	return ResourceLoader.exists(MODELS + key + ".glb")



static func mesh(key: String) -> Mesh:
	if _meshes.has(key):
		return _meshes[key]
	var out: Mesh = null
	if has_model(key):
		var ps: = load(MODELS + key + ".glb") as PackedScene
		if ps:
			var scene: = ps.instantiate()
			out = bake(scene)
			scene.free()
	if out == null and not missing.has(key):
		missing.append(key)
	_meshes[key] = out
	return out



static func mesh_or(key: String, fallback: Mesh) -> Mesh:
	var m: = mesh(key)
	return m if m else fallback




static func tinted(key: String, tint: Color, rough: = 0.9) -> Mesh:
	var ck: = "%s#%s" % [key, tint.to_html()]
	if _meshes.has(ck):
		return _meshes[ck]
	var base: = mesh(key)
	var out: Mesh = null
	if base:
		out = base.duplicate()
		for i in out.get_surface_count():
			var mat: = out.surface_get_material(i)
			if mat is BaseMaterial3D:
				var m2: BaseMaterial3D = mat.duplicate()
				m2.albedo_color = m2.albedo_color * tint
				m2.roughness = maxf(m2.roughness, rough)
				m2.metallic_specular = 0.25
				out.surface_set_material(i, m2)
	_meshes[ck] = out
	return out




static func bake(root: Node) -> Mesh:
	var parts: Array = []
	_collect(root, Transform3D.IDENTITY, parts, true)
	if parts.is_empty():
		return null
	if parts.size() == 1 and (parts[0][1] as Transform3D).is_equal_approx(Transform3D.IDENTITY):
		var only: MeshInstance3D = parts[0][0]
		var plain: = true
		for i in only.mesh.get_surface_count():
			plain = plain and only.get_surface_override_material(i) == null
		if plain:
			return only.mesh
	var tools: = {}
	var order: Array = []
	for p in parts:
		var mi: MeshInstance3D = p[0]
		var m: Mesh = mi.mesh
		for i in m.get_surface_count():
			if m.surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var mat: Material = mi.get_surface_override_material(i)
			if mat == null:
				mat = m.surface_get_material(i)
			if not tools.has(mat):
				var st: = SurfaceTool.new()
				st.begin(Mesh.PRIMITIVE_TRIANGLES)
				tools[mat] = st
				order.append(mat)
			(tools[mat] as SurfaceTool).append_from(m, i, p[1])
	var out: = ArrayMesh.new()
	for mat in order:
		var st: SurfaceTool = tools[mat]
		st.commit(out)
		out.surface_set_material(out.get_surface_count() - 1, mat)
	return out


static func _collect(n: Node, xf: Transform3D, out: Array, is_root: bool) -> void :
	var t: = xf
	if n is Node3D and not is_root:
		t = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		out.append([n, t])
	for c in n.get_children():
		_collect(c, t, out, false)



static func fit(key: String, h: float) -> float:
	var m: = mesh(key)
	if m == null:
		return 1.0
	var a: = m.get_aabb()
	return h / maxf(a.size.y, 0.01)



static func fit_len(key: String, l: float) -> float:
	var m: = mesh(key)
	if m == null:
		return 1.0
	var a: = m.get_aabb()
	return l / maxf(maxf(a.size.x, a.size.z), 0.01)





const CHUNK: = 96.0


static func multi(root: Node3D, m: Mesh, xforms: Array, node_name: String, reach: = MID, shadows: = false) -> MultiMeshInstance3D:
	var cells: = {}
	var keys: Array = []
	for x in xforms:
		var o: Vector3 = (x as Transform3D).origin
		var k: = Vector2i(floori(o.x / CHUNK), floori(o.z / CHUNK))
		if not cells.has(k):
			cells[k] = []
			keys.append(k)
		cells[k].append(x)
	var first: MultiMeshInstance3D = null
	for i in keys.size():
		var list: Array = cells[keys[i]]
		var mm: = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m
		mm.instance_count = list.size()
		for j in list.size():
			mm.set_instance_transform(j, list[j])
		var mmi: = MultiMeshInstance3D.new()
		mmi.name = node_name if i == 0 else "%s_%d" % [node_name, i]
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = reach + CHUNK * 0.71
		mmi.visibility_range_end_margin = 10.0
		root.add_child(mmi)
		if first == null:
			first = mmi
	return first


static func props(root: Node3D, key: String, xforms: Array, node_name: String, fallback: Mesh, reach: = MID, shadows: = false) -> MultiMeshInstance3D:
	return multi(root, mesh_or(key, fallback), xforms, node_name, reach, shadows)




static func instance(key: String, fallback: Mesh, xf: Transform3D, reach: = MID) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	mi.mesh = fallback if key == "" else mesh_or(key, fallback)
	mi.transform = xf
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = reach
	return mi



static func solid(root: Node3D, m: Mesh, xf: Transform3D, nav: = true, shrink: = 0.85) -> StaticBody3D:
	var a: = m.get_aabb()
	var body: = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	if nav:
		body.add_to_group(World.NAV_GROUP)
	var cs: = CollisionShape3D.new()
	var box: = BoxShape3D.new()
	var s: = xf.basis.get_scale()
	box.size = Vector3(a.size.x * s.x * shrink, a.size.y * s.y, a.size.z * s.z * shrink)
	cs.shape = box
	body.transform = Transform3D(xf.basis.orthonormalized(), xf.origin)
	cs.position = (a.position + a.size / 2) * s
	body.add_child(cs)
	root.add_child(body)
	return body




static func texture(name: String) -> Texture2D:
	var path: = TEXTURES + name + ".jpg"
	return load(path) as Texture2D if ResourceLoader.exists(path) else null




static func ground(name: String, size: Vector2, tile: float, tint: Color, rough: = 0.95) -> StandardMaterial3D:
	var key: = "%s|%s|%.1f|%s" % [name, size, tile, tint.to_html()]
	if _mats.has(key):
		return _mats[key]
	var m: = StandardMaterial3D.new()
	m.albedo_color = tint
	m.roughness = rough
	var tex: = texture(name)
	if tex:
		m.albedo_texture = tex
		m.uv1_scale = Vector3(size.x / tile, size.y / tile, 1.0)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mats[key] = m
	return m



static func flat(c: Color, rough: = 0.95) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


static func box(s: Vector3, c: Color) -> BoxMesh:
	var bm: = BoxMesh.new()
	bm.size = s
	bm.material = flat(c)
	return bm


static func cyl(r: float, h: float, c: Color, seg: = 8) -> CylinderMesh:
	var cm: = CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = seg
	cm.rings = 1
	cm.material = flat(c)
	return cm
