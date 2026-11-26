class_name EnvTrees
extends RefCounted








const VARIANTS: = {
	"pine": [["fir_a", "fir", 8.8, 5.36, 10.73], ["fir_b", "fir", 7.8, 4.36, 8.71], ["fir_c", "fir", 5.9, 4.39, 8.77]], 
	"oak": [["island_02", "island", 5.0, 6.3, 12.6]], 
	"cypress": [["island_02", "island", 4.5, 5.67, 11.34], ["fir_b", "fir", 7.0, 3.91, 7.82]], 
}
const TINT: = {"pine": Color(0.85, 0.9, 0.85), "oak": Color(0.9, 0.9, 0.82), "cypress": Color(0.7, 0.74, 0.62)}

const NEAR_END: = 40.0
const FAR: = 320.0


static func available(kind: String) -> bool:
	for v in VARIANTS.get(kind, []):
		if EnvPBR.tree(v[0], v[1]) != null:
			return true
	return false



static func plant(root: Node3D, pts: Array[Vector3], kind: String) -> bool:
	var avail: Array = []
	for v in VARIANTS.get(kind, []):
		var m: = EnvPBR.tree(v[0], v[1], TINT[kind])
		if m:
			avail.append([m, v])
	if avail.is_empty():
		return false
	var rng: = RandomNumberGenerator.new()
	rng.seed = EnvNature.SEED + kind.length() + 200
	var buckets: Array = []
	for a in avail:
		buckets.append([])
	for p in pts:
		var i: = rng.randi() % avail.size()
		var m: Mesh = avail[i][0]
		var aabb: = m.get_aabb()
		var s: float = float(avail[i][1][2]) / maxf(aabb.size.y, 0.01) * p.y
		var rot: = Basis(Vector3.UP, rng.randf() * TAU)
		buckets[i].append(Transform3D(rot * Basis().scaled(Vector3.ONE * s), Vector3(p.x, - aabb.position.y * s, p.z)))
	var near_end: = NEAR_END + EnvPBR.CELL * 0.71
	var drawn: = 0
	for i in avail.size():
		var v: Array = avail[i][1]
		var m: Mesh = avail[i][0]
		EnvPBR.cells(root, m, buckets[i], "Trees_%s_%s" % [kind, v[0]], 0.0, near_end)

		var h_scale: = float(v[2]) / maxf(m.get_aabb().size.y, 0.01)
		var imp: = EnvPBR.impostor(v[0], float(v[3]), float(v[4]), TINT[kind])
		if imp:
			var ix: Array = []
			for t: Transform3D in buckets[i]:
				var k: = t.basis.get_scale().y / h_scale
				ix.append(Transform3D(t.basis.orthonormalized() * Basis().scaled(Vector3.ONE * k), Vector3(t.origin.x, 0.0, t.origin.z)))
			EnvPBR.cells(root, imp, ix, "TreeImpostors_%s_%s" % [kind, v[0]], near_end, FAR)
		drawn += buckets[i].size()
	root.set_meta("tree_models", avail.map( func(a): return "pbr/" + a[1][0]))
	root.set_meta("pbr_trees", drawn)
	return true
