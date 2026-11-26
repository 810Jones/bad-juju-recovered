



class_name BedSave
extends Object

const GROUP: = "beds"
const ENV_GROUP: = "bed"
const USE_RANGE: = 2.4
const PROMPT: = "Save progress"


static func is_bed(n: Node) -> bool:
	if n == null or not is_instance_valid(n):
		return false
	if n.is_in_group(GROUP) or n.is_in_group(ENV_GROUP):
		return true
	for key in ["bed", "is_bed", "cot"]:
		var v: Variant = n.get_meta(key, false)
		if typeof(v) == TYPE_STRING and str(v) != "":
			return true
		if bool(v):
			return true
	return false


static func register(n: Node) -> void :
	if n == null:
		return
	if not n.is_in_group(GROUP):
		n.add_to_group(GROUP)
	n.set_meta("bed", true)


static func _distance(n: Node3D, from: Vector3) -> float:
	var p: Vector3 = n.global_position if n.is_inside_tree() else n.position
	return Vector2(from.x - p.x, from.z - p.z).length()


static func nearest(root: Node, from: Vector3) -> Node3D:
	if root == null:
		return null
	var best: Node3D = null
	var best_d: = USE_RANGE
	var tree: = root.get_tree() if root.is_inside_tree() else null
	if tree == null:

		var stack: Array[Node] = [root]
		while not stack.is_empty():
			var n: Node = stack.pop_back()
			for c in n.get_children():
				stack.append(c)
			if n is Node3D and is_bed(n):
				var d: = _distance(n, from)
				if d < best_d:
					best_d = d
					best = n
		return best

	for g in [GROUP, ENV_GROUP]:
		for n in tree.get_nodes_in_group(g):
			if n is Node3D and is_bed(n):
				var d: = _distance(n, from)
				if d < best_d:
					best_d = d
					best = n
	return best


static func interact_text(root: Node, from: Vector3) -> String:
	return PROMPT if nearest(root, from) != null else ""



static func document(run: Dictionary, at: Vector3, interrupted: = false) -> Dictionary:
	return {
		"v": SaveMigrations.RUN_VERSION, 
		"run": run, 
		"player": [at.x, at.z], 
		"interrupted": interrupted, 
		"world": Expansions.WORLD_VERSION, 
	}


static func write(path: String, run: Dictionary, at: Vector3, interrupted: = false) -> bool:
	return Profile.write_atomic(path, JSON.stringify(document(run, at, interrupted)))


static func read(path: String) -> Dictionary:
	var d: = Profile.read_with_backup(path)
	if d.is_empty():
		return {}
	return SaveMigrations.migrate_run_document(d)
