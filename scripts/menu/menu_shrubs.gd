extends RefCounted






const PLANTS: = {
	"shrub": {"path": "res://assets/cc0/models/shrub_04/shrub_04_1k.gltf", "scale": Vector2(5.0, 7.0), "weight": 0.2}, 
	"fern": {"path": "res://assets/cc0/models/fern_02/fern_02_1k.gltf", "scale": Vector2(1.4, 2.1), "weight": 0.36}, 
	"weed": {"path": "res://assets/cc0/models/weed_plant_02/weed_plant_02_1k.gltf", "scale": Vector2(1.7, 2.5), "weight": 0.26}, 
	"nettle": {"path": "res://assets/cc0/models/nettle_plant/nettle_plant_1k.gltf", "scale": Vector2(1.6, 2.3), "weight": 0.18}, 
}
const BANDS: = [12.0, 28.0, 1000000000.0]
const EXTRA_LOW: = 2
const EXTRA_HIGH: = 3
const SEED: = 4417



static func _meshes(path: String) -> Array:
	var out: Array = []
	if not ResourceLoader.exists(path):
		return out
	var ps: = load(path) as PackedScene
	if ps == null:
		return out
	var inst: = ps.instantiate()
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m: = mi as MeshInstance3D
		if m.mesh == null:
			continue
		var xf: = Transform3D.IDENTITY
		var n: Node = m
		while n != null and n != inst:
			if n is Node3D:
				xf = (n as Node3D).transform * xf
			n = n.get_parent()
		out.append({"mesh": m.mesh, "xf": xf, "mat": m.get_surface_override_material(0) if m.get_surface_override_material_count() > 0 else null})
	inst.free()
	return out



static func build(root: Node3D, spots: Array, eye: Vector3, low: bool) -> Node3D:
	var holder: = Node3D.new()
	holder.name = "MenuShrubs"
	root.add_child(holder)
	var lib: = {}
	var total_w: = 0.0
	for k in PLANTS:
		var ms: = _meshes(PLANTS[k].path)
		if not ms.is_empty():
			lib[k] = ms
			total_w += float(PLANTS[k].weight)
	if lib.is_empty():
		return holder
	var rng: = RandomNumberGenerator.new()
	rng.seed = SEED

	var groups: = {}
	for k in lib:
		groups[k] = []
		for i in (lib[k] as Array).size():
			groups[k].append([[], [], []])
	var extra: = EXTRA_LOW if low else EXTRA_HIGH
	for s in spots:
		var centre: = Vector3(s.x, 0.0, s.z)
		for j in 1 + extra:
			var k: = _pick(rng, lib, total_w, j > 0)
			var sc: Vector2 = PLANTS[k].scale
			var size: = rng.randf_range(sc.x, sc.y) * clampf(float(s.y), 0.75, 1.3) * (1.0 if j == 0 else 0.75)
			var off: = Vector3.ZERO if j == 0 else Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU) * rng.randf_range(0.5, 1.4)
			var p: = centre + off
			var variants: Array = lib[k]
			var vi: = rng.randi() % variants.size() if k != "shrub" else 0
			var v: Dictionary = variants[vi]
			var b: = Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size)
			var xf: = Transform3D(b, p) * (v.xf as Transform3D)
			xf.origin.y = maxf(xf.origin.y, 0.0) if k != "shrub" else xf.origin.y
			var d: = Vector2(p.x - eye.x, p.z - eye.z).length()
			var band: = 0 if d < BANDS[0] else (1 if d < BANDS[1] else 2)
			(groups[k][vi][band] as Array).append(xf)
	for k in groups:
		for vi in (groups[k] as Array).size():
			var v: Dictionary = lib[k][vi]
			for band in 3:
				var xs: Array = groups[k][vi][band]
				if xs.is_empty():
					continue
				var mm: = MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = v.mesh
				mm.instance_count = xs.size()
				for i in xs.size():
					mm.set_instance_transform(i, xs[i])
				var mmi: = MultiMeshInstance3D.new()
				mmi.name = "%s_%d_band%d" % [k, vi, band]
				mmi.multimesh = mm
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mmi.visibility_range_end = 70.0
				if v.mat:
					mmi.material_override = v.mat
				holder.add_child(mmi)
	return holder


static func _pick(rng: RandomNumberGenerator, lib: Dictionary, total_w: float, small: bool) -> String:
	var r: = rng.randf() * total_w
	for k in lib:
		if small and k == "shrub":
			continue
		r -= float(PLANTS[k].weight)
		if r <= 0.0:
			return k
	for k in lib:
		if k != "shrub":
			return k
	return lib.keys()[0]
