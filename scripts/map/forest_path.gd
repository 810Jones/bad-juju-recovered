extends RefCounted






const WIDTH: = 1.8
const Y: = 0.04
const STEP: = 1.0
const EDGE_DARK: = 0.34
const _ZONES: = preload("res://scripts/map/zones_v1.gd")





static func ensure_play(game: Node) -> Node3D:
	var w: Node3D = game.get("world")
	if w == null:
		return null
	var old: = w.get_node_or_null("ForestPath")
	if old:
		return old
	var nav: RID = (game as Node3D).get_world_3d().navigation_map
	var base: Dictionary = MapLayout.ZONES["base"]
	var bc: Vector3 = base.center
	var to_lane: = (Omj.MENU_CAMP - bc)
	to_lane.y = 0
	var gate: = bc + to_lane.normalized() * (float(base.radius) + 4.0)
	var pts: = PackedVector3Array()
	for leg in [[_ZONES.SPAWN + Vector3(3.0, 0, 0), Omj.MENU_CAMP], [Omj.MENU_CAMP, gate]]:
		var a: Vector3 = leg[0]
		var b: Vector3 = leg[1]
		var p: = NavigationServer3D.map_get_path(nav, a, b, true)
		if p.size() < 2 or p[p.size() - 1].distance_to(b) > 6.0:
			p = PackedVector3Array([a, b])
		for q in p:
			if pts.is_empty() or pts[pts.size() - 1].distance_to(q) > 0.3:
				pts.append(Vector3(q.x, 0.0, q.z))
	_camp_dressing(w)
	return build(w, "ForestPath", pts)





static func _camp_dressing(w: Node3D) -> void :
	if w.get_node_or_null("SpawnCamp"):
		return
	var camp: = Node3D.new()
	camp.name = "SpawnCamp"
	camp.position = Vector3(Omj.FIRE.x, 0.0, Omj.FIRE.z)
	w.add_child(camp)
	var stone: = StandardMaterial3D.new()
	stone.albedo_color = Color(0.36, 0.34, 0.31)
	stone.roughness = 0.95
	for i in 9:
		var a: = TAU * float(i) / 9.0
		var r: = MeshInstance3D.new()
		var sm: = SphereMesh.new()
		sm.radius = 0.16 + 0.03 * float(i % 3)
		sm.height = sm.radius * 1.3
		sm.radial_segments = 8
		sm.rings = 4
		r.mesh = sm
		r.material_override = stone
		r.position = Vector3(cos(a) * 1.05, 0.06, sin(a) * 1.05)
		camp.add_child(r)
	var ash: = MeshInstance3D.new()
	var cm: = CylinderMesh.new()
	cm.top_radius = 0.9
	cm.bottom_radius = 0.92
	cm.height = 0.03
	ash.mesh = cm
	var ash_m: = StandardMaterial3D.new()
	ash_m.albedo_color = Color(0.09, 0.08, 0.07)
	ash.material_override = ash_m
	ash.position.y = 0.015
	camp.add_child(ash)
	var bark: = StandardMaterial3D.new()
	bark.albedo_color = Color(0.27, 0.19, 0.12)
	bark.roughness = 1.0
	for spec in [[Vector3(-0.3, 0.17, 2.1), 0.15], [Vector3(-2.1, 0.17, 0.4), 1.45]]:
		var lg: = MeshInstance3D.new()
		var lm: = CylinderMesh.new()
		lm.top_radius = 0.17
		lm.bottom_radius = 0.19
		lm.height = 1.7
		lm.radial_segments = 10
		lg.mesh = lm
		lg.material_override = bark
		lg.position = spec[0]
		lg.rotation = Vector3(0, float(spec[1]), PI * 0.5)
		camp.add_child(lg)



static func ensure_menu(game: Node) -> Node3D:
	var w: Node3D = game.get("world")
	if w == null or not bool(game.get("menu_view_ready")):
		return null
	var old: = w.get_node_or_null("ForestPathMenu")
	if old:
		return old
	var eye: Vector3 = game.get("menu_eye")
	var fwd: Vector3 = game.get("menu_fwd")
	var right: Vector3 = game.get("menu_right")
	var start: = Vector3(eye.x, 0.0, eye.z) + fwd * 14.0
	var end: = Vector3(Omj.MENU_CAMP.x, 0.0, Omj.MENU_CAMP.z)
	var length: = start.distance_to(end)
	var pts: = PackedVector3Array()
	var count: = maxi(2, int(length / 3.0))
	for i in count + 1:
		var t: = float(i) / float(count)

		var wob: = sin(t * PI * 2.0) * 0.6 * (1.0 - t)
		pts.append(start.lerp(end, t) + right * wob)
	return build(w, "ForestPathMenu", pts)



static func build(parent: Node3D, node_name: String, pts: PackedVector3Array) -> Node3D:
	var line: = _smooth(_resample(pts, STEP))
	var mi: = MeshInstance3D.new()
	mi.name = node_name
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if line.size() >= 2:
		mi.mesh = _ribbon(line)
		# The full dirt set is not in the project (only a web_1k copy), so copy("dirt")
		# was a default white material. That read as a bright patch under the menu zombie.
		# Poly Haven rocky_trail when present; the forest-ground copy below is the fallback.
		var ph: StandardMaterial3D = EnvPolyhaven.trail_material()
		var m: StandardMaterial3D = ph if ph else Cc0Surfaces.copy("forest_ground")
		if ph:
			pass
		elif m.albedo_texture == null:
			m.albedo_color = Color(0.16, 0.11, 0.08)
		else:
			m.vertex_color_use_as_albedo = true
			m.albedo_color = Color(0.4, 0.34, 0.28)
		m.uv1_scale = Vector3.ONE / 2.2
		m.roughness = 1.0
		mi.material_override = m
	mi.set_meta("points", line.size())
	parent.add_child(mi)
	return mi


static func _resample(pts: PackedVector3Array, step: float) -> PackedVector3Array:
	var out: = PackedVector3Array()
	if pts.size() < 2:
		return pts
	out.append(pts[0])
	var carry: = 0.0
	for i in pts.size() - 1:
		var a: = pts[i]
		var b: = pts[i + 1]
		var d: = a.distance_to(b)
		var t: = step - carry
		while t <= d:
			out.append(a.lerp(b, t / d))
			t += step
		carry = d - (t - step)
	out.append(pts[pts.size() - 1])
	return out


static func _smooth(pts: PackedVector3Array) -> PackedVector3Array:
	var cur: = pts
	for pass_i in 3:
		var nxt: = PackedVector3Array()
		nxt.resize(cur.size())
		for i in cur.size():
			if i == 0 or i == cur.size() - 1:
				nxt[i] = cur[i]
			else:
				nxt[i] = cur[i - 1] * 0.25 + cur[i] * 0.5 + cur[i + 1] * 0.25
		cur = nxt
	return cur


static func _ribbon(line: PackedVector3Array) -> ArrayMesh:
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var rng: = RandomNumberGenerator.new()
	rng.seed = 51723
	var lefts: Array[Vector3] = []
	var mids: Array[Vector3] = []
	var rights: Array[Vector3] = []
	for i in line.size():
		var a: = line[maxi(i - 1, 0)]
		var b: = line[mini(i + 1, line.size() - 1)]
		var dir: = (b - a)
		dir.y = 0
		dir = dir.normalized() if dir.length() > 0.001 else Vector3.FORWARD
		var side: = dir.cross(Vector3.UP).normalized()
		var half: = WIDTH * 0.5 * (1.0 + 0.18 * sin(float(i) * 0.7) + rng.randf_range(-0.08, 0.08))
		var c: = Vector3(line[i].x, Y, line[i].z)
		lefts.append(c - side * half)
		mids.append(c)
		rights.append(c + side * half)
	var edge: = Color(EDGE_DARK, EDGE_DARK * 0.96, EDGE_DARK * 0.9)
	var mid: = Color(0.42, 0.36, 0.3)
	for i in line.size() - 1:
		for strip in [[lefts, mids, edge, mid], [mids, rights, mid, edge]]:
			var p0: Vector3 = strip[0][i]
			var p1: Vector3 = strip[1][i]
			var q0: Vector3 = strip[0][i + 1]
			var q1: Vector3 = strip[1][i + 1]
			var c0: Color = strip[2]
			var c1: Color = strip[3]
			for v in [[p0, c0], [q0, c0], [q1, c1], [p0, c0], [q1, c1], [p1, c1]]:
				st.set_color(v[1])
				st.set_normal(Vector3.UP)
				st.add_vertex(v[0])
	return st.commit()
