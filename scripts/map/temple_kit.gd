class_name TempleKit
extends RefCounted





static var _unit: Array = []
static var _mats: Dictionary = {}


static func unit_box() -> Array:
	if _unit.is_empty():
		var b: = BoxMesh.new()
		b.size = Vector3.ONE
		_unit = b.get_mesh_arrays()
	return _unit



static func mat(surface: String, bright: float = 1.0, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var key: = "%s@%.3f@%s" % [surface, bright, tint.to_html()]
	if _mats.has(key):
		return _mats[key]
	var m: StandardMaterial3D = Cc0Surfaces.copy(surface)
	m.albedo_color = Color(tint.r * bright, tint.g * bright, tint.b * bright, 1.0)
	_mats[key] = m
	return m


static func glow(color: Color, energy: float) -> StandardMaterial3D:
	var key: = "glow@%s@%.2f" % [color.to_html(), energy]
	if _mats.has(key):
		return _mats[key]
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	_mats[key] = m
	return m


class Batch:
	var verts: = PackedVector3Array()
	var normals: = PackedVector3Array()
	var tangents: = PackedFloat32Array()
	var uvs: = PackedVector2Array()
	var idx: = PackedInt32Array()

	func box(center: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY) -> void :
		var a: Array = TempleKit.unit_box()
		var bv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var bt: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
		var bu: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var bi: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var base: int = verts.size()
		for i in bv.size():
			verts.append(center + basis * (bv[i] * size))
			normals.append((basis * bn[i]).normalized())
			var t: Vector3 = (basis * Vector3(bt[i * 4], bt[i * 4 + 1], bt[i * 4 + 2])).normalized()
			tangents.append_array(PackedFloat32Array([t.x, t.y, t.z, bt[i * 4 + 3]]))
			uvs.append(bu[i])
		for i in bi:
			idx.append(base + i)

	func is_empty() -> bool:
		return idx.is_empty()

	func mesh() -> ArrayMesh:
		var arr: Array = []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = normals
		arr[Mesh.ARRAY_TANGENT] = tangents
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_INDEX] = idx
		var m: = ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m



static func instance(parent: Node3D, node_name: String, b: Batch, material: Material, range_begin: float, range_end: float) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = b.mesh()
	mi.material_override = material
	mi.visibility_range_begin = range_begin
	mi.visibility_range_end = range_end
	if range_end > 0.0:
		mi.visibility_range_end_margin = 8.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
	parent.add_child(mi)
	return mi


static func body(parent: Node3D, node_name: String = "Body") -> StaticBody3D:
	var sb: = StaticBody3D.new()
	sb.name = node_name
	sb.collision_layer = 1
	sb.collision_mask = 0
	parent.add_child(sb)
	return sb


static func collider(sb: StaticBody3D, center: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY) -> void :
	var cs: = CollisionShape3D.new()
	var bs: = BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.transform = Transform3D(basis, center)
	sb.add_child(cs)



static func solid(b: Batch, sb: StaticBody3D, center: Vector3, size: Vector3, basis: Basis = Basis.IDENTITY) -> void :
	b.box(center, size, basis)
	collider(sb, center, size, basis)



static func slab(b: Batch, sb: StaticBody3D, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, hole: Rect2 = Rect2()) -> void :
	var rects: Array[Rect2] = []
	if hole.size == Vector2.ZERO:
		rects.append(Rect2(x0, z0, x1 - x0, z1 - z0))
	else:
		var hx0: float = hole.position.x
		var hx1: float = hole.end.x
		var hz0: float = hole.position.y
		var hz1: float = hole.end.y
		if hz0 > z0:
			rects.append(Rect2(x0, z0, x1 - x0, hz0 - z0))
		if hz1 < z1:
			rects.append(Rect2(x0, hz1, x1 - x0, z1 - hz1))
		if hx0 > x0:
			rects.append(Rect2(x0, hz0, hx0 - x0, hz1 - hz0))
		if hx1 < x1:
			rects.append(Rect2(hx1, hz0, x1 - hx1, hz1 - hz0))
	for r in rects:
		var c: = Vector3(r.position.x + r.size.x * 0.5, (y0 + y1) * 0.5, r.position.y + r.size.y * 0.5)
		solid(b, sb, c, Vector3(r.size.x, y1 - y0, r.size.y))





static func stair(b: Batch, sb: StaticBody3D, top: Vector3, bottom: Vector3, width: float, steps: int, solid_fill: bool) -> void :
	var h: = Vector3(bottom.x - top.x, 0.0, bottom.z - top.z)
	var run: float = h.length()
	var hd: Vector3 = h / run
	var dy: float = top.y - bottom.y
	var bx: Vector3 = (bottom - top).normalized()
	var side: Vector3 = Vector3.UP.cross(hd).normalized()
	var by: Vector3 = side.cross(bx).normalized()
	if by.y < 0.0:
		by = - by
	var bz: Vector3 = bx.cross(by).normalized()
	var basis: = Basis(bx, by, bz)
	var th: = 0.3
	var length: float = (bottom - top).length()
	collider(sb, (top + bottom) * 0.5 - by * (th * 0.5), Vector3(length, th, width), basis)
	var flat: = Basis(hd, Vector3.UP, hd.cross(Vector3.UP).normalized())
	var tread: float = run / steps
	for i in steps:
		var s: float = (i + 0.5) * tread
		var ty: float = top.y - dy * (i + 0.5) / steps
		var p: Vector3 = top + hd * s
		if solid_fill:
			var hgt: float = ty - bottom.y
			if hgt < 0.05:
				continue
			b.box(Vector3(p.x, bottom.y + hgt * 0.5, p.z), Vector3(tread, hgt, width), flat)
		else:
			b.box(Vector3(p.x, ty - 0.04, p.z), Vector3(tread * 0.92, 0.08, width), flat)
	if not solid_fill:
		for sgn in [-1.0, 1.0]:
			var off: Vector3 = side * (width * 0.5 - 0.05) * float(sgn)
			b.box((top + bottom) * 0.5 - by * 0.12 + off, Vector3(length, 0.22, 0.08), basis)



static func stair_info(parent: Node3D, node_name: String, from_level: int, to_level: int, top: Vector3, bottom: Vector3) -> Node3D:
	var n: = Node3D.new()
	n.name = node_name
	n.set_meta("from_level", from_level)
	n.set_meta("to_level", to_level)
	n.set_meta("top", top)
	n.set_meta("bottom", bottom)
	n.add_to_group("map_stairs")
	parent.add_child(n)
	return n


static func marker(parent: Node3D, node_name: String, pos: Vector3, kind: String, level: int, piece: String, tier: String = "") -> Marker3D:
	var m: = Marker3D.new()
	m.name = node_name
	m.position = pos
	m.set_meta("kind", kind)
	m.set_meta("level", level)
	m.set_meta("piece", piece)
	if tier != "":
		m.set_meta("loot_tier", tier)
	m.add_to_group("map_%s_spot" % kind)
	m.add_to_group("%s_%s_spot" % [piece, kind])
	parent.add_child(m)
	return m



static func vines(b: Batch, rng: RandomNumberGenerator, a: Vector3, c: Vector3, top_y: float, max_len: float, out_dir: Vector3, count: int) -> void :
	for i in count:
		var t: float = rng.randf()
		var p: Vector3 = a.lerp(c, t) + out_dir * 0.04
		var ln: float = rng.randf_range(0.35, max_len)
		var w: float = rng.randf_range(0.18, 0.45)
		var along: Vector3 = (c - a).normalized()
		var bas: = Basis(along, Vector3.UP, along.cross(Vector3.UP).normalized())
		b.box(Vector3(p.x, top_y - ln * 0.5, p.z), Vector3(w, ln, 0.05), bas)



static func measure(root: Node, only_near: bool = true) -> Dictionary:
	var draws: = 0
	var tris: = 0
	var lights: = 0
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for ch in n.get_children():
			stack.append(ch)
		if n is MeshInstance3D:
			var mi: = n as MeshInstance3D
			if mi.mesh == null or (only_near and mi.visibility_range_begin > 0.0):
				continue
			for s in mi.mesh.get_surface_count():
				draws += 1
				var arr: Array = mi.mesh.surface_get_arrays(s)
				var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
				var vx: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				tris += (ix.size() if ix.size() > 0 else vx.size()) / 3
		elif n is Light3D:
			lights += 1
	return {"draw_calls": draws, "triangles": tris, "lights": lights}
