class_name ForestWorld
extends RefCounted
# The playable forest: thick firs, a trail that dies in the woods, and the far school off the path.


const REGION := Rect2(-360, -160, 250, 180)
const CAMP := Vector3(-235, 0, -140)
const CAMP_R := 12.0
const SCHOOL := Vector3(-190, 0, 6)
const STEP := 7.5

static var _trail: PackedVector2Array = PackedVector2Array()


static func height(x: float, z: float) -> float:
	var n := sin(x * 0.045) * cos(z * 0.04) * 1.7 + sin(x * 0.12 + 1.7) * sin(z * 0.09) * 0.8
	var camp_d := Vector2(x, z).distance_to(Vector2(CAMP.x, CAMP.z))
	if camp_d < CAMP_R + 4.0:
		n *= smoothstep(CAMP_R, CAMP_R + 4.0, camp_d)
	var school_d := Vector2(x, z).distance_to(Vector2(SCHOOL.x, SCHOOL.z))
	if school_d < 16.0:
		n *= smoothstep(8.0, 16.0, school_d)
	return n


static func zone_weights(x: float, z: float) -> Dictionary:
	var nx := (x - REGION.position.x) / REGION.size.x
	var camp_d := Vector2(x, z).distance_to(Vector2(CAMP.x, CAMP.z))
	var normal := clampf(1.0 - camp_d / 46.0, 0.0, 1.0)
	var over := clampf((0.38 - nx) / 0.2, 0.0, 1.0) * (1.0 - normal)
	var barren := clampf((nx - 0.68) / 0.18, 0.0, 1.0) * (1.0 - normal * 0.8)
	var near_b := clampf(1.0 - absf(nx - 0.55) / 0.16, 0.0, 1.0) * (1.0 - normal) * (1.0 - barren)
	var sum := maxf(0.001, normal + over + barren + near_b)
	return {"normal": normal / sum, "overgrown": over / sum, "barren": barren / sum, "near_barren": near_b / sum}


static func floor_color(x: float, z: float) -> Color:
	var w := zone_weights(x, z)
	var c := Color(0.16, 0.28, 0.13) * float(w.normal)
	c += Color(0.07, 0.16, 0.09) * float(w.overgrown)
	c += Color(0.34, 0.26, 0.14) * float(w.near_barren)
	c += Color(0.36, 0.35, 0.32) * float(w.barren)
	return c


static func fog_for(x: float, z: float) -> Dictionary:
	var w := zone_weights(x, z)
	var col := Color(0.62, 0.66, 0.5) * float(w.normal)
	col += Color(0.28, 0.36, 0.28) * float(w.overgrown)
	col += Color(0.55, 0.5, 0.4) * float(w.near_barren)
	col += Color(0.58, 0.58, 0.56) * float(w.barren)
	var density := 0.006 * float(w.normal) + 0.02 * float(w.overgrown) + 0.012 * float(w.near_barren) + 0.028 * float(w.barren)
	return {"color": col, "density": density}


static func build(world: Node) -> Node3D:
	_trail = _bake_trail()
	var root := Node3D.new()
	root.name = "DeepForest"
	root.set_script(load("res://scripts/env/forest_mood.gd"))
	_ground(root)
	_trail_mesh(root)
	_school(root)
	_landmarks(root)
	_plants(root)
	root.set_meta("tree_count", int(root.get_meta("tree_count", 0)))
	if world != null:
		pass
	return root


static func _ground(root: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols := 42
	var rows := 30
	var origin := REGION.position
	var cell := Vector2(REGION.size.x / cols, REGION.size.y / rows)
	var grid: Array = []
	for r in rows + 1:
		for c in cols + 1:
			var x := origin.x + cell.x * c
			var z := origin.y + cell.y * r
			grid.append(Vector3(x, height(x, z), z))
	for r in rows:
		for c in cols:
			var i00 := r * (cols + 1) + c
			var i10 := i00 + 1
			var i01 := i00 + cols + 1
			var i11 := i01 + 1
			for pair in [[i00, i10, i01], [i01, i10, i11]]:
				for idx in pair:
					var p: Vector3 = grid[idx]
					st.set_color(floor_color(p.x, p.z))
					st.add_vertex(p)
	st.generate_normals()
	var mesh := st.commit()
	mesh.surface_set_material(0, _ground_mat())
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape := CollisionShape3D.new()
	var concave := ConcavePolygonShape3D.new()
	concave.set_faces(mesh.get_faces())
	shape.shape = concave
	body.add_child(shape)
	root.add_child(body)


static func _ground_mat() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	return mat


static func _trail_mesh(root: Node3D) -> void:
	var pts := _trail
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var drawn := 0
	for i in pts.size() - 1:
		if i == 35:
			continue
		var fade := _trail_fade(i, pts.size())
		if fade <= 0.02:
			continue
		var a := Vector3(pts[i].x, 0, pts[i].y)
		var b := Vector3(pts[i + 1].x, 0, pts[i + 1].y)
		a.y = height(a.x, a.z) + 0.08
		b.y = height(b.x, b.z) + 0.08
		var dir := b - a
		dir.y = 0
		if dir.length() < 0.05:
			continue
		var side := Vector3(-dir.z, 0, dir.x).normalized() * (2.4 * fade + 0.6)
		var col := Color(0.45, 0.34, 0.18).lerp(floor_color(a.x, a.z), 1.0 - fade)
		for tri in [[a + side, b + side, a - side], [a - side, b + side, b - side]]:
			for v in tri:
				st.set_color(col)
				st.add_vertex(v)
		drawn += 1
	if drawn == 0:
		return
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.mesh.surface_set_material(0, _ground_mat())
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


static func _trail_fade(i: int, _n: int) -> float:
	if i < 36:
		var t := float(i) / 35.0
		if t < 0.68:
			return 1.0
		return clampf(1.0 - (t - 0.68) / 0.32, 0.0, 1.0)
	var fork_t := float(i - 36) / 17.0
	return clampf(1.0 - fork_t, 0.0, 1.0)


static func _bake_trail() -> PackedVector2Array:
	var pts := PackedVector2Array()
	var school := Vector2(SCHOOL.x, SCHOOL.z)
	var camp := Vector2(CAMP.x, CAMP.z)
	var aim := (school - camp).normalized()
	var side := Vector2(-aim.y, aim.x)
	# Heads toward the school, then bends off and fades. It never arrives.
	for i in 36:
		var t := float(i) / 35.0
		var p := camp + aim * (t * 78.0)
		p += side * sin(t * PI * 1.6) * 14.0
		pts.append(p)
	var fork := pts[16]
	for i in 18:
		var t := float(i) / 17.0
		var loop := fork + side * (10.0 + sin(t * PI) * 18.0) + aim * (t * 22.0 - 8.0)
		pts.append(loop)
	return pts


static func trail_dist(x: float, z: float) -> float:
	if _trail.is_empty():
		_trail = _bake_trail()
	var q := Vector2(x, z)
	var best := 9999.0
	for i in _trail.size() - 1:
		if i == 35:
			continue
		best = minf(best, Geometry2D.get_closest_point_to_segment(q, _trail[i], _trail[i + 1]).distance_to(q))
	return best


static func _school(root: Node3D) -> void:
	var y := height(SCHOOL.x, SCHOOL.z)
	var n := Node3D.new()
	n.position = Vector3(SCHOOL.x, y, SCHOOL.z)
	root.add_child(n)
	_box(n, Vector3(0, 2.4, 0), Vector3(16, 4.8, 11), Color(0.62, 0.6, 0.55))
	_box(n, Vector3(0, 5.1, 0), Vector3(18, 0.45, 13), Color(0.55, 0.22, 0.16))
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 6.2, 0)
	lamp.light_color = Color(1.0, 0.82, 0.45)
	lamp.light_energy = 2.4
	lamp.omni_range = 18.0
	lamp.shadow_enabled = false
	n.add_child(lamp)


static func _box(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	mi.material_override = mat
	parent.add_child(mi)


static func _landmarks(root: Node3D) -> void:
	var fir := EnvPBR.tree("fir_a", "fir")
	var dead := _load_mesh("res://assets/env/pbr/dead_tree_trunk_02/model.glb")
	var rock := _load_mesh("res://assets/cc0/models/rock_07/rock_07_1k.gltf")
	var moss_rock := _load_mesh("res://assets/cc0/models/rock_moss_set_01/rock_moss_set_01_1k.gltf")
	# Big dead tree where the trail has already faded, still short of the school.
	var dead_at := CAMP.lerp(SCHOOL, 0.62) + Vector3(-18, 0, 6)
	dead_at.y = height(dead_at.x, dead_at.z)
	if dead:
		_one(root, dead, dead_at, 16.0, 1.8, 0.4, false)
	var rock_at := CAMP.lerp(SCHOOL, 0.74) + Vector3(14, 0, -4)
	rock_at.y = height(rock_at.x, rock_at.z)
	if rock:
		_one(root, rock, rock_at, 3.2, 1.4, 0.2, false)
	if moss_rock:
		var m_at := CAMP.lerp(SCHOOL, 0.8) + Vector3(-8, 0, 10)
		m_at.y = height(m_at.x, m_at.z)
		_one(root, moss_rock, m_at, 2.4, 1.3, 1.1, false)
	_pool(root, CAMP.lerp(SCHOOL, 0.7) + Vector3(6, 0, 8), 7.0)
	_pool(root, Vector3(REGION.position.x + 28, 0, REGION.position.y + 70), 9.0)
	if fir:
		var guide := CAMP.lerp(SCHOOL, 0.88) + Vector3(10, 0, 0)
		guide.y = height(guide.x, guide.z)
		_one(root, fir, guide, 28.0, 2.0, 0.9, false)


static func _pool(root: Node3D, at: Vector3, radius: float) -> void:
	var y := height(at.x, at.z)
	var mi := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = 0.12
	mi.mesh = cyl
	mi.position = Vector3(at.x, y - 0.15, at.z)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.08, 0.1, 0.09)
	mat.roughness = 0.15
	mat.metallic = 0.05
	mi.material_override = mat
	root.add_child(mi)


static func _plants(root: Node3D) -> void:
	var firs := [EnvPBR.tree("fir_a", "fir"), EnvPBR.tree("fir_b", "fir"), EnvPBR.tree("fir_c", "fir")]
	var stump := _load_mesh("res://assets/env/pbr/tree_stump_01/model.glb")
	var dead := _load_mesh("res://assets/env/pbr/dead_tree_trunk_02/model.glb")
	var roots := [
		_load_mesh("res://assets/cc0/models/root_cluster_02/root_cluster_02_1k.gltf"),
		_load_mesh("res://assets/cc0/models/single_root/single_root_1k.gltf"),
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 250180
	var buckets: Array = [[], [], []]
	var smalls: Array[Transform3D] = []
	var logs: Array[Transform3D] = []
	var stumps: Array[Transform3D] = []
	var root_xf: Array = [[], []]
	var count := 0
	var x := REGION.position.x + 4.0
	while x < REGION.end.x - 4.0:
		var z := REGION.position.y + 4.0
		while z < REGION.end.y - 4.0:
			var px := x + rng.randf_range(-2.0, 2.0)
			var pz := z + rng.randf_range(-2.0, 2.0)
			if not REGION.has_point(Vector2(px, pz)):
				z += STEP
				continue
			var w := zone_weights(px, pz)
			var camp_d := Vector2(px, pz).distance_to(Vector2(CAMP.x, CAMP.z))
			var school_d := Vector2(px, pz).distance_to(Vector2(SCHOOL.x, SCHOOL.z))
			var td := trail_dist(px, pz)
			var blocked := camp_d < CAMP_R or school_d < 12.0 or td < 2.6
			var thin := td < 9.0 and rng.randf() < 0.72
			var skip := bool(w.barren > 0.55 and rng.randf() < 0.5)
			skip = skip or (float(w.near_barren) > 0.5 and rng.randf() < 0.28)
			if not blocked and not thin and not skip:
				var which := 0 if rng.randf() > 0.34 else (1 if rng.randf() > 0.5 else 2)
				if firs[which]:
					var h := rng.randf_range(18.0, 30.0) if w.barren < 0.4 else rng.randf_range(15.0, 22.0)
					var wide := rng.randf_range(1.6, 2.2)
					buckets[which].append(_xf(firs[which], px, pz, h, wide, rng.randf() * TAU, false))
					count += 1
				if w.normal + w.overgrown > 0.45 and rng.randf() < 0.35 and firs[2]:
					smalls.append(_xf(firs[2], px + rng.randf_range(-2, 2), pz + rng.randf_range(-2, 2), rng.randf_range(2.6, 4.8), 1.35, rng.randf() * TAU, false))
				if w.barren + w.near_barren > 0.4 and dead and rng.randf() < 0.18:
					logs.append(_xf(dead, px, pz, rng.randf_range(7.0, 13.0), 1.5, rng.randf() * TAU, true))
				if w.barren > 0.45 and stump and rng.randf() < 0.16:
					stumps.append(_xf(stump, px, pz, rng.randf_range(1.2, 2.2), 1.6, rng.randf() * TAU, false))
				if w.overgrown > 0.4 and rng.randf() < 0.4:
					var ri := rng.randi() % 2
					if roots[ri]:
						root_xf[ri].append(_xf(roots[ri], px, pz, rng.randf_range(1.6, 3.4), 1.4, rng.randf() * TAU, false))
			z += STEP
		x += STEP
	for i in 3:
		_multi(root, "Firs%d" % i, firs[i], buckets[i], 180.0)
	_multi(root, "Saplings", firs[2], smalls, 70.0)
	_multi(root, "Logs", dead, logs, 120.0)
	_multi(root, "Stumps", stump, stumps, 80.0)
	_multi(root, "RootsA", roots[0], root_xf[0], 60.0)
	_multi(root, "RootsB", roots[1], root_xf[1], 60.0)
	root.set_meta("tree_count", count)
	print("forest trees %d" % count)
	root.set_meta("trees", [])


static func _xf(mesh: Mesh, x: float, z: float, tall: float, wide: float, yaw: float, fallen: bool) -> Transform3D:
	var ab := mesh.get_aabb()
	var span := maxf(ab.size.y, 0.25)
	if fallen:
		span = maxf(ab.size.x, maxf(ab.size.y, ab.size.z))
	var s := tall / span
	var basis := Basis(Vector3.UP, yaw)
	if fallen:
		basis = Basis(Vector3.RIGHT, PI * 0.5) * basis
	basis = basis.scaled(Vector3(s * wide, s, s * wide))
	var bottom := 9999.0
	var corners: Array[Vector3] = [ab.position, ab.position + ab.size, ab.position + Vector3(ab.size.x, 0, 0), ab.position + Vector3(0, ab.size.y, 0), ab.position + Vector3(0, 0, ab.size.z)]
	for c in corners:
		bottom = minf(bottom, (basis * c).y)
	return Transform3D(basis, Vector3(x, height(x, z) - bottom, z))


static func _one(root: Node3D, mesh: Mesh, at: Vector3, tall: float, wide: float, yaw: float, fallen: bool) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.transform = _xf(mesh, at.x, at.z, tall, wide, yaw, fallen)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


static func _multi(root: Node3D, node_name: String, mesh: Mesh, xforms: Array, reach: float) -> void:
	if mesh == null or xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.visibility_range_end = reach
	mmi.visibility_range_end_margin = 12.0
	mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	root.add_child(mmi)


static func _load_mesh(path: String) -> Mesh:
	if not ResourceLoader.exists(path):
		return null
	var packed := load(path) as PackedScene
	if packed == null:
		return null
	var node := packed.instantiate()
	var mesh := EnvAssets.bake(node)
	node.free()
	return mesh
