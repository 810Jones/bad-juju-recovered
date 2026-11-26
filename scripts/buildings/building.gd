class_name Building
extends Node3D






const CUT: = 1.0
const THICK: = 0.2
const DOOR_HEAD: = 2.1
const ARCH_HEAD: = 2.3
const SILL: = 0.9
const WINDOW_HEAD: = 2.1
const SHOP_SILL: = 0.5
const SHOP_HEAD: = 2.6
const BAY_HEAD: = 3.0
const FLOOR_TOP: = 0.04
const ROOF_RISE: = 2.0

const SLOT_META: = "slot_theme"
const EAVE: = 0.5

var id: = ""
var plan: Dictionary
var rooms: Array = []

var doorways: Array[Dictionary] = []
var roof: Node3D
var upper_walls: Node3D
var cut_caps: Node3D


var _leaf_requests: Array[Dictionary] = []

var _blockers: Array[Rect2] = []

var breathe: Callable


static var _unit_arrays: = {}


func build() -> void :
	rooms = plan.rooms
	upper_walls = _group("UpperWalls")
	cut_caps = _group("CutCaps")
	cut_caps.visible = false
	for r in rooms:
		var rect: Rect2 = r.rect
		_box(self, Vector3(rect.size.x, FLOOR_TOP, rect.size.y), Vector3(rect.get_center().x, FLOOR_TOP / 2, rect.get_center().y), r.floor)
	for w in plan.walls:
		_build_wall(w)
		await _breathe()
	for f in plan.furniture:
		_place_furniture(f)
		await _breathe()

	for s in plan.slots:
		var kind: String = s[6] if s.size() > 6 else Furniture.SLOT_FURNITURE[s[0]]
		var piece: = _place_furniture([kind, s[1], s[2], s[3]], s[5] if s.size() > 5 else FLOOR_TOP)
		piece.set_meta(SLOT_META, s[0])
		await _breathe()
	_hang_doors()
	await _breathe()
	if plan.get("roof", "gable") == "flat":
		_build_flat_roof()
	else:
		_build_roof()
	if plan.has("sign"):
		_build_sign(plan.sign)
	for p in plan.get("pads", []):
		_box(self, Vector3(p[2], 0.03, p[3]), Vector3(p[0], 0.015, p[1]), p[4])
	_build_porches()
	await _breathe()
	await _dress()
	await _breathe()
	_build_sensor()
	await _breathe()


func footprint() -> Rect2:
	var size: Vector2 = plan.size
	return Rect2( - size / 2, size)


func room_at(pos: Vector3) -> String:
	return plan_room_at(plan, transform, pos)




static func plan_room_at(p: Dictionary, t: Transform3D, pos: Vector3) -> String:
	var local: = t.affine_inverse() * pos
	var at: = Vector2(local.x, local.z)
	for r in p.rooms:
		if r.rect.has_point(at):
			return r.name
	return ""


func contains(pos: Vector3) -> bool:
	return room_at(pos) != ""



func get_slots() -> Array[Dictionary]:
	return plan_slots(plan, id, transform, rotation.y)




static func plan_slots(p: Dictionary, building_id: String, t: Transform3D, rot_y: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in p.slots:
		var y: float = s[5] if s.size() > 5 else FLOOR_TOP
		out.append({"pos": t * Vector3(s[1], y, s[2]), "rot_y": rot_y + float(s[3]), "theme": s[0], "building": building_id, "room": s[4]})
	return out





func bake_meshes() -> void :
	for group in [self, upper_walls, roof, cut_caps]:
		var found: Array[MeshInstance3D] = []
		_collect_meshes(group, group, found)

		var parts: = {}
		var materials: = {}
		for mi in found:
			var t: = mi.transform
			var p: = mi.get_parent()
			while p != group:
				t = p.transform * t
				p = p.get_parent()
			var mat: Material = mi.material_override
			var key: = "%d:%d" % [mi.cast_shadow, mat.get_instance_id()]
			if not parts.has(key):
				parts[key] = []
				materials[key] = [mat, mi.cast_shadow]
			parts[key].append([mi.mesh, t])
			mi.get_parent().remove_child(mi)
			mi.free()
			await _breathe()
		var merged: = {}
		for key in parts:
			var shadow: int = materials[key][1]
			if not merged.has(shadow):
				var inst: = MeshInstance3D.new()
				inst.mesh = ArrayMesh.new()
				inst.cast_shadow = shadow
				inst.name = "Baked"
				group.add_child(inst)
				merged[shadow] = inst
			var mesh: ArrayMesh = merged[shadow].mesh
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, await _merge(parts[key]))
			mesh.surface_set_material(mesh.get_surface_count() - 1, materials[key][0])




func _merge(parts: Array) -> Array:
	var verts: = PackedVector3Array()
	var normals: = PackedVector3Array()
	var tangents: = PackedFloat32Array()
	var uvs: = PackedVector2Array()
	var indices: = PackedInt32Array()
	for part in parts:
		var shape: = _unit_shape(part[0])
		var a: Array = shape[0]
		var xf: Transform3D = part[1] * Transform3D(Basis.from_scale(shape[1]), Vector3.ZERO)
		var stretch: Vector3 = shape[1]
		var part_basis: Basis = part[1].basis
		var base: = verts.size()
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var tan: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
		for i in v.size():
			verts.append(xf * v[i])
			normals.append((part_basis * (n[i] / stretch)).normalized())
			var tv: = (xf.basis * Vector3(tan[i * 4], tan[i * 4 + 1], tan[i * 4 + 2])).normalized()
			tangents.append_array([tv.x, tv.y, tv.z, tan[i * 4 + 3]])
		uvs.append_array(a[Mesh.ARRAY_TEX_UV])
		for idx in a[Mesh.ARRAY_INDEX]:
			indices.append(base + idx)
		await _breathe()
	var arrays: = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = tangents
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	return arrays





static func _unit_shape(m: Mesh) -> Array:
	var key: String
	var scale: = Vector3.ONE
	var unit: PrimitiveMesh
	if m is BoxMesh and m.subdivide_width == 0 and m.subdivide_height == 0 and m.subdivide_depth == 0:
		key = "box"
		scale = m.size
		unit = BoxMesh.new()
	elif m is CylinderMesh and m.top_radius == m.bottom_radius:
		key = "cylinder:%d:%d:%s:%s" % [m.radial_segments, m.rings, m.cap_top, m.cap_bottom]
		scale = Vector3(m.top_radius, m.height, m.top_radius)
		var c: = CylinderMesh.new()
		c.top_radius = 1.0
		c.bottom_radius = 1.0
		c.height = 1.0
		c.radial_segments = m.radial_segments
		c.rings = m.rings
		c.cap_top = m.cap_top
		c.cap_bottom = m.cap_bottom
		unit = c
	elif m is PrismMesh and m.subdivide_width == 0 and m.subdivide_height == 0 and m.subdivide_depth == 0:
		key = "prism:%s" % m.left_to_right
		scale = m.size
		var pr: = PrismMesh.new()
		pr.left_to_right = m.left_to_right
		unit = pr
	else:
		return [m.surface_get_arrays(0), scale]
	if not _unit_arrays.has(key):
		_unit_arrays[key] = unit.surface_get_arrays(0)
	return [_unit_arrays[key], scale]


func _breathe() -> void :
	if breathe.is_valid():
		await breathe.call()




func _collect_meshes(node: Node, group: Node3D, out: Array[MeshInstance3D]) -> void :
	for child in node.get_children():
		if child != group and child in [upper_walls, roof, cut_caps]:
			continue
		if child is MeshInstance3D and not child.has_meta(Furniture.OWN_UV):
			out.append(child)
		_collect_meshes(child, group, out)


func set_cutaway(on: bool) -> void :
	roof.visible = not on
	upper_walls.visible = not on
	cut_caps.visible = on




func _group(n: String) -> Node3D:
	var g: = Node3D.new()
	g.name = n
	add_child(g)
	return g


func _build_wall(w: Dictionary) -> void :
	var a: Vector2 = w.a
	var b: Vector2 = w.b
	var along_x: = is_equal_approx(a.y, b.y)
	var normal: = Vector2(0, 1) if along_x else Vector2(1, 0)
	var lo: = minf(a.x, b.x) if along_x else minf(a.y, b.y)
	var hi: = maxf(a.x, b.x) if along_x else maxf(a.y, b.y)
	var line: = a.y if along_x else a.x


	var fp: = footprint()
	var grow: = THICK / 2 if along_x else - THICK / 2
	if _on_corner(Vector2(lo, line) if along_x else Vector2(line, lo), fp):
		lo -= grow
	if _on_corner(Vector2(hi, line) if along_x else Vector2(line, hi), fp):
		hi += grow


	var cuts: = [lo, hi]
	for r in rooms:
		var rect: Rect2 = r.rect
		for e in ([rect.position.x, rect.end.x] if along_x else [rect.position.y, rect.end.y]):
			if e > lo + 0.01 and e < hi - 0.01:
				cuts.append(e)
	var holes: = []
	for o in w.open:
		var c: float = o[1]
		var half: float = o[2] / 2.0
		var mid: = Vector2(c, line) if along_x else Vector2(line, c)
		var hole: = {"kind": o[0], "from": c - half, "to": c + half, "sides": [_room_local(mid + normal * 0.6), _room_local(mid - normal * 0.6)]}
		holes.append(hole)
		cuts.append(c - half)
		cuts.append(c + half)
		if o[0] in ["door", "arch", "bay"]:
			doorways.append({"pos": mid, "normal": normal, "width": o[2], "kind": o[0], "exterior": hole.sides.has("")})
		if o[0].begins_with("window"):
			_window(hole.from, hole.to, line, along_x, normal, hole.sides, o[0] == "window_boarded", SILL, WINDOW_HEAD)
		elif o[0] == "shopfront":
			_window(hole.from, hole.to, line, along_x, normal, hole.sides, false, SHOP_SILL, SHOP_HEAD)
		elif o[0] == "door":
			_leaf_requests.append({"from": hole.from, "to": hole.to, "line": line, "along_x": along_x, "normal": normal, "sides": hole.sides})
	cuts.sort()

	for i in cuts.size() - 1:
		var s0: float = cuts[i]
		var s1: float = cuts[i + 1]
		if s1 - s0 < 0.005:
			continue
		var kind: = "solid"
		for h in holes:
			if s0 >= h.from - 0.001 and s1 <= h.to + 0.001:
				kind = h.kind
		_wall_span(s0, s1, line, along_x, normal, kind)


func _on_corner(p: Vector2, fp: Rect2) -> bool:
	return (is_equal_approx(p.x, fp.position.x) or is_equal_approx(p.x, fp.end.x))\
	and (is_equal_approx(p.y, fp.position.y) or is_equal_approx(p.y, fp.end.y))


func _room_local(p: Vector2) -> String:
	for r in rooms:
		if r.rect.has_point(p):
			return r.name
	return ""


func _room(n: String) -> Dictionary:
	for r in rooms:
		if r.name == n:
			return r
	push_error("Building %s: no room named '%s'" % [id, n])
	return rooms[0]




func _wall_span(s0: float, s1: float, line: float, along_x: bool, normal: Vector2, kind: String) -> void :
	var mid_s: = (s0 + s1) / 2
	var mid: = Vector2(mid_s, line) if along_x else Vector2(line, mid_s)
	var sides: = [_room_local(mid + normal * 0.3), _room_local(mid - normal * 0.3)]
	var h: float = plan.height
	var bands: = []
	match kind:
		"solid":
			bands = [[0.0, CUT, false], [CUT, h, true]]
		"door":
			bands = [[DOOR_HEAD, h, true]]
		"arch":
			bands = [[ARCH_HEAD, h, true]]
		"bay":
			bands = [[BAY_HEAD, h, true]]
		"shopfront":
			bands = [[0.0, SHOP_SILL, false], [SHOP_HEAD, h, true]]
		_:
			bands = [[0.0, SILL, false], [WINDOW_HEAD, h, true]]
	for band in bands:
		for k in 2:
			var sign: = 1.0 if k == 0 else -1.0
			var room: String = sides[k]
			var m: String = plan.siding if room == "" else _room(room).wall
			_wall_box(s0, s1, band[0], band[1], line, along_x, normal * sign * THICK / 4, THICK / 2, m, upper_walls if band[2] else self)
	if kind == "solid":
		_wall_box(s0, s1, CUT, CUT + 0.02, line, along_x, Vector2.ZERO, THICK + 0.01, "cut", cut_caps)
	if kind in ["door", "arch", "bay"]:
		return
	_wall_collider(s0, s1, line, along_x, h)

	for k in 2:
		if sides[k] == "":
			var sign: = 1.0 if k == 0 else -1.0
			_wall_box(s0, s1, 0.0, 0.35, line, along_x, normal * sign * (THICK / 2 + 0.02), 0.04, "floor_concrete", self)


func _wall_box(s0: float, s1: float, y0: float, y1: float, line: float, along_x: bool, off: Vector2, thick: float, m: String, parent: Node3D) -> MeshInstance3D:
	var len: = s1 - s0
	var mid: = (s0 + s1) / 2
	var size: = Vector3(len, y1 - y0, thick) if along_x else Vector3(thick, y1 - y0, len)
	var pos: = Vector3(mid + off.x, (y0 + y1) / 2, line + off.y) if along_x else Vector3(line + off.x, (y0 + y1) / 2, mid + off.y)
	return _box(parent, size, pos, m)


func _wall_collider(s0: float, s1: float, line: float, along_x: bool, h: float) -> void :
	var len: = s1 - s0
	var mid: = (s0 + s1) / 2
	var size: = Vector3(len, h, THICK) if along_x else Vector3(THICK, h, len)
	var pos: = Vector3(mid, h / 2, line) if along_x else Vector3(line, h / 2, mid)
	add_child(_static_box(size, pos))


func _static_box(size: Vector3, pos: Vector3) -> StaticBody3D:
	var body: = StaticBody3D.new()
	body.collision_layer = 1
	body.add_to_group(World.NAV_GROUP)
	var shape: = CollisionShape3D.new()
	var box: = BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = pos
	body.add_child(shape)
	return body


func _window(s0: float, s1: float, line: float, along_x: bool, normal: Vector2, sides: Array, boarded: bool, sill: float, head: float) -> void :
	_wall_box(s0 - 0.05, s1 + 0.05, sill - 0.04, sill, line, along_x, Vector2.ZERO, THICK + 0.08, "trim", self)
	_wall_box(s0 - 0.05, s1 + 0.05, head, head + 0.06, line, along_x, Vector2.ZERO, THICK + 0.06, "trim", upper_walls)
	var glass: = _wall_box(s0, s1, sill, head, line, along_x, Vector2.ZERO, 0.02, "", upper_walls)
	glass.material_override = BuildingMaterials.glass()
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not boarded:
		return

	var out_sign: = 1.0 if sides[0] == "" else -1.0
	for i in 3:
		var y: = SILL + 0.2 + i * 0.4
		var plank: = _wall_box(s0 - 0.15, s1 + 0.15, y - 0.09, y + 0.09, line, along_x, normal * out_sign * (THICK / 2 + 0.03), 0.04, "wood_dark", upper_walls)
		var tilt: = (i - 1) * 0.08
		if along_x:
			plank.rotation.z = tilt
		else:
			plank.rotation.x = tilt




func _hang_doors() -> void :
	for d in _leaf_requests:
		var w: float = d.to - d.from - 0.06
		var n: Vector2 = d.normal
		var options: = []
		for into in [1.0, -1.0]:
			if d.sides[0 if into > 0 else 1] == "":
				continue
			for at in [d.from + 0.03, d.to - 0.03]:
				var hinge: = Vector2(at, d.line) if d.along_x else Vector2(d.line, at)
				var tip: Vector2 = hinge + n * into * w
				var swing: = Rect2(hinge, Vector2.ZERO).expand(tip).grow(0.05)
				options.append({"hinge": hinge, "into": into, "clear": not _blockers.any( func(r): return r.intersects(swing))})
		var pick: Dictionary = options[0]
		for o in options:
			if o.clear:
				pick = o
				break
		var leaf: = Node3D.new()
		leaf.position = Vector3(pick.hinge.x, 0, pick.hinge.y)
		upper_walls.add_child(leaf)
		var size: = Vector3(0.05, 2.02, w) if d.along_x else Vector3(w, 2.02, 0.05)
		_box(leaf, size, Vector3(n.x, 0, n.y) * pick.into * w / 2 + Vector3(0, 1.03, 0), "wood_dark")
		if d.sides.has(""):
			leaf.rotation.y = 0.3 * pick.into
			leaf.rotation.x = 0.05 if d.along_x else 0.0
			leaf.rotation.z = 0.0 if d.along_x else 0.05




func _place_furniture(f: Array, y: = FLOOR_TOP) -> Node3D:
	var kind: String = f[0]
	var node: = Furniture.build(kind)
	node.position = Vector3(f[1], y, f[2])
	node.rotation.y = f[3]
	add_child(node)
	var high: = Node3D.new()
	high.transform = node.transform
	for part in node.get_children():
		if part.has_meta(Furniture.HIGH):
			part.reparent(high, false)
	if high.get_child_count() > 0:
		upper_walls.add_child(high)
	else:
		high.free()
	if kind in Furniture.SOLID:
		_furniture_collider(node)
	return node



func _furniture_collider(node: Node3D) -> void :
	var aabb: = AABB()
	var first: = true
	for mi in node.get_children():
		if mi is MeshInstance3D:
			var local: AABB = mi.transform * mi.get_aabb()
			aabb = local if first else aabb.merge(local)
			first = false
	if first:
		return
	node.add_child(_static_box(aabb.size, aabb.get_center()))
	var placed: AABB = node.transform * aabb
	_blockers.append(Rect2(placed.position.x, placed.position.z, placed.size.x, placed.size.z))




func _build_roof() -> void :
	roof = _group("Roof")
	var size: Vector2 = plan.size
	var h: float = plan.height
	var half: = size.y / 2 + THICK / 2
	var attic: = MeshInstance3D.new()
	var prism: = PrismMesh.new()
	prism.size = Vector3(half * 2, ROOF_RISE, size.x + THICK)
	attic.mesh = prism
	attic.material_override = BuildingMaterials.get_mat(plan.siding)
	attic.rotation.y = PI / 2
	attic.position = Vector3(0, h + ROOF_RISE / 2, 0)
	roof.add_child(attic)
	var slope: = atan2(ROOF_RISE, half)
	var length: = sqrt(half * half + ROOF_RISE * ROOF_RISE) + EAVE
	var ridge: = Vector3(0, h + ROOF_RISE, 0)
	for sign in [1.0, -1.0]:
		var dir: = Vector3(0, - sin(slope), cos(slope) * sign)
		var up: = Vector3(0, cos(slope), sin(slope) * sign)
		var slab: = _box(roof, Vector3(size.x + THICK + EAVE * 2, 0.12, length), ridge + dir * length / 2 + up * 0.06, "shingle")
		slab.rotation.x = slope * sign
	_box(roof, Vector3(size.x + THICK + EAVE * 2, 0.16, 0.3), ridge + Vector3(0, 0.1, 0), "trim_dark")
	_box(roof, Vector3(0.7, 1.8, 0.7), Vector3(size.x * 0.3, h + ROOF_RISE, - size.y * 0.15), "siding_red")
	_box(roof, Vector3(0.8, 0.1, 0.8), Vector3(size.x * 0.3, h + ROOF_RISE + 0.95, - size.y * 0.15), "trim_dark")



func _build_flat_roof() -> void :
	roof = _group("Roof")
	var size: Vector2 = plan.size
	var h: float = plan.height
	var w: = size.x + THICK + 0.2
	var d: = size.y + THICK + 0.2
	_box(roof, Vector3(w, 0.2, d), Vector3(0, h + 0.1, 0), "roof_tar")
	for e in [[Vector3(w, 0.5, 0.2), Vector3(0, h + 0.45, d / 2 - 0.1)], [Vector3(w, 0.5, 0.2), Vector3(0, h + 0.45, - d / 2 + 0.1)], 
			[Vector3(0.2, 0.5, d), Vector3(w / 2 - 0.1, h + 0.45, 0)], [Vector3(0.2, 0.5, d), Vector3( - w / 2 + 0.1, h + 0.45, 0)]]:
		_box(roof, e[0], e[1], plan.siding)
	_box(roof, Vector3(1.4, 0.9, 1.0), Vector3(size.x * 0.2, h + 0.65, - size.y * 0.2), "steel")
	_box(roof, Vector3(1.2, 0.05, 0.8), Vector3(size.x * 0.2, h + 1.12, - size.y * 0.2), "trim_dark")
	var vent: = MeshInstance3D.new()
	var pipe: = CylinderMesh.new()
	pipe.top_radius = 0.15
	pipe.bottom_radius = 0.15
	pipe.height = 0.8
	vent.mesh = pipe
	vent.material_override = BuildingMaterials.get_mat("steel")
	vent.position = Vector3( - size.x * 0.25, h + 0.6, size.y * 0.1)
	roof.add_child(vent)




func _build_sign(sign: Array) -> void :
	var size: Vector2 = plan.size
	var h: float = plan.height
	var text: String = sign[0]
	var front: = size.y / 2 + THICK / 2
	_box(upper_walls, Vector3(0.42 * text.length() + 0.8, 0.7, 0.06), Vector3(sign[1], h - 0.5, front + 0.03), "sign")
	var label: = Label3D.new()
	label.text = text
	label.font_size = 72
	label.pixel_size = 0.008
	label.modulate = Color("5a1a12")
	label.outline_size = 0
	label.position = Vector3(sign[1], h - 0.5, front + 0.07)
	upper_walls.add_child(label)


func _build_porches() -> void :

	for d in doorways:
		if not d.exterior or d.kind == "bay":
			continue
		var p: Vector2 = d.pos
		var n: Vector2 = d.normal
		var out: = n if _room_local(p + n * 0.6) == "" else - n
		var centre: = p + out * 0.8
		var size: = Vector3(d.width + 1.0, 0.1, 1.4) if absf(n.y) > 0.5 else Vector3(1.4, 0.1, d.width + 1.0)
		_box(self, size, Vector3(centre.x, 0.05, centre.y), "floor_concrete")



func _dress() -> void :
	var rng: = RandomNumberGenerator.new()
	rng.seed = hash(id)
	for r in rooms:
		var rect: Rect2 = r.rect.grow(-0.6)
		for i in 3:
			var d: = MeshInstance3D.new()
			var cyl: = CylinderMesh.new()
			var rad: = rng.randf_range(0.2, 0.6)
			cyl.top_radius = rad
			cyl.bottom_radius = rad
			cyl.height = 0.004
			d.mesh = cyl
			d.material_override = BuildingMaterials.stain(i == 0 and rng.randf() < 0.4)
			d.position = Vector3(rng.randf_range(rect.position.x, rect.end.x), FLOOR_TOP + 0.002 + i * 0.0005, rng.randf_range(rect.position.y, rect.end.y))
			d.scale = Vector3(1, 1, rng.randf_range(0.4, 1.0))
			d.rotation.y = rng.randf() * TAU
			add_child(d)
		for i in 4:
			var paper: = _box(self, Vector3(rng.randf_range(0.15, 0.3), 0.01, rng.randf_range(0.2, 0.3)), 
				Vector3(rng.randf_range(rect.position.x, rect.end.x), FLOOR_TOP + 0.006, rng.randf_range(rect.position.y, rect.end.y)), "paper")
			paper.rotation.y = rng.randf() * TAU
		await _breathe()





func _build_sensor() -> void :
	var area: = Area3D.new()
	area.name = "Inside"
	area.collision_layer = 0
	area.collision_mask = 4
	area.monitorable = false
	for r in rooms:
		var rect: Rect2 = r.rect
		var shape: = CollisionShape3D.new()
		var box: = BoxShape3D.new()
		box.size = Vector3(rect.size.x, 3.0, rect.size.y)
		shape.shape = box
		shape.position = Vector3(rect.get_center().x, 1.5, rect.get_center().y)
		area.add_child(shape)
	area.body_entered.connect( func(b): if b is Player: set_cutaway(true))
	area.body_exited.connect( func(b): if b is Player: set_cutaway(false))
	add_child(area)


func _box(parent: Node3D, size: Vector3, pos: Vector3, m: String) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	var b: = BoxMesh.new()
	b.size = size
	mi.mesh = b
	if m != "":
		mi.material_override = BuildingMaterials.get_mat(m)
	mi.position = pos
	parent.add_child(mi)
	return mi
