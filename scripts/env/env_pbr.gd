class_name EnvPBR
extends RefCounted








const PBR: = "res://assets/env/pbr/"
const TREES: = "res://assets/env/trees/"

static var _mats: = {}
static var _meshes: = {}
static var missing: Array[String] = []


static func tex(path: String) -> Texture2D:
	return load(path) as Texture2D if ResourceLoader.exists(path) else null





static func material(base: String, opts: = {}) -> StandardMaterial3D:
	var key: = base + str(opts)
	if _mats.has(key):
		return _mats[key]
	var m: = StandardMaterial3D.new()
	var diff: = tex(base + "diff.png")
	if diff == null:
		diff = tex(base + "diff.jpg")
	if diff == null:
		if not missing.has(base):
			missing.append(base)
		m.albedo_color = opts.get("tint", Color(0.4, 0.38, 0.33))
	else:
		m.albedo_texture = diff
		m.albedo_color = opts.get("tint", Color.WHITE)
	var nor: = tex(base + "nor.jpg")
	if nor:
		m.normal_enabled = true
		m.normal_texture = nor
	var arm: = tex(base + "arm.jpg")
	if arm:
		m.roughness = 1.0
		m.roughness_texture = arm
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.metallic = 1.0
		m.metallic_texture = arm
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	else:
		m.roughness = float(opts.get("rough", 0.9))
		m.metallic_specular = 0.3
	if opts.has("uv"):
		var uv: Vector2 = opts.uv
		m.uv1_scale = Vector3(uv.x, uv.y, 1.0)
	if opts.get("leaf", false):
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.alpha_scissor_threshold = 0.45
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.85
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mats[key] = m
	return m




static func model(name: String) -> Mesh:
	if _meshes.has(name):
		return _meshes[name]
	var out: Mesh = _load_glb(PBR + name + "/model.glb")
	if out:
		out = out.duplicate()
		var mat: = material(PBR + name + "/")
		for i in out.get_surface_count():
			out.surface_set_material(i, mat)
	elif not missing.has(name):
		missing.append(name)
	_meshes[name] = out
	return out


static func _load_glb(path: String) -> Mesh:
	if not ResourceLoader.exists(path):
		return null
	var ps: = load(path) as PackedScene
	if ps == null:
		return null
	var scene: = ps.instantiate()
	var m: = EnvAssets.bake(scene)
	scene.free()
	return m




static func tree(name: String, species: String, tint: = Color.WHITE) -> Mesh:
	var key: = "tree:%s:%s" % [name, tint.to_html()]
	if _meshes.has(key):
		return _meshes[key]
	var out: Mesh = _load_glb(TREES + name + "/model.glb")
	if out:
		out = out.duplicate()
		var bark: = material(TREES + species + "_bark_", {"tint": tint})
		var leaf: = material(TREES + species + "_leaf_", {"leaf": true, "tint": tint})
		# GDRE-recovered glbs lost surface + material names, so the old "no name" test missed and the
		# needle cards got the opaque bark material (solid dark quads in the swamp). Fall back to surface 1 = leaves.
		var named: = false
		for i in out.get_surface_count():
			var m0: = out.surface_get_material(i)
			var n0: = ((out as ArrayMesh).surface_get_name(i) if out is ArrayMesh else "") + (String(m0.resource_name) if m0 else "")
			if n0.to_lower().contains("leaf") or n0.to_lower().contains("bark"):
				named = true
		for i in out.get_surface_count():
			var mat: = out.surface_get_material(i)
			var sname: = (out as ArrayMesh).surface_get_name(i) if out is ArrayMesh else ""
			var is_leaf: = sname.to_lower().contains("leaf") or (mat != null and String(mat.resource_name).to_lower().contains("leaf"))
			if not named:
				is_leaf = i == 1
			out.surface_set_material(i, leaf if is_leaf else bark)
	elif not missing.has(name):
		missing.append(name)
	_meshes[key] = out
	return out




static func impostor(name: String, w: float, h: float, tint: = Color.WHITE) -> Mesh:
	var key: = "imp:%s:%.2f:%.2f:%s" % [name, w, h, tint.to_html()]
	if _meshes.has(key):
		return _meshes[key]
	var t: = tex(TREES + name + "/imp.png")
	if t == null:
		_meshes[key] = null
		return null
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for a in [0.0, PI / 2]:
		var d: = Vector3(cos(a), 0, sin(a)) * (w / 2)
		var corners: = [[ - d, Vector2(0, 1)], [d, Vector2(1, 1)], [d + Vector3(0, h, 0), Vector2(1, 0)], [ - d + Vector3(0, h, 0), Vector2(0, 0)]]
		for i in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv(corners[i][1])
			st.add_vertex(corners[i][0])
	var m: = st.commit()
	var mat: = StandardMaterial3D.new()
	mat.albedo_texture = t
	mat.albedo_color = tint
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 1.0
	m.surface_set_material(0, mat)
	_meshes[key] = m
	return m




const CELL: = 32.0


static func cells(root: Node3D, m: Mesh, xforms: Array, node_name: String, begin: float, end: float, shadows: = false) -> int:
	var by: = {}
	for x in xforms:
		var o: Vector3 = (x as Transform3D).origin
		var k: = Vector2i(floori(o.x / CELL), floori(o.z / CELL))
		if not by.has(k):
			by[k] = []
		by[k].append(x)
	var n: = 0
	for k in by:
		var list: Array = by[k]
		var mm: = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m
		mm.instance_count = list.size()
		for j in list.size():
			mm.set_instance_transform(j, list[j])
		var mmi: = MultiMeshInstance3D.new()
		mmi.name = "%s_%d" % [node_name, n]
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_begin = begin
		mmi.visibility_range_begin_margin = 4.0 if begin > 0 else 0.0
		mmi.visibility_range_end = end
		mmi.visibility_range_end_margin = 4.0
		root.add_child(mmi)
		n += 1
	return n
