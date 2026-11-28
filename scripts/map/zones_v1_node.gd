extends Node3D








const Z: = preload("res://scripts/map/zones_v1.gd")
const C: = preload("res://scripts/map/catacombs.gd")
const N: = preload("res://scripts/map/night_gas.gd")


const GROVE_TRUNKS: = 12
const GROVE_R: = Vector2(5.5, 11.5)
const GROVE_SEED: = 5511
const FERNS: = {"low": 110, "high": 260}
const SHAFTS: = {"low": 2, "high": 4}
const CATACOMB_LOOT: = preload("res://scripts/map/catacomb_loot.gd")
const TF: = preload("res://scripts/map/thick_forest.gd")
const GROUND_SHADER: = preload("res://scripts/map/map_ground_v1.gdshader")
const MIST_SHADER: = preload("res://scripts/map/map_mist_v1.gdshader")
const MOON_SHADER: = preload("res://scripts/map/map_moon_v1.gdshader")
const GROUND_Y: = 0.0048
const GAS_WALL_H: = 7.0
const GAS_SEG: = 20.0
const MIST_HEIGHTS: = [0.8, 2.0, 3.4]
const MOON_AT: = Vector3(-345, 170, -540)
const MOON_SIZE: = 46.0

var low: = false
var current: Dictionary = Z.NEUTRAL.duplicate()
var stats: = {}
var dead_points: Array[Vector3] = []
var gas_nodes: Array[Node3D] = []
var slot_markers: Array[Marker3D] = []
var filled: = {}
var ground_mats: Array[ShaderMaterial] = []
var mist_mats: Array[ShaderMaterial] = []
var moon_mat: ShaderMaterial
var gas_warned: = false
var _gas_flash: = 0.0
var _noise: NoiseTexture2D
var trees_cache: Array = []

var temple: Node3D
var tower: Node3D

var guard_spots: Array = []
var guards: Array = []
var guard_day: = -1
var structure_loot: Array = []
var backpack_markers: Array[Marker3D] = []
var hole_cut: = {}


var niche_spots: Array = []

var niche_dirs: Array = []

var exit_spot: Variant = null
var boss_spot: Variant = null
var shortcut: Node = null
var shortcut_fallback: Node3D = null
var shortcut_open: = false
var catacomb_loot: Array = []
var waves: = {}
var boss: Node3D = null
var fallbacks: Array = []

var night_r: = N.R_DAY
var night_front: MeshInstance3D
var _front_drawn_r: = -1.0
var night_warned: = false
var night_in_warned: = false
var safe_extra: Array = []
var grove_trunks: Array = []
var heli_spots: Array = []



static func build(world: Node, low_path: bool) -> Node3D:
	var node: Node3D = load("res://scripts/map/zones_v1_node.gd").new()
	node.name = "MapZonesV1"
	node.low = low_path
	node._build_all(world)
	return node


func _ok(world: Node) -> Callable:
	return func(x: float, z: float) -> bool:
		if world != null and world.has_method("clear_of_buildings") and not world.clear_of_buildings(x, z):
			return false
		return EnvExtras.clear_of(x, z) and not EnvNature._near_road(x, z, 3.0)\
		and Vector2(x, z).distance_to(Vector2(Z.SPAWN.x, Z.SPAWN.z)) > EnvExtras.COT_CLEAR + 2.0


func _build_all(world: Node) -> void :
	var cap: Dictionary = Z.caps(low)
	_noise = _make_noise()
	_ground()
	_dead_trees(world, cap)
	_bones(cap)
	_gas(cap)
	_overgrown(world, cap)
	_mist(cap)
	_moon()
	_spawn_grove()
	_night_front()
	_slots()
	stats["low"] = low
	set_meta("stats", stats)


static func _make_noise() -> NoiseTexture2D:
	var noise: = NoiseTexture2D.new()
	noise.width = 256
	noise.height = 256
	noise.seamless = true
	noise.generate_mipmaps = true
	var fn: = FastNoiseLite.new()
	fn.seed = 2411
	fn.frequency = 0.02
	fn.fractal_octaves = 3
	noise.noise = fn
	return noise




# Zone ground: one splat ShaderMaterial (map_ground_v1.gdshader) on three planes covering the forest
# and swamp lane; bands come from world z. Poly Haven terrain layers are bound by EnvPolyhaven.
func _ground() -> void :
	var mat: = ShaderMaterial.new()
	mat.shader = GROUND_SHADER
	for pair in [["tex_forest", "forest_floor"], ["tex_dead", "scorched"], ["tex_moss", "natural_grass"], ["tex_mud", "mud"]]:
		var t: = EnvAssets.texture(pair[1])
		if t:
			mat.set_shader_parameter(pair[0], t)
	mat.set_shader_parameter("noise_tex", _noise)
	EnvPolyhaven.apply_ground(mat)
	mat.set_shader_parameter("borders", Vector4(Z.BORDERS[0], Z.BORDERS[1], Z.BORDERS[2], Z.BORDERS[3]))
	mat.set_shader_parameter("blends", Vector4(Z.BLEND[0], Z.BLEND[1], Z.BLEND[2], Z.BLEND[3]))
	mat.set_shader_parameter("barren_x_end", Z.BARREN.end.x)
	mat.set_shader_parameter("barren_x_start", Z.BARREN.position.x)
	mat.set_shader_parameter("barren_x_blend", Z.BARREN_X_BLEND)
	mat.set_shader_parameter("ripple_layers", float(Z.caps(low).ripple_layers))
	ground_mats.append(mat)

	var rects: = [Rect2(-440, -200, 200, 260), Rect2(-240, -200, 70, 160), Rect2(-240, 40, 70, 20)]
	var i: = 0
	for r: Rect2 in rects:
		var mi: = MeshInstance3D.new()
		var pm: = PlaneMesh.new()
		pm.size = r.size
		pm.subdivide_width = 0
		pm.subdivide_depth = 0
		mi.mesh = pm
		mi.material_override = mat
		mi.position = Vector3(r.get_center().x, GROUND_Y, r.get_center().y)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.name = "ZoneGround%d" % i
		mi.add_to_group("map_zone_ground")
		add_child(mi)
		i += 1
	stats["ground_planes"] = rects.size()




const CELL: = 32.0



func _multi(root: Node3D, m: Mesh, xforms: Array, node_name: String, reach: float) -> int:
	var cells: = {}
	for x in xforms:
		var o: Vector3 = (x as Transform3D).origin
		var k: = Vector2i(floori(o.x / CELL), floori(o.z / CELL))
		if not cells.has(k):
			cells[k] = []
		cells[k].append(x)
	var i: = 0
	for k in cells:
		var list: Array = cells[k]
		var mm: = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m
		mm.instance_count = list.size()
		for j in list.size():
			mm.set_instance_transform(j, list[j])
		var mmi: = MultiMeshInstance3D.new()
		mmi.name = "%s_%d" % [node_name, i]
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mmi.visibility_range_end = reach + CELL * 0.71
		mmi.visibility_range_end_margin = 6.0
		mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
		mmi.add_to_group("map_zone_multimesh")
		root.add_child(mmi)
		i += 1
	return i




static func dead_tree_mesh(variant: int) -> ArrayMesh:
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng: = RandomNumberGenerator.new()
	rng.seed = 5150 + variant * 17
	var h: = 5.5 + variant * 0.8
	_branch(st, rng, Vector3.ZERO, Vector3(rng.randf_range(-0.15, 0.15), 1, rng.randf_range(-0.15, 0.15)).normalized(), h, 0.36, 2, true)
	st.generate_normals()
	var m: = st.commit()
	var mat: = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color(0.42, 0.38, 0.35)
	mat.roughness = 1.0
	m.surface_set_material(0, mat)
	return m


static func _branch(st: SurfaceTool, rng: RandomNumberGenerator, base: Vector3, dir: Vector3, length: float, radius: float, depth: int, trunk: bool) -> void :
	var segs: = 3
	var p: = base
	var d: = dir
	var r: = radius
	for i in segs:
		var bend: = Vector3(rng.randf_range(-0.35, 0.35), rng.randf_range(-0.05, 0.25), rng.randf_range(-0.35, 0.35))
		d = (d + bend * (0.5 if trunk else 0.9)).normalized()
		var q: = p + d * (length / segs)
		var r2: = r * 0.68
		_tube(st, p, q, r, r2, Color(0.3, 0.27, 0.25).lerp(Color(0.2, 0.19, 0.18), rng.randf()))
		if depth > 0 and (i > 0 or not trunk):
			var kids: = rng.randi_range(1, 2) if not trunk else rng.randi_range(2, 3)
			for k in kids:
				var a: = rng.randf() * TAU
				var out: = Vector3(cos(a), rng.randf_range(0.1, 0.7), sin(a)).normalized()
				_branch(st, rng, q, (d * 0.3 + out).normalized(), length * rng.randf_range(0.4, 0.6), r2 * 0.75, depth - 1, false)
		p = q
		r = r2


static func _tube(st: SurfaceTool, a: Vector3, b: Vector3, ra: float, rb: float, c: Color) -> void :
	var ax: = (b - a).normalized()
	var side: = ax.cross(Vector3.UP if absf(ax.y) < 0.95 else Vector3.RIGHT).normalized()
	var up: = side.cross(ax).normalized()
	var n: = 5
	for i in n:
		var t0: = TAU * i / n
		var t1: = TAU * (i + 1) / n
		var o0: = side * cos(t0) + up * sin(t0)
		var o1: = side * cos(t1) + up * sin(t1)
		st.set_color(c)
		st.add_vertex(a + o0 * ra)
		st.add_vertex(b + o0 * rb)
		st.add_vertex(b + o1 * rb)
		st.add_vertex(a + o0 * ra)
		st.add_vertex(b + o1 * rb)
		st.add_vertex(a + o1 * ra)


func _dead_trees(world: Node, cap: Dictionary) -> void :
	dead_points = Z.dead_tree_points(_ok(world))
	# Leafless trunks only. dead_tree_trunk_02 lies on its side, so it is stood up. trunk-long is already upright.
	var fallen: Mesh = EnvPBR.model("dead_tree_trunk_02")
	var meshes: Array = []
	if fallen:
		meshes.append(fallen)
	if meshes.is_empty():
		meshes = [dead_tree_mesh(0)]
	var buckets: Array = []
	for _i in meshes.size():
		buckets.append([])
	var body: = StaticBody3D.new()
	body.name = "DeadTrunks"
	body.collision_layer = 1
	body.collision_mask = 0
	var rng: = RandomNumberGenerator.new()
	rng.seed = Z.DENSE_SEED + 5
	for p in dead_points:
		var i: = rng.randi() % meshes.size()
		var s: = p.y
		var stand: = Basis(Vector3.FORWARD, PI * 0.5) if fallen else Basis()
		var height_s: = s * 2.2
		var b: = Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * height_s) * stand
		buckets[i].append(Transform3D(b, Vector3(p.x, 0.0, p.z)))
		var cs: = CollisionShape3D.new()
		var cyl: = CylinderShape3D.new()
		cyl.radius = 0.36 * s
		cyl.height = 4.0
		cs.shape = cyl
		cs.position = Vector3(p.x, 2.0, p.z)
		body.add_child(cs)
	add_child(body)
	var root: = Node3D.new()
	root.name = "DeadTrees"
	add_child(root)
	for i in meshes.size():
		if not buckets[i].is_empty():
			_multi(root, meshes[i], buckets[i], "DeadTrees_%d" % i, float(cap.vis_dead))
	stats["dead_trees"] = dead_points.size()
	stats["dead_tree_tris"] = (meshes[0] as ArrayMesh).surface_get_array_len(0) / 3


static func bone_pile_mesh() -> ArrayMesh:
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var skull: = SphereMesh.new()
	skull.radius = 0.12
	skull.height = 0.22
	skull.radial_segments = 8
	skull.rings = 5
	st.append_from(skull, 0, Transform3D(Basis().scaled(Vector3(1, 0.9, 1.2)), Vector3(0, 0.1, 0)))
	var jaw: = BoxMesh.new()
	jaw.size = Vector3(0.14, 0.05, 0.1)
	st.append_from(jaw, 0, Transform3D(Basis(), Vector3(0, 0.03, 0.1)))
	var bone: = CapsuleMesh.new()
	bone.radius = 0.028
	bone.height = 0.46
	bone.radial_segments = 6
	bone.rings = 1
	for k in 4:
		var a: = 0.5 + k * 1.3
		st.append_from(bone, 0, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.FORWARD, PI / 2), Vector3(0.25 + 0.06 * k, 0.03, -0.1 + 0.08 * k)))
	var m: = st.commit()
	var mat: = StandardMaterial3D.new()
	mat.albedo_color = Color(0.74, 0.7, 0.6)
	mat.roughness = 0.9
	m.surface_set_material(0, mat)
	return m


func _bones(cap: Dictionary) -> void :
	var rng: = RandomNumberGenerator.new()
	rng.seed = Z.DENSE_SEED + 7
	var xf: Array = []
	var tries: = 0
	while xf.size() < int(cap.bones) and tries < 4000:
		tries += 1
		var p: = Vector3(rng.randf_range(Z.BARREN.position.x + 4, Z.BARREN.end.x), 0.0, rng.randf_range(Z.BARREN.position.y + 4, Z.BARREN.end.y + 6))
		var yaw: = rng.randf() * TAU
		var s: = rng.randf_range(0.9, 1.3)
		if Z.weights(p).barren < 0.6 or Z.near_slot(p.x, p.z):
			continue
		xf.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * s), p))
	_multi(self, bone_pile_mesh(), xf, "Bones", float(cap.vis_small))
	stats["bones"] = xf.size()




func _gas(cap: Dictionary) -> void :
	var root: = Node3D.new()
	root.name = "GasRing"
	root.add_to_group("map_gas")
	add_child(root)
	var shader: Shader = load("res://scripts/env/env_rad_front.gdshader")
	var wall: = ShaderMaterial.new()
	wall.shader = shader
	wall.set_shader_parameter("noise_tex", _noise)
	wall.set_shader_parameter("strength", 0.85)
	wall.set_shader_parameter("wall", 1.0)
	wall.set_shader_parameter("night", 0.6)
	var lying: ShaderMaterial = wall.duplicate()
	lying.set_shader_parameter("wall", 0.0)
	lying.set_shader_parameter("strength", 0.75)
	var B: Rect2 = Z.BARREN
	var W: = Z.GAS_W

	var runs: = [
		[Vector2(B.position.x + W * 0.5, B.position.y), Vector2(B.position.x + W * 0.5, B.end.y), Vector2(1, 0)], 
		[Vector2(B.position.x, B.position.y + W * 0.5), Vector2(B.end.x, B.position.y + W * 0.5), Vector2(0, 1)], 
		[Vector2(B.end.x - W * 0.5 + Z.GAS_OUT * 0.5, B.position.y), Vector2(B.end.x - W * 0.5 + Z.GAS_OUT * 0.5, Z.GAS_OPEN_Z), Vector2(-1, 0)], 
	]
	var walls: = 0
	var band_w: = W + (Z.GAS_OUT if false else 0.0)
	for run in runs:
		var a: Vector2 = run[0]
		var b: Vector2 = run[1]
		var inward: Vector2 = run[2]
		var length: = a.distance_to(b)
		var dir: = (b - a).normalized()
		var segs: = maxi(1, int(ceil(length / GAS_SEG)))
		for i in segs:
			if walls >= int(cap.gas_walls):
				break
			var c: = a + dir * (length * (i + 0.5) / segs)
			var seg_len: = length / segs + 1.0

			for side in [-1.0, 1.0]:
				var mi: = MeshInstance3D.new()
				var qm: = QuadMesh.new()
				qm.size = Vector2(seg_len, GAS_WALL_H)
				mi.mesh = qm
				mi.material_override = wall
				var at: Vector2 = c + inward * float(side) * band_w * 0.5
				mi.position = Vector3(at.x, GAS_WALL_H * 0.5, at.y)
				mi.rotation.y = atan2( - dir.y, dir.x)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.visibility_range_end = 220.0
				mi.name = "GasWall%d%s" % [walls, "a" if side < 0.0 else "b"]
				root.add_child(mi)
				gas_nodes.append(mi)
			walls += 1

			var lm: = MeshInstance3D.new()
			var pm: = PlaneMesh.new()
			pm.size = Vector2(seg_len, band_w) if absf(dir.x) > 0.5 else Vector2(band_w, seg_len)
			lm.mesh = pm
			lm.material_override = lying
			lm.position = Vector3(c.x, 0.35, c.y)
			lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			lm.visibility_range_end = 200.0
			lm.name = "GasHaze%d" % walls
			root.add_child(lm)
			gas_nodes.append(lm)

	var motes_mat: = ShaderMaterial.new()
	motes_mat.shader = load("res://scripts/env/env_motes.gdshader")
	motes_mat.set_shader_parameter("rise", 6.0)
	var quad: = QuadMesh.new()
	quad.size = Vector2(0.22, 0.22)
	quad.material = motes_mat
	var rng: = RandomNumberGenerator.new()
	rng.seed = Z.DENSE_SEED + 11
	var mm: = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = quad
	var pts: Array[Vector3] = []
	var tries: = 0
	while pts.size() < int(cap.gas_motes) and tries < 20000:
		tries += 1
		var p: = Vector3(rng.randf_range(B.position.x, B.end.x + Z.GAS_OUT), rng.randf_range(0.0, 2.0), rng.randf_range(B.position.y, B.end.y))
		if Z.gas_amount(p) > 0.6:
			pts.append(p)
	mm.instance_count = pts.size()
	for i in pts.size():
		mm.set_instance_transform(i, Transform3D(Basis(), pts[i]))
		mm.set_instance_color(i, Color(1, 1, 1, rng.randf()))
	var mmi: = MultiMeshInstance3D.new()
	mmi.name = "GasMotes"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(B.position.x - 10, -1, B.position.y - 10), Vector3(B.size.x + 30, 12, B.size.y + 20))
	mmi.visibility_range_end = float(cap.vis_motes) + 120.0
	root.add_child(mmi)
	var lights: = 0
	for at in [Vector3(B.position.x + 7, 2.5, -160), Vector3(B.end.x, 2.5, -165)]:
		if lights >= int(cap.lights):
			break
		var l: = OmniLight3D.new()
		l.light_color = Color(0.45, 1.0, 0.35)
		l.light_energy = 1.3
		l.omni_range = 22.0
		l.shadow_enabled = false
		l.position = at
		l.distance_fade_enabled = true
		l.distance_fade_begin = 90.0
		l.distance_fade_length = 30.0
		root.add_child(l)
		lights += 1
	stats["gas_walls"] = walls
	stats["gas_motes"] = pts.size()
	stats["gas_lights"] = lights




func _overgrown(world: Node, cap: Dictionary) -> void :
	var trees: Array = []
	var forest: Node = world.get_node_or_null("DeepForest") if world != null else null
	if forest and forest.has_meta("trees"):
		trees = forest.get_meta("trees")
	elif world is World:
		trees = EnvNature.forest_points(world)
	trees_cache = trees
	var rng: = RandomNumberGenerator.new()
	rng.seed = Z.DENSE_SEED + 13
	var vines: Array = []
	var moss: Array = []
	var bushes: Array = []
	for t in trees:
		var p: = Vector3(t.x, 0, t.z)
		if Z.influence(p) < 0.5:
			continue
		var w: = Z.weights(p)
		var green: float = w.overgrown + 0.8 * w.puddles + 0.5 * w.flooded
		var moss_p: float = green + 0.3 * w.deep_forest
		var s: float = t.y
		if rng.randf() < moss_p and moss.size() < int(cap.moss):
			moss.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.8, 1.3), s)), Vector3(p.x, 1.1 * s, p.z)))
		if rng.randf() < green:
			for k in rng.randi_range(2, 4):
				if vines.size() >= int(cap.vines):
					break
				var a: = rng.randf() * TAU
				var r: = rng.randf_range(0.6, 2.2) * s
				var length: = rng.randf_range(2.0, 5.0)
				var top: = rng.randf_range(5.5, 8.0) * s
				vines.append(Transform3D(Basis(Vector3.UP, a).scaled(Vector3(1, length, 1)), Vector3(p.x + cos(a) * r, top - length * 0.5, p.z + sin(a) * r)))
			if rng.randf() < 0.7 and bushes.size() < int(cap.bushes):
				var o: = Vector3(rng.randf_range(-2.5, 2.5), 0, rng.randf_range(-2.5, 2.5))
				var bs: = rng.randf_range(0.8, 1.5)
				bushes.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(bs * 1.3, bs * 0.9, bs * 1.3)), p + o))
	var vine: = BoxMesh.new()
	vine.size = Vector3(0.06, 1.0, 0.03)
	var vm: = StandardMaterial3D.new()
	vm.albedo_color = Color(0.17, 0.25, 0.12)
	vm.roughness = 0.85
	vine.material = vm
	var sleeve: = CylinderMesh.new()
	sleeve.top_radius = 0.36
	sleeve.bottom_radius = 0.5
	sleeve.height = 2.2
	sleeve.radial_segments = 8
	sleeve.rings = 1
	var sm: = StandardMaterial3D.new()
	sm.albedo_color = Color(0.2, 0.3, 0.13)
	sm.roughness = 1.0
	sleeve.material = sm
	if not vines.is_empty():
		_multi(self, vine, vines, "Vines", float(cap.vis_vines))
	# Plain green cylinders wrapped on trunks. Skip them when the Poly Haven trees are in:
	# they read as a stray post under trees near camp.
	if not moss.is_empty() and not EnvPolyhaven.available():
		_multi(self, sleeve, moss, "MossTrunks", float(cap.vis_vines))
	var bush: = EnvAssets.tinted("nature/plant_bushLarge", Color(0.32, 0.46, 0.26))
	if bush == null:
		var sp: = SphereMesh.new()
		sp.radius = 0.8
		sp.height = 1.2
		sp.radial_segments = 8
		sp.rings = 4
		var bm: = StandardMaterial3D.new()
		bm.albedo_color = Color(0.16, 0.24, 0.12)
		sp.material = bm
		bush = sp
	if not bushes.is_empty():
		_multi(self, bush, bushes, "OvergrownBushes", float(cap.vis_small))
	_tall_grass(cap)
	stats["vines"] = vines.size()
	stats["moss"] = moss.size()
	stats["bushes"] = bushes.size()


# field_grass.glb is the tallest grass mesh in the repo (~12 m). Scaled down and packed in the overgrown band.
func _tall_grass(cap: Dictionary) -> void:
	var mesh: Mesh = _field_grass_mesh()
	if mesh == null:
		return
	var rng: = RandomNumberGenerator.new()
	rng.seed = Z.DENSE_SEED + 21
	var low: bool = float(cap.get("vis_small", 60.0)) < 50.0
	var step: = 2.4 if low else 1.25
	var limit: = 900 if low else 2600
	var xf: Array = []
	var region: Rect2 = Expansions.REGIONS["forest"]
	var z: = -18.0
	while z < 28.0 and xf.size() < limit:
		var x: = region.position.x + 4.0
		while x < region.end.x and xf.size() < limit:
			var px: = x + rng.randf_range(-step * 0.65, step * 0.65)
			var pz: = z + rng.randf_range(-step * 0.65, step * 0.65)
			var p: = Vector3(px, 0, pz)
			if Z.weights(p).overgrown > 0.45 and Z.influence(p) > 0.35 and Vector2(px, pz).distance_to(Z.OMJ_CAMP) > 14.0:
				var s: = rng.randf_range(0.12, 0.2)
				var yaw: = rng.randf() * TAU
				xf.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(s, s * rng.randf_range(0.85, 1.15), s)), p))
			x += step
		z += step
	if xf.is_empty():
		return
	var reach: = 26.0 if low else 42.0
	_multi(self, mesh, xf, "TallGrass", reach)
	stats["tall_grass"] = xf.size()


static func _field_grass_mesh() -> Mesh:
	var path: = "res://assets/env/3td/field_grass.glb"
	if not ResourceLoader.exists(path):
		return null
	var ps: = load(path) as PackedScene
	if ps == null:
		return null
	var scene: = ps.instantiate()
	var mesh: Mesh = EnvAssets.bake(scene)
	scene.free()
	if mesh == null:
		return null
	var tex: Texture2D = load("res://assets/env/3td/tex/field_grass.png")
	var mat: = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.35
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.9
	mesh = mesh.duplicate()
	for i in mesh.get_surface_count():
		mesh.surface_set_material(i, mat)
	return mesh


func _mist(cap: Dictionary) -> void :
	var n: = mini(int(cap.mist_layers), MIST_HEIGHTS.size())
	for i in n:
		var mat: = ShaderMaterial.new()
		mat.shader = MIST_SHADER
		mat.set_shader_parameter("noise_tex", _noise)
		mat.set_shader_parameter("borders", Vector4(Z.BORDERS[0], Z.BORDERS[1], Z.BORDERS[2], Z.BORDERS[3]))
		mat.set_shader_parameter("blends", Vector4(Z.BLEND[0], Z.BLEND[1], Z.BLEND[2], Z.BLEND[3]))
		mat.set_shader_parameter("barren_x_end", Z.BARREN.end.x)
		mat.set_shader_parameter("barren_x_start", Z.BARREN.position.x)
		mat.set_shader_parameter("barren_x_blend", Z.BARREN_X_BLEND)
		var P: Dictionary = Z.PROFILES
		mat.set_shader_parameter("mist_a", Vector4(P.barren.mist, P.deep_forest.mist, P.overgrown.mist, P.puddles.mist))
		mat.set_shader_parameter("mist_flooded", P.flooded.mist)
		mat.set_shader_parameter("lane_end_x", Z.LANE.end.x)
		mat.set_shader_parameter("lane_start_x", Z.LANE.position.x)
		mat.set_shader_parameter("seed", float(i) * 0.37)
		mat.set_shader_parameter("strength", 0.34 - 0.06 * i)
		mist_mats.append(mat)
		var mi: = MeshInstance3D.new()
		var pm: = PlaneMesh.new()
		pm.size = Vector2(Z.LANE.size.x + 24.0, Z.LANE.size.y)
		mi.mesh = pm
		mi.material_override = mat
		mi.position = Vector3(Z.LANE.get_center().x + 12.0, MIST_HEIGHTS[i], Z.LANE.get_center().y)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.name = "Mist%d" % i
		add_child(mi)
	stats["mist_layers"] = n


func _moon() -> void :
	moon_mat = ShaderMaterial.new()
	moon_mat.shader = MOON_SHADER
	moon_mat.set_shader_parameter("show", 0.0)
	var mi: = MeshInstance3D.new()
	var qm: = QuadMesh.new()
	qm.size = Vector2.ONE
	mi.mesh = qm
	mi.material_override = moon_mat
	mi.position = MOON_AT
	mi.scale = Vector3.ONE * MOON_SIZE
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2))
	mi.name = "Moon"
	add_child(mi)








static func grove_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	var rng: = RandomNumberGenerator.new()
	rng.seed = GROVE_SEED
	var c: = Vector2(Z.SPAWN.x, Z.SPAWN.z)
	var tries: = 0
	while out.size() < GROVE_TRUNKS and tries < 400:
		tries += 1
		var a: = rng.randf() * TAU
		var r: = rng.randf_range(GROVE_R.x, GROVE_R.y)
		var q: = c + Vector2(cos(a), sin(a)) * r
		var rad: = rng.randf_range(0.8, 1.35)
		if absf(q.y - c.y) < 3.6 + rad and q.x > c.x - 1.0:
			continue
		var ok: = true
		for o in out:
			if Vector2(o.x, o.z).distance_to(q) < o.y + rad + 2.2:
				ok = false
				break
		if ok:
			out.append(Vector3(q.x, rad, q.y))
	return out


static func giant_trunk_mesh() -> ArrayMesh:
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides: = 10
	var rings: = [[0.0, 1.55], [0.7, 1.15], [2.0, 1.0], [7.0, 0.85], [14.0, 0.62], [20.0, 0.4]]
	for i in rings.size() - 1:
		var y0: float = rings[i][0]
		var y1: float = rings[i + 1][0]
		var r0: float = rings[i][1]
		var r1: float = rings[i + 1][1]
		for k in sides:
			var a0: = TAU * k / sides
			var a1: = TAU * (k + 1) / sides
			var moss0: = clampf(0.5 + 0.5 * cos(a0 - 0.6), 0.0, 1.0) * (1.0 - y0 / 20.0)
			var moss1: = clampf(0.5 + 0.5 * cos(a1 - 0.6), 0.0, 1.0) * (1.0 - y0 / 20.0)
			var bark: = Color(0.23, 0.17, 0.12)
			var moss: = Color(0.22, 0.32, 0.12)
			var c0: = bark.lerp(moss, moss0)
			var c1: = bark.lerp(moss, moss1)
			var p00: = Vector3(cos(a0) * r0, y0, sin(a0) * r0)
			var p01: = Vector3(cos(a1) * r0, y0, sin(a1) * r0)
			var p10: = Vector3(cos(a0) * r1, y1, sin(a0) * r1)
			var p11: = Vector3(cos(a1) * r1, y1, sin(a1) * r1)
			for v in [[p00, c0], [p10, c0], [p11, c1], [p00, c0], [p11, c1], [p01, c1]]:
				st.set_color(v[1])
				st.set_normal(Vector3(v[0].x, 0.0, v[0].z).normalized())
				st.add_vertex(v[0])
	return st.commit()


static func fern_mesh() -> ArrayMesh:
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in 7:
		var a: = TAU * f / 7.0 + 0.3
		var d: = Vector3(cos(a), 0.0, sin(a))
		var side: = Vector3( - d.z, 0.0, d.x)
		var base: = Vector3(0, 0.05, 0)
		var mid: = d * 0.55 + Vector3(0, 0.55, 0)
		var tip: = d * 1.05 + Vector3(0, 0.25, 0)
		var g: = Color(0.16, 0.36 + 0.03 * f, 0.12)
		for tri in [[base, mid + side * 0.22, mid - side * 0.22], [mid - side * 0.22, mid + side * 0.22, tip]]:
			for v in tri:
				st.set_color(g)
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	return st.commit()


func _spawn_grove() -> void :
	var root: = Node3D.new()
	root.name = "SpawnGrove"
	add_child(root)
	var key: = "low" if low else "high"
	var mat: = StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0

	var trunk: = TF.trunk_mesh(20.0)
	trunk.surface_set_material(0, mat)
	var xforms: Array = []
	for g in grove_points():
		var b: = Basis.from_scale(Vector3(g.y, 1.0, g.y)).rotated(Vector3.UP, g.x * 0.37)
		xforms.append(Transform3D(b, Vector3(g.x, 0.0, g.z)))
		var body: = StaticBody3D.new()
		body.name = "GroveTrunk%d" % grove_trunks.size()
		var cs: = CollisionShape3D.new()
		var cyl: = CylinderShape3D.new()
		cyl.radius = 1.25 * g.y
		cyl.height = 6.0
		cs.shape = cyl
		cs.position.y = 3.0
		body.add_child(cs)
		body.position = Vector3(g.x, 0.0, g.z)
		root.add_child(body)
		grove_trunks.append(g)
	_multi(root, trunk, xforms, "GroveTrunks", float(Z.caps(low).vis_dead))

	var crown: = TF.canopy_mesh(19.0, GROVE_SEED)
	crown.surface_set_material(0, TF.vc_mat(7.0, 15.0))
	_multi(root, crown, xforms, "GroveCanopies", float(Z.caps(low).vis_dead))
	var bush: = TF.bush_mesh(GROVE_SEED + 3)
	bush.surface_set_material(0, TF.vc_mat())
	var brng: = RandomNumberGenerator.new()
	brng.seed = GROVE_SEED + 2
	var bxs: Array = []
	var bc: = Vector2(Z.SPAWN.x, Z.SPAWN.z)
	var btries: = 0
	while bxs.size() < (40 if low else 90) and btries < 3000:
		btries += 1
		var q: = bc + Vector2(brng.randf_range(-18, 18), brng.randf_range(-18, 18))
		if q.distance_to(bc) < 3.5 or (absf(q.y - bc.y) < 2.6 and q.x > bc.x):
			continue
		var sc: = brng.randf_range(0.8, 1.6)
		bxs.append(Transform3D(Basis.from_scale(Vector3(sc * 1.3, sc, sc * 1.3)).rotated(Vector3.UP, brng.randf() * TAU), Vector3(q.x, 0.0, q.y)))
	_multi(root, bush, bxs, "GroveBushes", 60.0)
	stats["grove_bushes"] = bxs.size()

	var fern: = fern_mesh()
	var fm: = StandardMaterial3D.new()
	fm.vertex_color_use_as_albedo = true
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	fm.roughness = 0.9
	fern.surface_set_material(0, fm)
	var rng: = RandomNumberGenerator.new()
	rng.seed = GROVE_SEED + 1
	var fx: Array = []
	var c: = Vector2(Z.SPAWN.x, Z.SPAWN.z)
	var tries: = 0
	while fx.size() < int(FERNS[key]) and tries < 4000:
		tries += 1
		var q: = c + Vector2(rng.randf_range(-17, 17), rng.randf_range(-17, 17))
		if q.distance_to(c) < 2.4 or (absf(q.y - c.y) < 2.2 and q.x > c.x):
			continue
		var sc: = rng.randf_range(0.7, 1.5)
		fx.append(Transform3D(Basis.from_scale(Vector3.ONE * sc).rotated(Vector3.UP, rng.randf() * TAU), Vector3(q.x, 0.0, q.y)))
	_multi(root, fern, fx, "GroveFerns", 45.0)

	var sm: = StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	sm.albedo_color = Color(1.0, 0.9, 0.62, 0.16)
	sm.albedo_texture = _noise
	for i in int(SHAFTS[key]):
		var a: = 1.1 + i * 1.7
		var mi: = MeshInstance3D.new()
		var qm: = QuadMesh.new()
		qm.size = Vector2(2.2, 16.0)
		mi.mesh = qm
		mi.material_override = sm
		mi.position = Vector3(c.x + cos(a) * 5.0, 7.0, c.y + sin(a) * 5.0)
		mi.rotation = Vector3(0.0, a, 0.42)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = 60.0
		mi.name = "LightShaft%d" % i
		root.add_child(mi)

	var mm: = StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.albedo_color = Color(0.78, 0.84, 0.8, 0.22)
	mm.albedo_texture = _noise
	mm.uv1_scale = Vector3(3, 3, 3)
	var mist: = MeshInstance3D.new()
	var pm: = PlaneMesh.new()
	pm.size = Vector2(40, 40)
	mist.mesh = pm
	mist.material_override = mm
	mist.position = Vector3(c.x, 0.7, c.y)
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mist.name = "GroveMist"
	root.add_child(mist)
	stats["grove_trunks"] = grove_trunks.size()
	stats["grove_ferns"] = fx.size()




func _night_front() -> void :
	night_front = MeshInstance3D.new()
	night_front.name = "NightGasFront"
	night_front.add_to_group("map_night_gas")
	var wall: = ShaderMaterial.new()
	wall.shader = load("res://scripts/env/env_rad_front.gdshader")
	wall.set_shader_parameter("noise_tex", _noise)
	wall.set_shader_parameter("strength", 0.8)
	wall.set_shader_parameter("wall", 1.0)
	wall.set_shader_parameter("night", 0.8)
	night_front.material_override = wall
	night_front.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	night_front.visible = false
	add_child(night_front)




static func front_mesh(r: float, segs: = 96, h: = 9.0) -> ArrayMesh:
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: = 0
	for i in segs:
		var a0: = TAU * i / segs
		var a1: = TAU * (i + 1) / segs
		var p0: = Vector3(N.CENTER.x + cos(a0) * r, 0.0, N.CENTER.y + sin(a0) * r)
		var p1: = Vector3(N.CENTER.x + cos(a1) * r, 0.0, N.CENTER.y + sin(a1) * r)
		var mid: = (p0 + p1) * 0.5
		if Z.influence(mid) < N.LANE_MIN or N.in_safe(mid):
			continue
		var u0: = float(i) / 8.0
		var u1: = float(i + 1) / 8.0
		for v in [[p0, Vector2(u0, 1)], [p0 + Vector3(0, h, 0), Vector2(u0, 0)], [p1 + Vector3(0, h, 0), Vector2(u1, 0)], 
				[p0, Vector2(u0, 1)], [p1 + Vector3(0, h, 0), Vector2(u1, 0)], [p1, Vector2(u1, 1)]]:
			st.set_uv(v[1])
			st.set_normal((Vector3(N.CENTER.x, 0, N.CENTER.y) - mid).normalized())
			st.add_vertex(v[0])
		n += 1
	if n == 0:
		return null
	return st.commit()



func night_radius_for(g: Node) -> float:
	if g == null:
		return N.R_DAY
	var cyc: Variant = g.get("cycle")
	if cyc == null or not is_instance_valid(cyc):
		return N.R_DAY
	var ds: = float(cyc.get("day_seconds")) if cyc.get("day_seconds") != null else DayNightCycle.DAY_SECONDS
	return N.radius(str(cyc.phase), float(cyc.t), ds, DayNightCycle.NIGHT_SECONDS)


func _update_front() -> void :
	if night_front == null:
		return
	if night_r >= N.R_DAY - 0.01:
		night_front.visible = false
		_front_drawn_r = -1.0
		return
	if absf(night_r - _front_drawn_r) > 0.5:
		night_front.mesh = front_mesh(night_r, 64 if low else 96)
		_front_drawn_r = night_r
	night_front.visible = night_front.mesh != null


func _safe_spots() -> Array:
	var out: Array = []
	var nodes: Array = get_tree().get_nodes_in_group("map_safe_ground") if is_inside_tree() else []
	for n in nodes:
		if n is Node3D:
			out.append([Vector2((n as Node3D).global_position.x, (n as Node3D).global_position.z), float(n.get_meta("radius", 8.0))])
	return out



func _night_warn(g: Node, p: Vector3) -> void :
	if g == null or g.get("ui") == null:
		return
	if night_r >= N.R_DAY - 0.01:
		night_warned = false
		night_in_warned = false
		return
	var safe: = N.in_safe(p, safe_extra)
	var inside: = N.amount(p, night_r, safe_extra) > 0.0
	var fd: = N.front_distance(p, night_r)
	if inside and not night_in_warned:
		night_in_warned = true
		g.ui.flash_banner("Night radiation! Get to safe ground: camp or the spawn grove")
	elif not inside:
		night_in_warned = false
		if not night_warned and not safe and fd < N.WARN_AT and Z.influence(p) >= N.LANE_MIN:
			night_warned = true
			g.ui.flash_banner("The night gas is closing in (%d m). Head back to camp" % maxi(0, int(fd)))


func _slots() -> void :
	var root: = Node3D.new()
	root.name = "MapPropSlots"
	add_child(root)

	var props: = Node3D.new()
	props.name = "MapProps"
	add_child(props)
	var counts: = {}
	for s in Z.slots():
		var m: = Marker3D.new()
		m.name = "Slot_%s" % s.id
		m.position = s.pos
		m.rotation.y = s.yaw
		m.add_to_group("map_prop_slot")
		for k in ["zone", "kind", "seed", "variant", "id"]:
			m.set_meta(k, s[k])
		if s.kind == "wagon":
			m.set_meta("loot", Z.wagon_loot(s.seed))
		root.add_child(m)
		slot_markers.append(m)
		if s.kind == "helicopter":
			heli_spots.append(s.pos)
		var path: String = Z.SLOT_SCENES.get(s.kind, "")
		var ready_kinds: = ["pickup", "helicopter", "wagon", "temple", "tower"]
		if path != "" and s.kind in ready_kinds and ResourceLoader.exists(path):
			var scene: PackedScene = load(path)
			var inst: = scene.instantiate() as Node3D
			if inst:
				if "variant" in inst:
					var vc: int = int(inst.get_script().get_script_constant_map().get("VARIANT_COUNT", 1)) if inst.get_script() else 1
					inst.set("variant", int(s.variant) % maxi(vc, 1))
				if "loot_seed" in inst:
					inst.set("loot_seed", int(s.seed))
				inst.name = "Prop_%s" % s.id
				inst.position = s.pos
				inst.rotation.y = s.yaw
				inst.set_meta("slot", s.id)
				props.add_child(inst)
				filled[s.id] = path
				if s.kind == "temple":
					temple = inst
					_underground(inst)
				elif s.kind == "tower":
					tower = inst
				if s.kind in ["temple", "tower"]:
					_structure_spots(inst, props)
		counts[s.kind] = int(counts.get(s.kind, 0)) + 1

	for s in Z.backpack_slots(trees_cache):
		var m: = Marker3D.new()
		m.name = "Slot_%s" % s.id
		m.position = s.pos
		m.rotation.y = s.yaw
		m.add_to_group("map_prop_slot")
		m.add_to_group("map_tree_backpack_slot")
		for k in ["zone", "kind", "seed", "variant", "id", "tree"]:
			m.set_meta(k, s[k])
		root.add_child(m)
		slot_markers.append(m)
		backpack_markers.append(m)
		counts[s.kind] = int(counts.get(s.kind, 0)) + 1


		var bp_path: String = Z.SLOT_SCENES.get("tree_backpack", "")
		if bp_path != "" and ResourceLoader.exists(bp_path):
			var bp: = (load(bp_path) as PackedScene).instantiate() as Node3D
			if bp:
				if "loot_seed" in bp:
					bp.set("loot_seed", int(s.seed))
				bp.name = "Prop_%s" % s.id
				bp.position = s.pos
				bp.rotation.y = s.yaw
				bp.set_meta("slot", s.id)
				props.add_child(bp)
				filled[s.id] = bp_path
	stats["slots"] = counts
	stats["filled"] = filled.size()
	stats["structure_loot"] = structure_loot.size()
	stats["guard_spots"] = guard_spots.size()
	stats["night_gas"] = {"r_day": N.R_DAY, "r_dusk": N.R_DUSK, "r_night": N.R_NIGHT, "dps": N.NIGHT_DPS}
	stats["catacombs"] = {"loot": catacomb_loot.size(), "niches": niche_spots.size(), "boss_spot": boss_spot != null, "shortcut": shortcut != null, "exit": exit_spot != null, "fallbacks": fallbacks}



static func _rel(top: Node3D, n: Node3D) -> Transform3D:
	var xf: = Transform3D.IDENTITY
	var cur: Node = n
	while cur != null and cur != top:
		if cur is Node3D:
			xf = (cur as Node3D).transform * xf
		cur = cur.get_parent()
	return xf




func _structure_spots(inst: Node3D, props: Node3D) -> void :
	var piece: String = str(inst.get_meta("piece", "temple" if inst == temple else "tower_station"))
	var used: = {}
	for m in get_tree_loot_keys(props):
		used[m] = true
	var is_temple: = inst == temple
	var levels_with_loot: = {}
	for n in inst.find_children("*", "Node3D", true, false):
		var mk: = n as Node3D
		var groups: Array = mk.get_groups()
		var local: = _rel(inst, mk).origin
		var w: Vector3 = (inst.transform * _rel(inst, mk)).origin
		var lv: = C.level_of(mk.get_meta("level") if mk.has_meta("level") else null, groups, local.y)
		if is_temple:
			if mk.is_in_group("catacomb_niche_spawn"):
				niche_spots.append(w)
				var out_dir: Vector3 = mk.get_meta("niche_out", Vector3.ZERO)
				niche_dirs.append((inst.transform.basis * (_rel(inst, mk).basis * out_dir)).normalized() if out_dir != Vector3.ZERO else Vector3.ZERO)
				continue
			if mk.is_in_group("sanctum_shortcut_exit"):
				exit_spot = w
				continue
			if mk.is_in_group("sanctum_boss_spot"):
				boss_spot = w
				continue
			if shortcut == null and (mk.name == &"SanctumShortcut" or mk.is_in_group("sanctum_shortcut")):
				shortcut = mk
			if mk.is_in_group("map_spawn_spot"):
				guard_spots.append({"pos": w, "level": lv})
		var sanctum: = is_temple and mk.is_in_group("sanctum_loot_spot")
		if not (mk is Marker3D and mk.is_in_group("map_loot_spot")) and not sanctum:
			continue
		if sanctum:
			lv = 3
		var tier: String = str(mk.get_meta("loot_tier", "common"))
		if tier not in ["common", "rare"]:
			tier = "common"
		var lm: = _loot_at(w, used, is_temple and lv > 0, lv, tier, piece)
		lm.name = "Loot_%s_%s" % [piece, mk.name]
		props.add_child(lm)
		structure_loot.append(lm)
		if is_temple and lv > 0:
			levels_with_loot[lv] = true
	if not is_temple:
		return
	if shortcut == null:
		shortcut = inst.find_child("SanctumShortcut", true, false)


	for lv in [1, 2, 3]:
		if not levels_with_loot.has(lv):
			var lm: = _loot_at(inst.transform * Vector3(-2.5, C.LEVEL_Y[lv], -2.5), used, true, lv, "common", piece)
			lm.name = "Loot_temple_fallback_L%d" % lv
			props.add_child(lm)
			structure_loot.append(lm)
			fallbacks.append("loot_L%d" % lv)
	if boss_spot == null:
		for sp in guard_spots:
			if int(sp.level) == 3:
				boss_spot = sp.pos
				break
		if boss_spot == null:
			boss_spot = inst.transform * Vector3(0, C.LEVEL_Y[3], -2.0)
		fallbacks.append("boss_spot")
	if niche_spots.is_empty():
		fallbacks.append("niches")
	if shortcut == null:
		fallbacks.append("shortcut")



func _loot_at(w: Vector3, used: Dictionary, catacomb: bool, lv: int, tier: String, piece: String) -> LootMarker:
	var at: = w
	for off in [Vector3.ZERO, Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(1, 0, 1), Vector3(-1, 0, -1), Vector3(2, 0, 0), Vector3(-2, 0, 0)]:
		at = w + off
		if not used.has(LootTable.key(at)):
			break
	used[LootTable.key(at)] = true
	var lm: LootMarker
	if catacomb:
		lm = CATACOMB_LOOT.new()
		lm.set("level", lv)
		lm.tier = "rare" if lv >= 3 else "common"
		lm.theme = "shelf"
		catacomb_loot.append(lm)
	else:
		lm = LootMarker.new()
		lm.tier = tier
		lm.theme = str((Z.STRUCTURE_THEMES.get(piece, {}) as Dictionary).get(tier, "shelf"))
	lm.position = at
	lm.set_meta("piece", piece)
	lm.set_meta("level", lv)
	return lm



static func get_tree_loot_keys(props: Node3D) -> Array:
	var out: = []
	for c in props.get_children():
		if c is LootMarker:
			out.append(LootTable.key((c as Node3D).position))
	return out



func _underground(inst: Node3D) -> void :
	var boxes: = Z.temple_underground_boxes(inst.position, inst.rotation.y)
	for i in boxes.size():
		var u: = Node3D.new()
		u.name = "TempleUnderground" if i == 0 else "TempleShaftUnderground"
		u.set_meta("box", boxes[i])
		u.add_to_group("map_underground")
		add_child(u)



func temple_hole() -> Rect2:
	if temple == null:
		return Rect2()
	return Z.temple_rect(Z.TEMPLE_HOLE, temple.position, temple.rotation.y)



func temple_holes() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if temple == null:
		return out
	for h in Z.TEMPLE_HOLES:
		out.append(Z.temple_rect(h, temple.position, temple.rotation.y))
	return out





func cut_ground_hole(world_root: Node) -> Dictionary:
	var holes: = temple_holes()
	var res: = {"cut": 0, "skipped": 0, "holes": holes.size()}
	if holes.is_empty() or world_root == null:
		return res
	var hole: = holes[0]
	for h in holes:
		hole = hole.merge(h)
	for n in world_root.find_children("*", "MeshInstance3D", true, false):
		var mi: = n as MeshInstance3D
		var pm: = mi.mesh as PlaneMesh
		if pm == null or pm.orientation != PlaneMesh.FACE_Y:
			continue
		var xf: Transform3D = mi.global_transform if mi.is_inside_tree() else _rel(null, mi)
		if absf(xf.origin.y) > 0.3:
			continue
		var sx: float = xf.basis.x.length()
		var sz: float = xf.basis.z.length()
		if absf(xf.basis.x.normalized().dot(Vector3.RIGHT)) < 0.9999 or absf(xf.basis.y.normalized().dot(Vector3.UP)) < 0.9999 or xf.basis.x.x < 0.0 or xf.basis.z.z < 0.0:

			var c: = Vector2(xf.origin.x, xf.origin.z)
			if c.distance_to(hole.get_center()) < (pm.size.length() * maxf(sx, sz)) * 0.5:
				res.skipped += 1
			continue
		var lc: = Vector2(pm.center_offset.x, pm.center_offset.z)
		var lr: = Rect2(lc - pm.size * 0.5, pm.size)
		var wr: = Rect2(Vector2(xf.origin.x + lr.position.x * sx, xf.origin.z + lr.position.y * sz), Vector2(lr.size.x * sx, lr.size.y * sz))
		if not wr.intersects(hole):
			continue
		var lhs: Array[Rect2] = []
		for h in holes:
			var lh: = Rect2(Vector2((h.position.x - xf.origin.x) / sx, (h.position.y - xf.origin.z) / sz), Vector2(h.size.x / sx, h.size.y / sz)).intersection(lr)
			if lh.has_area():
				lhs.append(lh)
		if lhs.is_empty():
			continue
		mi.mesh = _frame_mesh(lr, lhs, pm.center_offset.y, pm.material)
		mi.set_meta("hole_cut", true)
		res.cut += 1
	hole_cut = res
	stats["hole_cut"] = res
	return res


static func _frame_mesh(lr: Rect2, holes: Array[Rect2], y: float, mat: Material) -> ArrayMesh:

	var rects: Array[Rect2] = [lr]
	for lh in holes:
		var next: Array[Rect2] = []
		for r in rects:
			next.append_array(_subtract(r, lh))
		rects = next
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rects:
		if r.size.x <= 0.001 or r.size.y <= 0.001:
			continue
		var c: = [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]
		for i in [0, 1, 2, 0, 2, 3]:
			var v: Vector2 = c[i]
			st.set_normal(Vector3.UP)
			st.set_tangent(Plane(1, 0, 0, 1))
			st.set_uv((v - lr.position) / lr.size)
			st.add_vertex(Vector3(v.x, y, v.y))
	var am: = st.commit()
	if mat != null and am.get_surface_count() > 0:
		am.surface_set_material(0, mat)
	return am




func _game() -> Node:
	var w: = get_parent()
	var g: = w.get_parent() if w else null
	if g and "player" in g and "mode" in g and "run" in g:
		return g
	return null


func _process(delta: float) -> void :
	var g: = _game()
	if g != null and not shortcut_open and typeof(g.get("run")) == TYPE_DICTIONARY and bool(((g.run as Dictionary).get("catacombs", {}) as Dictionary).get("shortcut_open", false)):
		open_shortcut()
	_tick_fallback_lift(g)
	night_r = night_radius_for(g)
	_update_front()
	if g != null and str(g.get("mode")) == "play" and g.get("player") != null:
		var cl: Variant = g.get("coop")
		if cl != null and int(cl.get("role")) == CoopSession.Role.CLIENT:
			_night_warn(g, g.player.position)
	var target: Dictionary = Z.NEUTRAL
	var night_show: = 0.0
	if g != null and str(g.mode) == "play" and g.player != null:
		target = Z.profile(g.player.position)
		night_show = 0.25 + 0.75 * float(target.night)
	var k: = minf(1.0, delta * 0.8)
	for key in current:
		if current[key] is Color:
			current[key] = (current[key] as Color).lerp(target[key], k)
		else:
			current[key] = lerpf(float(current[key]), float(target[key]), k)
	var rain: = float(current.rain)
	if g != null and "weather" in g and g.weather != null:
		rain = maxf(rain, float(g.weather.get("_rain_level")))
	for m in ground_mats:
		m.set_shader_parameter("rain", rain)
	var bright: = 1.0
	if g != null and "sun" in g and g.sun != null:
		bright = clampf(g.sun.light_energy / 1.3, 0.22, 1.0)
	for m in mist_mats:
		m.set_shader_parameter("brightness", bright)
	if moon_mat:
		var cur_show: = float(moon_mat.get_shader_parameter("show")) if moon_mat.get_shader_parameter("show") != null else 0.0
		moon_mat.set_shader_parameter("show", lerpf(cur_show, night_show, k))





func tick_gas(game: Node, delta: float) -> float:
	night_r = night_radius_for(game)
	safe_extra = _safe_spots()
	var p: Vector3 = game.player.position
	var ring: = Z.gas_dps(p)
	var night: = N.dps(p, night_r, safe_extra)
	_night_warn(game, p)
	var run: Dictionary = game.run
	var wearing: = str((run.get("worn", {}) as Dictionary).get("torso", "")) == N.HAZMAT
	if wearing and float(run.get("hazmat_life", -1.0)) <= 0.0:
		run["hazmat_life"] = N.HAZMAT_LIFE
	var any_gas: = ring + night > 0.0

	var av: Variant = game.get("coop_avatars")
	if typeof(av) == TYPE_DICTIONARY and game.has_method("_hurt_player"):
		for id in av:
			var who: Variant = av[id]
			if who == null or not is_instance_valid(who) or not (who as Node3D).visible:
				continue
			var wp: Vector3 = (who as Node3D).position
			var d: = Z.gas_dps(wp) + N.dps(wp, night_r, safe_extra)
			if d > 0.0:
				any_gas = true
				game._hurt_player(who, delta * d * Difficulty.hazard_mult(run) * N.suit_factor(wearing, float(run.get("hazmat_life", 0.0))), "radiation")
	var factor: = N.suit_factor(wearing, float(run.get("hazmat_life", 0.0)))
	if wearing and any_gas:
		run["hazmat_life"] = float(run.hazmat_life) - delta
		if float(run.hazmat_life) <= 0.0:
			(run.worn as Dictionary).erase("torso")
			run["hazmat_life"] = -1.0
			game.ui.flash_banner("Your hazmat suit is torn through. The radiation burns full again")
	var dps: = (ring + night) * factor
	if dps <= 0.0:
		if gas_warned and Z.gas_amount(p) <= 0.0:
			gas_warned = false
		return 0.0
	if ring > 0.0 and not gas_warned:
		gas_warned = true
		game.ui.flash_banner("Radiation gas! It burns while you stand in the green. Get out")
	if not bool(game.get("debug_god")):
		run.hp -= delta * dps * Difficulty.hazard_mult(run)
	game.ui.set_radiation_tint(0.45)
	if game.get("audio") != null and game.audio.has_method("set_geiger"):
		game.audio.set_geiger(0.8, delta)
	_gas_flash -= delta
	if _gas_flash <= 0.0:
		_gas_flash = 1.0
		game.ui.hurt_flash()
	if float(run.hp) <= 0.0 and game.has_method("_die"):
		game._die("radiation")
	return dps







func tick_guards(game: Node, now: = -1.0) -> int:
	if now < 0.0:
		now = float(Time.get_ticks_msec()) / 1000.0
	if temple == null or str(game.get("mode")) != "play" or game.get("player") == null:
		return 0
	_check_boss(game)
	var tp: = temple.position
	var people: = _survivors(game)
	var near: = false
	for p in people:
		if Vector2(p.x - tp.x, p.z - tp.z).length() <= Z.GUARD_RANGE:
			near = true
	var plan: = C.wave_plan(guard_spots, niche_spots, boss_spot, low, Z.GUARD_PER_LEVEL["low" if low else "high"], Z.GUARD_CAP["low" if low else "high"])
	var rose: = 0
	for lv in [3, 2, 1, 0]:
		var st: Dictionary = waves.get(lv, {"zs": [], "cleared_at": -1.0, "risen": 0})
		waves[lv] = st
		var alive: = 0
		for z in st.zs:
			if is_instance_valid(z) and z.get("dead") != true:
				alive += 1
		if alive > 0:
			continue
		if int(st.risen) > 0 and float(st.cleared_at) < 0.0:
			st.cleared_at = now
		if not near:
			continue
		var list: Array = plan.get(lv, [])
		if list.is_empty():
			continue
		if int(st.risen) > 0 and not C.respawn_due(lv, float(st.cleared_at), now, _someone_on_level(people, lv)):
			continue
		st.zs = []
		for g in list:
			var z: Node3D = game._spawn_at(g.kind, g.pos)
			if z == null:
				continue
			_dress_guard(z, g, lv, tp)
			st.zs.append(z)
		st.risen = int(st.risen) + 1
		st.cleared_at = -1.0
		rose += st.zs.size()
	guards.clear()
	for lv in waves:
		guards.append_array(waves[lv].zs)
	if rose > 0:
		guard_day = int(game.run.day)
		print("map: catacomb waves rose count=%d low=%s" % [rose, low])
	return rose


func _dress_guard(z: Node3D, g: Dictionary, lv: int, tp: Vector3) -> void :
	z.set_meta("nest", true)
	z.set_meta("map_guard", lv)
	if lv > 0:
		var c: = tp + Vector3(0, float(g.pos.y), 0)
		z.set_meta("guard_box", AABB(c - Vector3(Z.GUARD_ROOM, 0, Z.GUARD_ROOM), Vector3(Z.GUARD_ROOM * 2.0, 0, Z.GUARD_ROOM * 2.0)))
	if bool(g.get("niche", false)):
		z.set_meta("catacomb_niche", true)

		var i: = niche_spots.find(g.pos)
		var out_dir: Vector3 = niche_dirs[i] if i >= 0 and i < niche_dirs.size() else Vector3.ZERO
		if out_dir != Vector3.ZERO:
			z.set_meta("niche_out", out_dir)
			z.rotation.y = atan2(out_dir.x, out_dir.z)
		if g.kind == "walker" and z.has_method("make_crawler"):
			z.make_crawler()
	if bool(g.get("boss", false)):
		z.set_meta("sanctum_boss", true)
		z.set_meta("elite_pay", C.BOSS_PAY)
		if "hp" in z:
			z.set("hp", int(round(float(z.get("hp")) * C.BOSS_HP_MULT)))
			if "max_hp" in z:
				z.set("max_hp", int(z.get("hp")))
		if "t" in z and typeof(z.get("t")) == TYPE_DICTIONARY:
			var t: Dictionary = (z.get("t") as Dictionary).duplicate()
			t["player_dmg"] = int(round(float(t.get("player_dmg", 20)) * C.BOSS_DMG_MULT))
			z.set("t", t)
		boss = z


func _survivors(game: Node) -> Array:
	var out: Array = [game.player.position]
	var av: Variant = game.get("coop_avatars")
	if typeof(av) == TYPE_DICTIONARY:
		for id in av:
			var p: Variant = av[id]
			if p != null and is_instance_valid(p) and (p as Node3D).visible:
				out.append((p as Node3D).position)
	return out


func _someone_on_level(people: Array, lv: int) -> bool:
	var tp: = temple.position
	for p in people:
		var inside: = absf(p.x - tp.x) <= Z.TEMPLE_HALF + 1.0 and absf(p.z - tp.z) <= Z.TEMPLE_HALF + 1.0
		if lv == 0:
			inside = Vector2(p.x - tp.x, p.z - tp.z).length() <= Z.TEMPLE_HALF + 12.0
		if inside and absf(p.y - (tp.y + float(C.LEVEL_Y[lv]))) <= C.LEVEL_BAND:
			return true
	return false



func _check_boss(game: Node) -> void :
	if boss == null:
		return
	if is_instance_valid(boss) and boss.get("dead") != true:
		return
	boss = null
	var run: Dictionary = game.run
	run["catacombs"] = C.on_boss_killed(run.get("catacombs", {}), int(run.get("day", 1)))
	open_shortcut()
	if game.get("ui") != null and game.ui.has_method("flash_banner"):
		game.ui.flash_banner("The Sanctum guardian falls. A way back to the surface opens")




func open_shortcut() -> void :
	if shortcut_open:
		return
	shortcut_open = true
	if shortcut != null and is_instance_valid(shortcut) and shortcut.has_method("open"):
		shortcut.open()
	elif temple != null and shortcut_fallback == null:
		shortcut_fallback = Node3D.new()
		shortcut_fallback.name = "SanctumShortcutFallback"
		shortcut_fallback.position = temple.transform * Vector3(2.5, C.LEVEL_Y[3], -2.5)
		shortcut_fallback.add_to_group("sanctum_shortcut_fallback")
		var glow: = OmniLight3D.new()
		glow.light_color = Color(0.55, 0.9, 1.0)
		glow.light_energy = 2.0
		glow.omni_range = 3.0
		glow.shadow_enabled = false
		glow.position.y = 1.0
		shortcut_fallback.add_child(glow)
		add_child(shortcut_fallback)
	stats["shortcut_open"] = true



func shortcut_exit() -> Vector3:
	if temple == null:
		return Vector3.ZERO
	if exit_spot != null:
		return exit_spot
	return temple.transform * Vector3(0, 0, Z.TEMPLE_HALF + 2.0)



func _tick_fallback_lift(g: Node) -> void :
	if shortcut_fallback == null or g == null or g.player == null:
		return
	var p: Vector3 = g.player.position
	var f: = shortcut_fallback.position
	if Vector2(p.x - f.x, p.z - f.z).length() < 1.3 and absf(p.y - f.y) < C.LEVEL_BAND:
		g.player.position = shortcut_exit()
		if "fall_speed" in g.player:
			g.player.set("fall_speed", 0.0)





func hazmat_bonus(m: Node3D, finds: Array, day: int) -> Array:
	if m == null or str(m.get("tier")) in ["drop", "boss", "pile"] or m.get_script() == CATACOMB_LOOT:
		return finds
	for f in finds:
		if str(f.get("item", "")) == N.HAZMAT:
			return finds
	var spots: Array = heli_spots.duplicate()
	if m.is_inside_tree():
		for g in m.get_tree().get_nodes_in_group("dead_soldier_gear"):
			if g is Node3D:
				spots.append((g as Node3D).global_position)
	var chance: = N.hazmat_chance(m.position, spots)
	if N.hazmat_roll(LootTable.key(m.position), day, chance):
		var out: = finds.duplicate()
		out.append(LootTable.find(N.HAZMAT, 1, "rare"))
		return out
	return finds



func pack_state() -> Dictionary:
	return {"shortcut": shortcut_open}


func apply_state(state: Dictionary) -> void :
	if bool(state.get("shortcut", false)):
		open_shortcut()



static func _subtract(r: Rect2, h: Rect2) -> Array[Rect2]:
	var c: = r.intersection(h)
	if not c.has_area():
		return [r]
	var out: Array[Rect2] = []
	for piece in [Rect2(r.position, Vector2(r.size.x, c.position.y - r.position.y)), 
			Rect2(Vector2(r.position.x, c.end.y), Vector2(r.size.x, r.end.y - c.end.y)), 
			Rect2(Vector2(r.position.x, c.position.y), Vector2(c.position.x - r.position.x, c.size.y)), 
			Rect2(Vector2(c.end.x, c.position.y), Vector2(r.end.x - c.end.x, c.size.y))]:
		if piece.size.x > 0.0001 and piece.size.y > 0.0001:
			out.append(piece)
	return out
