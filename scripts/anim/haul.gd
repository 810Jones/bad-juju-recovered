class_name Haul
extends RefCounted












const LoopTuning = preload("res://scripts/loop_tuning.gd")

const CAMP_CRATE: = Vector3(-6.0, 0, 2.0)
const PICK_RANGE: = 1.6
const HOLD_AHEAD: = 0.45
const HOLD_HEIGHT: = 0.95
const DRAG_BEHIND: = 0.9
const CRATE_SIZE: = Vector3(0.7, 0.55, 0.5)
const NODE_NAME: = "HaulCrates"



static func ensure(run: Dictionary, spawn: Vector3) -> void :
	if run.is_empty():
		return
	if typeof(run.get("crates", null)) != TYPE_ARRAY or (run.crates as Array).is_empty():
		var at: = spawn + CAMP_CRATE
		run["crates"] = [{"id": "camp_crate", "x": at.x, "z": at.z}]


static func clear_holders(run: Dictionary) -> void :
	for c in run.get("crates", []):
		(c as Dictionary).erase("by")


static func pos_of(c: Dictionary) -> Vector3:
	return Vector3(float(c.get("x", 0.0)), 0, float(c.get("z", 0.0)))


static func held_by(run: Dictionary, slot: int) -> Dictionary:
	for c in run.get("crates", []):
		if int((c as Dictionary).get("by", -1)) == slot:
			return c
	return {}


static func nearest_free(run: Dictionary, at: Vector3, reach: = PICK_RANGE) -> Dictionary:
	var best: = {}
	var bd: = reach
	for c in run.get("crates", []):
		var cd: Dictionary = c
		if cd.has("by"):
			continue
		var d: = Vector2(at.x, at.z).distance_to(Vector2(float(cd.x), float(cd.z)))
		if d <= bd:
			bd = d
			best = cd
	return best



static func pick_up(run: Dictionary, slot: int, at: Vector3) -> bool:
	if not held_by(run, slot).is_empty():
		return false
	var c: = nearest_free(run, at)
	if c.is_empty():
		return false
	c["by"] = slot
	return true


static func set_down(run: Dictionary, slot: int, at: Vector3) -> bool:
	var c: = held_by(run, slot)
	if c.is_empty():
		return false
	c.erase("by")
	c["x"] = at.x
	c["z"] = at.z
	return true




static func _host(main: Node) -> bool:
	return main.coop == null or main.coop.role != CoopSession.Role.CLIENT


static func slot_of(main: Node, p: Player) -> int:
	if p == main.player:
		if main.coop != null and main.coop.role == CoopSession.Role.CLIENT:
			return int(main.coop.local_id)
		return 1
	return int(main._slot_for_avatar(p))


static func player_for(main: Node, slot: int) -> Player:
	if main.coop != null and main.coop.role == CoopSession.Role.CLIENT:
		if slot == int(main.coop.local_id):
			return main.player
	elif slot == 1:
		return main.player
	var a: Variant = main.coop_avatars.get(slot, null)
	return a as Player if a != null and is_instance_valid(a) else null


static func _set_down_spot(p: Player) -> Vector3:
	return p.position + Vector3(sin(p.rotation.y), 0, cos(p.rotation.y)) * (HOLD_AHEAD + 0.25)



static func interact_text(main: Node) -> String:
	var p: Player = main.player
	if p == null or main.run.is_empty() or main._is_downed(p):
		return ""
	if not held_by(main.run, slot_of(main, p)).is_empty():
		return "Set down crate"
	if not nearest_free(main.run, p.position).is_empty():
		return "Pick up crate"
	return ""



static func interact(main: Node, p: Player) -> bool:
	if p == null or main.run.is_empty() or not _host(main) or main._is_downed(p):
		return false
	var slot: = slot_of(main, p)
	if slot == 0 and p != main.player:
		return false
	if set_down(main.run, slot, _set_down_spot(p)):
		p.motion.carrying = false
		main._save_run()
		return true
	if pick_up(main.run, slot, p.position):
		p.motion.carrying = true
		return true
	return false




static func tick(main: Node, _delta: float) -> void :
	if main.run.is_empty():
		return
	if _host(main):
		ensure(main.run, main.world.get_spawn_point() if main.world else Vector3.ZERO)
		var holders: = {}
		for c in main.run.get("crates", []):
			var cd: Dictionary = c
			if not cd.has("by"):
				continue
			var h: = player_for(main, int(cd.by))
			if h == null or main._is_downed(h) or not h.visible or (h.avatar != null and h.avatar.dead):
				cd.erase("by")
				continue
			var at: = _set_down_spot(h)
			cd["x"] = at.x
			cd["z"] = at.z
			holders[h] = true
		for p in _players(main):
			p.motion.carrying = holders.has(p)
		_drag_all(main)
	_place_visuals(main)


static func _players(main: Node) -> Array:
	var out: = []
	if main.player:
		out.append(main.player)
	for id in main.coop_avatars:
		var a: Variant = main.coop_avatars[id]
		if a != null and is_instance_valid(a):
			out.append(a)
	return out



static func _drag_all(main: Node) -> int:
	var n: = 0
	var taken: = {}
	for p in _players(main):
		var pl: Player = p
		var dragging: = false


		if pl == main.player and bool(pl.get_meta("revive_held", false)) and not main._is_downed(pl) and pl.velocity.length() > 0.1\
		and held_by(main.run, slot_of(main, pl)).is_empty():
			var t: = drag_target(main, pl)
			if t != null and not taken.has(t):
				taken[t] = true
				dragging = true
				t.position = drag_spot(pl)
				n += 1
		pl.motion.dragging = dragging
	return n


static func drag_target(main: Node, from: Player) -> Player:
	var best: Player = null
	var bd: float = LoopTuning.REVIVE_RANGE
	for o in _players(main):
		if o != from and main._is_downed(o):
			var d: float = (o as Player).position.distance_to(from.position)
			if d <= bd:
				bd = d
				best = o
	return best


static func drag_spot(p: Player) -> Vector3:
	return p.position - Vector3(sin(p.rotation.y), 0, cos(p.rotation.y)) * DRAG_BEHIND




static func _place_visuals(main: Node) -> void :
	if not main.is_inside_tree():
		return
	var root: = main.get_node_or_null(NODE_NAME) as Node3D
	if root == null:
		root = Node3D.new()
		root.name = NODE_NAME
		main.add_child(root)
	var crates: Array = main.run.get("crates", [])
	var show: bool = main.mode == "play"
	root.visible = show
	for c in crates:
		var cd: Dictionary = c
		var n: = root.get_node_or_null(str(cd.id)) as Node3D
		if n == null:
			n = _crate_mesh()
			n.name = str(cd.id)
			root.add_child(n)
		var h: Player = null
		if cd.has("by"):
			h = player_for(main, int(cd.by))
		if h != null:
			var fwd: = Vector3(sin(h.rotation.y), 0, cos(h.rotation.y))
			n.position = h.position + fwd * HOLD_AHEAD + Vector3(0, HOLD_HEIGHT - CRATE_SIZE.y * 0.5, 0)
			n.rotation.y = h.rotation.y
		else:
			n.position = pos_of(cd)



static func _crate_mesh() -> Node3D:
	var n: = Node3D.new()
	var mi: = MeshInstance3D.new()
	var box: = BoxMesh.new()
	box.size = CRATE_SIZE
	mi.mesh = box
	mi.position.y = CRATE_SIZE.y * 0.5
	var m: = StandardMaterial3D.new()
	m.albedo_color = Color("8a6a42")
	m.roughness = 0.9
	mi.material_override = m
	n.add_child(mi)
	for y in [0.08, CRATE_SIZE.y - 0.08]:
		var slat: = MeshInstance3D.new()
		var sb: = BoxMesh.new()
		sb.size = Vector3(CRATE_SIZE.x + 0.02, 0.07, CRATE_SIZE.z + 0.02)
		slat.mesh = sb
		slat.position.y = y
		var sm: = StandardMaterial3D.new()
		sm.albedo_color = Color("5c4328")
		slat.material_override = sm
		n.add_child(slat)
	return n
