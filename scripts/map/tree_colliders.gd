extends RefCounted





const MIN_R: = 0.3
const MAX_R: = 1.2
const HEIGHT: = 4.0
const SKIP_PARENTS: = ["MenuThickForestRoot"]


static func _wanted(n: String) -> bool:
	var s: = n.to_lower()
	if "crown" in s or "canop" in s or "vine" in s or "bush" in s or "fern" in s or "leaf" in s:
		return false
	return "tree" in s or "trunk" in s


static func _skipped(node: Node, top: Node) -> bool:
	var p: = node.get_parent()
	while p != null and p != top:
		if str(p.name) in SKIP_PARENTS:
			return true
		p = p.get_parent()
	return false




static func ensure(game: Node) -> int:
	var w: Node3D = game.get("world")
	if w == null or w.has_meta("polish_tree_colliders"):
		return 0
	w.set_meta("polish_tree_colliders", true)
	var tree: = (game as Node).get_tree()
	await tree.physics_frame
	await tree.physics_frame
	if not is_instance_valid(w):
		return 0
	var space: = (game as Node3D).get_world_3d().direct_space_state
	var body: = StaticBody3D.new()
	body.name = "PolishTreeColliders"
	body.collision_layer = 1
	body.collision_mask = 0
	var q: = PhysicsPointQueryParameters3D.new()
	q.collision_mask = 1
	q.collide_with_areas = false
	q.collide_with_bodies = true
	var added: = 0
	for mmi in w.find_children("*", "MultiMeshInstance3D", true, false):
		if not _wanted(str(mmi.name)) or _skipped(mmi, w):
			continue
		var mm: MultiMesh = (mmi as MultiMeshInstance3D).multimesh
		if mm == null or mm.mesh == null:
			continue
		var ab: = mm.mesh.get_aabb()
		var trunk_only: = "trunk" in str(mmi.name).to_lower()
		for i in mm.instance_count:
			var xf: Transform3D = (mmi as Node3D).global_transform * mm.get_instance_transform(i)
			var c: = xf.origin
			var sc: = xf.basis.get_scale()
			var wide: = minf(ab.size.x * absf(sc.x), ab.size.z * absf(sc.z))
			var r: = clampf(wide * (0.5 if trunk_only else 0.07), MIN_R, MAX_R)
			q.position = Vector3(c.x, 1.0, c.z)
			if not space.intersect_point(q, 1).is_empty():
				continue
			var cs: = CollisionShape3D.new()
			var cyl: = CylinderShape3D.new()
			cyl.radius = r
			cyl.height = HEIGHT
			cs.shape = cyl
			cs.position = Vector3(c.x, HEIGHT * 0.5, c.z)
			body.add_child(cs)
			added += 1
	w.add_child(body)
	print("tree_colliders: added=%d" % added)
	return added
