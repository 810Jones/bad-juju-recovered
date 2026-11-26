class_name Ping
extends RefCounted








const PING_SECONDS: = 6.0
const AIM_RANGE: = 16.0
const PING_AHEAD: = 6.0
const MAX_FROM_PINGER: = 30.0
const MAX_LIVE: = 8
const NODE_NAME: = "PingMarkers"
const META: = "anim_pings"


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


static func list(main: Node) -> Array:
	if not main.has_meta(META):
		main.set_meta(META, [])
	return main.get_meta(META)


static func _host(main: Node) -> bool:
	return main.coop == null or main.coop.role != CoopSession.Role.CLIENT



static func pick(main: Node, p: Player) -> Array:
	var z: Variant = main.aim_target if main.aim_target != null and is_instance_valid(main.aim_target) and not main.aim_target.dead else null
	if z == null:
		var fwd: = Vector3(sin(p.rotation.y), 0, cos(p.rotation.y))
		var bd: = AIM_RANGE
		for o in main.zombies:
			if not is_instance_valid(o) or o.dead:
				continue
			var to: Vector3 = o.position - p.position
			to.y = 0
			var d: = to.length()
			if d < bd and (d < 1.0 or fwd.dot(to / d) > 0.5):
				bd = d
				z = o
	if z != null:
		return [(z as Node3D).position, z]
	return [p.position + Vector3(sin(p.rotation.y), 0, cos(p.rotation.y)) * PING_AHEAD, null]




static func local_ping(main: Node, d: AnimDriver) -> bool:
	var p: Player = main.player
	if p == null or main.mode != "play" or main.run.is_empty():
		return false
	var at: Array = pick(main, p)
	var z: Variant = at[1]
	if not _host(main):
		if main.coop.local_id == 0:
			if main.get("ui") != null:
				main.ui.toast("Ping needs the host to be running")
			return false
		d.ping_seq += 1
		var zid: = int(z.get_meta("coop_id")) if z != null and z.has_meta("coop_id") else 0
		var pos: Vector3 = at[0]
		d.ping_req = [pos.x, pos.z, zid]
		return true
	add(main, Haul.slot_of(main, p), at[0], z)
	_gesture(p)
	return true


static func _gesture(p: Player) -> void :
	if p != null and p.velocity.length() < 0.1:
		p.motion.start_emote(AnimRoles.EMOTES.find("point"), 1.2)



static func from_input(main: Node, avatar: Player, inp: Dictionary) -> bool:
	var pq: = int(inp.get("pq", 0))
	if pq == int(avatar.get_meta("an_pq", 0)):
		return false
	avatar.set_meta("an_pq", pq)
	var pp: Variant = inp.get("pp", null)
	if typeof(pp) != TYPE_ARRAY or (pp as Array).size() < 3:
		return false
	for i in 3:
		if typeof(pp[i]) != TYPE_INT and typeof(pp[i]) != TYPE_FLOAT:
			return false
	var at: = Vector3(float(pp[0]), 0, float(pp[1]))
	if not is_finite(at.x) or not is_finite(at.z) or at.distance_to(Vector3(avatar.position.x, 0, avatar.position.z)) > MAX_FROM_PINGER:
		return false
	var z: Variant = main._coop_find_zombie(int(pp[2])) if is_finite(float(pp[2])) and int(pp[2]) != 0 else null
	add(main, Haul.slot_of(main, avatar), at, z)
	_gesture(avatar)
	return true


static func add(main: Node, by: int, at: Vector3, z: Variant) -> Dictionary:
	var l: = list(main)
	var next: = int(main.get_meta("anim_ping_seq", 0)) + 1
	main.set_meta("anim_ping_seq", next)
	var e: = {"id": next, "x": at.x, "z": at.z, "zid": int(z.get_meta("coop_id")) if z != null and z.has_meta("coop_id") else 0, 
		"node": z, "by": by, "until": _now() + PING_SECONDS}
	l.append(e)
	while l.size() > MAX_LIVE:
		l.pop_front()
	return e


static func expire(main: Node, now: = -1.0) -> void :
	var t: = _now() if now < 0.0 else now
	var l: = list(main)
	for i in range(l.size() - 1, -1, -1):
		if float(l[i].until) <= t:
			l.remove_at(i)


static func pack(main: Node) -> Array:
	var out: = []
	var t: = _now()
	for e in list(main):
		var node: Variant = e.get("node", null)
		var zid: = int(e.zid)
		if zid == 0 and node != null and is_instance_valid(node) and node.has_meta("coop_id"):
			zid = int(node.get_meta("coop_id"))
		out.append([int(e.id), float(e.x), float(e.z), zid, maxf(0.0, float(e.until) - t), int(e.by)])
	return out



static func apply(main: Node, pg: Variant) -> void :
	if typeof(pg) != TYPE_ARRAY:
		return
	var l: = list(main)
	l.clear()
	var t: = _now()
	for r in pg:
		if typeof(r) != TYPE_ARRAY or (r as Array).size() < 6:
			continue
		l.append({"id": int(r[0]), "x": float(r[1]), "z": float(r[2]), "zid": int(r[3]), "node": null, "by": int(r[5]), "until": t + float(r[4])})


static func tick(main: Node) -> void :
	expire(main)
	if not main.is_inside_tree():
		return
	var root: = main.get_node_or_null(NODE_NAME) as Node3D
	if root == null:
		root = Node3D.new()
		root.name = NODE_NAME
		main.add_child(root)
	var l: = list(main)
	var keep: = {}
	for e in l:
		var key: = "p%d" % int(e.id)
		keep[key] = true
		var m: = root.get_node_or_null(key) as Node3D
		if m == null:
			m = _marker()
			m.name = key
			root.add_child(m)
		var at: = Vector3(float(e.x), 0, float(e.z))
		var node: Variant = e.get("node", null)
		if node == null and int(e.zid) != 0 and main.has_method("_coop_find_zombie"):
			node = main._coop_find_zombie(int(e.zid))
		if node != null and is_instance_valid(node) and not node.dead:
			at = (node as Node3D).position
		m.position = at
		var left: = float(e.until) - _now()
		m.visible = left > 0.0 and (left > 1.0 or fmod(left, 0.25) > 0.12)
	for c in root.get_children():
		if not keep.has(str(c.name)):
			c.queue_free()


static func _marker() -> Node3D:
	var n: = Node3D.new()
	var mat: = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ffb030")
	mat.no_depth_test = true
	var beam: = MeshInstance3D.new()
	var cyl: = CylinderMesh.new()
	cyl.top_radius = 0.05
	cyl.bottom_radius = 0.05
	cyl.height = 2.6
	beam.mesh = cyl
	beam.position.y = 1.3
	beam.material_override = mat
	n.add_child(beam)
	var ring: = MeshInstance3D.new()
	var tor: = TorusMesh.new()
	tor.inner_radius = 0.55
	tor.outer_radius = 0.7
	ring.mesh = tor
	ring.position.y = 0.06
	ring.material_override = mat
	n.add_child(ring)
	return n
