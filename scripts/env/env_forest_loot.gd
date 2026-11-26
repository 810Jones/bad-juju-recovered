class_name EnvForestLoot
extends RefCounted








const KINDS: = ["camp", "survivor", "drop", "stand", "stash"]
const PER_KIND: = 2
const SEED: = 4242

const SPACING: = 22.0
const TREE_CLEAR: = 3.0



static func spots(world: World, trees: Array) -> Array:
	var keep: = EnvNature._keepouts()
	var rng: = RandomNumberGenerator.new()
	rng.seed = SEED
	var region: Rect2 = Expansions.REGIONS["forest"]
	var cands: Array = []
	var z: = region.position.y + 6.0
	while z < region.end.y - 6.0:
		var x: = region.position.x + 6.0
		while x < region.end.x - 6.0:
			var px: = x + rng.randf_range(-3.0, 3.0)
			var pz: = z + rng.randf_range(-3.0, 3.0)
			if _ok(world, keep, trees, px, pz):
				cands.append(Vector3(px, 0, pz))
			x += 9.0
		z += 9.0

	var base: Vector3 = MapLayout.ZONES["base"].center
	cands.sort_custom( func(a, b): return a.distance_to(base) < b.distance_to(base))
	var out: Array = []
	var want: = KINDS.size() * PER_KIND
	for c in cands:
		if out.size() >= want:
			break
		var far: = true
		for o in out:
			if (o.pos as Vector3).distance_to(c) < SPACING:
				far = false
				break
		if far:
			out.append({"kind": KINDS[out.size() % KINDS.size()], "pos": c, "rot": rng.randf() * TAU})
	return out


static func _ok(world: World, keep: Array, trees: Array, x: float, z: float) -> bool:
	var q: = Vector2(x, z)
	if not Expansions.is_safe(Vector3(x, 0, z)):
		return false
	if world and not world.clear_of_buildings(x, z):
		return false
	if EnvNature._near_road(x, z, 4.0) or not EnvExtras.clear_of(x, z):
		return false
	for k in keep:
		if q.distance_to(k[0]) < k[1]:
			return false
	for t in trees:
		if q.distance_to(Vector2(t.x, t.z)) < TREE_CLEAR:
			return false
	return true


static func build(world: World, trees: Array) -> Node3D:
	var root: = Node3D.new()
	root.name = "ForestLoot"
	var list: = spots(world, trees)
	for s in list:
		var prop: = Node3D.new()
		prop.name = "ForestLoot_%s_%d" % [s.kind, root.get_child_count()]
		prop.position = s.pos
		prop.rotation.y = s.rot
		prop.set_meta("full_scale", 1.0)
		match s.kind:
			"camp":
				_dress_camp(prop)
			"survivor":
				_dress_survivor(prop)
			"drop":
				_dress_drop(prop)
			"stand":
				_dress_stand(prop)
			"stash":
				_dress_stash(prop)
		root.add_child(prop)
		var m: = EnvForestLootMarker.new()
		m.kind = s.kind
		m.tier = "common"
		m.theme = "forest"
		m.name = "ForestLootMarker_%s_%d" % [s.kind, root.get_child_count()]

		m.position = s.pos + Basis(Vector3.UP, s.rot) * Vector3(0, 0, 1.2)
		root.add_child(m)
	root.set_meta("spots", list.size())
	root.set_meta("kinds", list.map( func(s): return s.kind))
	return root




static func _put(parent: Node3D, name: String, at: Vector3, rot: = 0.0, s: = 1.0) -> MeshInstance3D:
	var m: = EnvPBR.model(name)
	if m == null:
		return null
	var a: = m.get_aabb()
	var mi: = MeshInstance3D.new()
	mi.name = name
	mi.mesh = m
	mi.transform = Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * s), at + Vector3(0, - a.position.y * s, 0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = EnvAssets.MID
	parent.add_child(mi)
	return mi


static func _shape(parent: Node3D, name: String, mesh: PrimitiveMesh, mat: String, uv: Vector2, xf: Transform3D) -> MeshInstance3D:
	mesh.material = EnvPBR.material(EnvPBR.PBR + mat + "/", {"uv": uv, "rough": 0.9})
	var mi: = MeshInstance3D.new()
	mi.name = name
	mi.mesh = mesh
	mi.transform = xf
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = EnvAssets.MID
	parent.add_child(mi)
	return mi



static func _tent(parent: Node3D, at: Vector3, rot: float) -> void :
	var pm: = PrismMesh.new()
	pm.size = Vector3(1.8, 1.2, 2.2)
	_shape(parent, "Tent", pm, "acg_fabric047", Vector2(2, 2), Transform3D(Basis(Vector3.UP, rot), at + Vector3(0, 0.6, 0)))


static func _dress_camp(p: Node3D) -> void :
	_tent(p, Vector3(0, 0, -2.0), 0.2)
	_put(p, "stone_fire_pit", Vector3(0, 0, 0.2))
	_put(p, "folding_wooden_stool", Vector3(1.2, 0, 0.4), 0.8)
	_put(p, "russian_food_cans_01", Vector3(-0.9, 0, 0.6), 1.1)
	_put(p, "metal_jerrycan_green", Vector3(1.4, 0, -1.4), 0.3)


static func _dress_survivor(p: Node3D) -> void :

	var roll: = BoxMesh.new()
	roll.size = Vector3(0.8, 0.06, 2.0)
	_shape(p, "Bedroll", roll, "acg_fabric047", Vector2(1, 2), Transform3D(Basis(), Vector3(0, 0.03, 0)))
	var body: = CapsuleMesh.new()
	body.radius = 0.24
	body.height = 1.7
	body.radial_segments = 12
	body.rings = 4
	_shape(p, "Blanket", body, "acg_fabric018", Vector2(1, 2), Transform3D(Basis(Vector3.RIGHT, PI / 2).scaled(Vector3(1.25, 1.0, 0.6)), Vector3(0, 0.2, -0.05)))
	_put(p, "medical_box", Vector3(0.7, 0, 0.7), 0.5)
	_put(p, "can_rusted", Vector3(-0.6, 0, 0.9), 0.0)


static func _dress_drop(p: Node3D) -> void :
	_put(p, "old_military_crate", Vector3(0, 0, 0), 0.1)
	_put(p, "ammo_box", Vector3(0.9, 0, 0.5), 0.6)

	var chute: = SphereMesh.new()
	chute.radius = 1.6
	chute.height = 0.7
	chute.radial_segments = 16
	chute.rings = 6
	chute.is_hemisphere = true
	_shape(p, "Parachute", chute, "acg_fabric047", Vector2(3, 3), Transform3D(Basis().scaled(Vector3(1.0, 0.35, 1.0)), Vector3(0, 0, -2.4)))


static func _dress_stand(p: Node3D) -> void :
	var h: = 3.0
	for c in [Vector3(-0.6, 0, -0.6), Vector3(0.6, 0, -0.6), Vector3(-0.6, 0, 0.6), Vector3(0.6, 0, 0.6)]:
		var leg: = BoxMesh.new()
		leg.size = Vector3(0.12, h, 0.12)
		_shape(p, "Leg", leg, "acg_planks040", Vector2(1, 3), Transform3D(Basis(), Vector3(c.x, h / 2, c.z - 1.6)))
	var deck: = BoxMesh.new()
	deck.size = Vector3(1.5, 0.1, 1.5)
	_shape(p, "Deck", deck, "acg_planks040", Vector2(1.5, 1.5), Transform3D(Basis(), Vector3(0, h, -1.6)))
	var rail: = BoxMesh.new()
	rail.size = Vector3(1.5, 0.6, 0.06)
	_shape(p, "Rail", rail, "acg_planks040", Vector2(1.5, 0.6), Transform3D(Basis(), Vector3(0, h + 0.35, -2.32)))
	var ladder: = _put(p, "wooden_ladder_02", Vector3.ZERO)
	if ladder:

		var a: = ladder.mesh.get_aabb()
		var k: = (h + 0.3) / maxf(a.size.y, 0.01)
		ladder.transform = Transform3D(Basis(Vector3.RIGHT, -0.3).scaled(Vector3.ONE * k), Vector3(0, - a.position.y * k, -0.5))
	_put(p, "ammo_box", Vector3(0.6, 0, 0.3), 1.2)


static func _dress_stash(p: Node3D) -> void :

	_put(p, "dead_tree_trunk_02", Vector3(0, 0, -0.6), PI / 2 + 0.2)
	_put(p, "tree_stump_01", Vector3(1.6, 0, -0.2), 0.4)
	_put(p, "wooden_crate_02", Vector3(0.9, 0, 0.1), 0.3, 0.7)
