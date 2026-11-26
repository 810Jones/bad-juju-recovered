class_name WaterQuery
extends RefCounted







const GROUP: = "water"


static func depth_at(tree: SceneTree, pos: Vector3) -> float:
	if tree == null:
		return 0.0
	var best: = 0.0
	for n in tree.get_nodes_in_group(GROUP):
		var d: = node_depth(n, pos)
		if d > best:
			best = d
	return best


static func node_depth(n: Node, pos: Vector3) -> float:
	if not (n is Node3D) or not n.is_inside_tree():
		return 0.0
	if n.has_method("depth_at"):
		return float(n.depth_at(pos))
	var box: = _local_box(n)
	if box.size == Vector3.ZERO:
		return 0.0
	var lp: Vector3 = (n as Node3D).global_transform.affine_inverse() * pos
	if lp.x < box.position.x or lp.x > box.end.x or lp.z < box.position.z or lp.z > box.end.z:
		return 0.0
	if n.has_meta("water_depth"):
		return float(n.get_meta("water_depth"))
	return box.size.y * (n as Node3D).global_transform.basis.get_scale().y


static func _local_box(n: Node3D) -> AABB:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		return (n as MeshInstance3D).get_aabb()
	for c in n.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape is BoxShape3D:
			var s: Vector3 = ((c as CollisionShape3D).shape as BoxShape3D).size
			return AABB((c as CollisionShape3D).position - s * 0.5, s)
		if c is MeshInstance3D and (c as MeshInstance3D).mesh:
			var mi: = c as MeshInstance3D
			var a: = mi.get_aabb()
			return AABB(mi.position + a.position, a.size)
	return AABB()



static func make_stub_pool(pos: Vector3, size: Vector2, depth: float) -> Node3D:
	var area: = Area3D.new()
	area.name = "StubWater"
	area.add_to_group(GROUP)
	area.position = pos
	area.set_meta("water_depth", depth)
	var cs: = CollisionShape3D.new()
	var box: = BoxShape3D.new()
	box.size = Vector3(size.x, maxf(depth, 0.1), size.y)
	cs.shape = box
	cs.position.y = - box.size.y * 0.5
	area.add_child(cs)
	return area
