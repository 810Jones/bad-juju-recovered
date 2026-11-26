class_name MapTemple
extends Node3D







const LEVEL_Y: Array[float] = [0.02, -4.0, -8.0, -12.0]
const LIGHT: Array[float] = [1.0, 0.55, 0.32, 0.16]
const TORCH: Array[float] = [0.0, 1.4, 0.8, 0.4]
const HALF: = 8.0
const ROOM: = 6.0
const WALL: = 0.5
const SLAB: = 0.4
const STRIP_A: = Rect2(-4.0, 3.5, 8.0, 2.5)
const STRIP_B: = Rect2(-4.0, -6.0, 8.0, 2.5)
const SHAFT_X0: = 6.5
const SHAFT_X1: = 10.6
const SHAFT_Z: = 6.8
const LANE1: = 7.3
const LANE2: = 9.2
const SHAFT_HOLE: = Rect2(6.5, -1.0, 1.6, 6.0)
const NEAR_END: = 120.0
const CHAMBER_END: = 45.0

var levels: Array[Node3D] = []
var _rng: = RandomNumberGenerator.new()


func _init() -> void :
	_rng.seed = 4417
	set_meta("piece", "temple")
	_build_surface()
	for k in range(1, LEVEL_Y.size()):
		_build_chamber(k)
	_build_far_proxy()


func level_count() -> int:
	return levels.size()


func _new_level(k: int) -> Node3D:
	var lv: = Node3D.new()
	lv.name = "Level%d" % k
	lv.set_meta("level", k)
	lv.set_meta("floor_y", LEVEL_Y[k])
	lv.set_meta("light_level", LIGHT[k])
	add_child(lv)
	levels.append(lv)
	if k > 0:
		var zone: = Area3D.new()
		zone.name = "LightZone"
		zone.collision_layer = 0
		zone.collision_mask = 4
		zone.monitorable = false
		zone.set_meta("ambient_scale", LIGHT[k])
		zone.add_to_group("map_light_zone")
		var cs: = CollisionShape3D.new()
		var bs: = BoxShape3D.new()
		bs.size = Vector3(ROOM * 2.0, 3.6, ROOM * 2.0)
		cs.shape = bs
		cs.position = Vector3(0, LEVEL_Y[k] + 1.8, 0)
		zone.add_child(cs)
		lv.add_child(zone)
	return lv


func _stair_strip(k_from: int) -> Rect2:
	return STRIP_A if k_from % 2 == 0 else STRIP_B



func _stair_ends(k_from: int) -> Array[Vector3]:
	var strip: = _stair_strip(k_from)
	var zc: float = strip.position.y + strip.size.y * 0.5
	var top_x: float = 4.0 if k_from % 2 == 0 else -4.0
	return [Vector3(top_x, LEVEL_Y[k_from], zc), Vector3( - top_x, LEVEL_Y[k_from + 1], zc)]



func _hole_rails(b: TempleKit.Batch, sb: StaticBody3D, k_from: int) -> void :
	var strip: = _stair_strip(k_from)
	var y: float = LEVEL_Y[k_from]
	var inner_z: float = strip.position.y - 0.15 if k_from % 2 == 0 else strip.end.y + 0.15
	TempleKit.solid(b, sb, Vector3(0, y + 0.35, inner_z), Vector3(8.0, 0.7, 0.3))
	var low_x: float = -4.15 if k_from % 2 == 0 else 4.15
	var zc: float = strip.position.y + strip.size.y * 0.5
	TempleKit.solid(b, sb, Vector3(low_x, y + 0.35, zc), Vector3(0.3, 0.7, strip.size.y))


func _build_surface() -> void :
	var lv: = _new_level(0)
	var sb: = TempleKit.body(lv)
	var stone: = TempleKit.Batch.new()
	var floor_b: = TempleKit.Batch.new()
	var moss: = TempleKit.Batch.new()
	var y0: float = LEVEL_Y[0]

	TempleKit.slab(floor_b, sb, - HALF, SHAFT_X0, - HALF, HALF, y0 - SLAB, y0, STRIP_A)

	TempleKit.slab(floor_b, sb, SHAFT_X0, SHAFT_X1, - SHAFT_Z, SHAFT_Z, y0 - SLAB, y0, SHAFT_HOLE)
	TempleKit.slab(floor_b, sb, SHAFT_X0, HALF, - HALF, - SHAFT_Z, y0 - SLAB, y0)
	TempleKit.slab(floor_b, sb, SHAFT_X0, HALF, SHAFT_Z, HALF, y0 - SLAB, y0)
	var hz0: float = SHAFT_HOLE.position.y
	var hz1: float = SHAFT_HOLE.end.y
	TempleKit.solid(floor_b, sb, Vector3(SHAFT_X0 - 0.15, y0 + 0.3, (hz0 + hz1) * 0.5), Vector3(0.3, 0.6, hz1 - hz0))
	TempleKit.solid(floor_b, sb, Vector3(SHAFT_HOLE.end.x + 0.15, y0 + 0.3, (hz0 + hz1) * 0.5), Vector3(0.3, 0.6, hz1 - hz0))
	TempleKit.solid(floor_b, sb, Vector3((SHAFT_X0 + SHAFT_HOLE.end.x) * 0.5, y0 + 0.3, hz0 - 0.15), Vector3(SHAFT_HOLE.size.x + 0.6, 0.6, 0.3))

	var walls: Array = [
		[-8.0, -3.0, -8.0, -7.2, 3.2], [-3.0, 3.0, -8.0, -7.2, 4.0], [3.0, 8.0, -8.0, -7.2, 2.4], 
		[-8.0, -7.2, -7.2, -1.0, 2.8], [-8.0, -7.2, 2.0, 5.0, 1.2], 
		[7.2, 8.0, -7.2, -4.0, 3.0], 
		[-8.0, -5.0, 7.2, 8.0, 2.0], [5.0, 8.0, 7.2, 8.0, 1.4], 
	]
	for w in walls:
		var x0: float = w[0]
		var x1: float = w[1]
		var z0: float = w[2]
		var z1: float = w[3]
		var hgt: float = w[4]
		var c: = Vector3((x0 + x1) * 0.5, y0 + hgt * 0.5, (z0 + z1) * 0.5)
		TempleKit.solid(stone, sb, c, Vector3(x1 - x0, hgt, z1 - z0))
		moss.box(Vector3(c.x, y0 + hgt + 0.05, c.z), Vector3(x1 - x0 + 0.1, 0.1, z1 - z0 + 0.1))

		if x1 - x0 > z1 - z0:
			TempleKit.vines(moss, _rng, Vector3(x0, 0, z0), Vector3(x1, 0, z0), y0 + hgt, hgt * 0.9, Vector3(0, 0, -1), int((x1 - x0) * 2.5))
			TempleKit.vines(moss, _rng, Vector3(x0, 0, z1), Vector3(x1, 0, z1), y0 + hgt, hgt * 0.9, Vector3(0, 0, 1), int((x1 - x0) * 2.5))
		else:
			TempleKit.vines(moss, _rng, Vector3(x0, 0, z0), Vector3(x0, 0, z1), y0 + hgt, hgt * 0.9, Vector3(-1, 0, 0), int((z1 - z0) * 2.5))
			TempleKit.vines(moss, _rng, Vector3(x1, 0, z0), Vector3(x1, 0, z1), y0 + hgt, hgt * 0.9, Vector3(1, 0, 0), int((z1 - z0) * 2.5))

	var tiers: Array = [[Vector3(0, y0 + 0.6, -5.0), Vector3(9.0, 1.2, 4.0)], [Vector3(0, y0 + 1.8, -5.4), Vector3(6.5, 1.2, 3.0)], 
		[Vector3(0, y0 + 3.1, -5.6), Vector3(3.5, 1.4, 2.0)]]
	for t in tiers:
		var tc: Vector3 = t[0]
		var ts: Vector3 = t[1]
		TempleKit.solid(stone, sb, tc, ts)
		moss.box(tc + Vector3(0, ts.y * 0.5 + 0.04, 0.2), Vector3(ts.x * 0.7, 0.08, ts.z * 0.6))
		TempleKit.vines(moss, _rng, tc + Vector3( - ts.x * 0.5, 0, ts.z * 0.5), tc + Vector3(ts.x * 0.5, 0, ts.z * 0.5), tc.y + ts.y * 0.5, ts.y, Vector3(0, 0, 1), 7)

	TempleKit.solid(stone, sb, Vector3(0, y0 + 0.2, -2.75), Vector3(3.0, 0.4, 0.5))
	TempleKit.solid(stone, sb, Vector3(0, y0 + 0.6, -3.1), Vector3(3.0, 0.4, 0.3))

	var pillars: Array = [[-5.5, -2.0, 4.2], [5.5, -2.0, 1.6], [-5.5, 1.5, 2.3], [5.5, 1.5, 4.2], [-2.6, 1.0, 3.6], [2.6, 1.0, 1.1]]
	for p in pillars:
		var px: float = p[0]
		var pz: float = p[1]
		var ph: float = p[2]
		TempleKit.solid(stone, sb, Vector3(px, y0 + ph * 0.5, pz), Vector3(0.9, ph, 0.9))
		if ph > 3.0:
			stone.box(Vector3(px, y0 + ph + 0.15, pz), Vector3(1.25, 0.3, 1.25))
		for f in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
			var fv: Vector3 = f
			var sidev: = Vector3(fv.z, 0, fv.x) * 0.45
			TempleKit.vines(moss, _rng, Vector3(px, 0, pz) + fv * 0.45 - sidev, Vector3(px, 0, pz) + fv * 0.45 + sidev, y0 + ph, ph * 0.8, fv, 4)

	TempleKit.solid(stone, sb, Vector3(-1.0, y0 + 0.45, -0.8), Vector3(3.2, 0.9, 0.9), Basis(Vector3.UP, deg_to_rad(28.0)))

	TempleKit.solid(stone, sb, Vector3(5.0, y0 + 1.5, 3.05), Vector3(0.6, 3.0, 0.6))
	TempleKit.solid(stone, sb, Vector3(5.0, y0 + 1.5, 6.45), Vector3(0.6, 3.0, 0.6))
	stone.box(Vector3(5.0, y0 + 3.3, 4.75), Vector3(0.8, 0.6, 4.2))
	TempleKit.vines(moss, _rng, Vector3(5.4, 0, 2.9), Vector3(5.4, 0, 6.6), y0 + 3.0, 1.6, Vector3(1, 0, 0), 9)
	_hole_rails(stone, sb, 0)

	for i in 22:
		var mp: = Vector3(_rng.randf_range(-7.0, 7.0), y0 + 0.015, _rng.randf_range(-7.0, 7.0))
		if STRIP_A.grow(0.3).has_point(Vector2(mp.x, mp.z)) or SHAFT_HOLE.grow(0.4).has_point(Vector2(mp.x, mp.z)):
			continue
		moss.box(mp, Vector3(_rng.randf_range(0.8, 2.4), 0.03, _rng.randf_range(0.8, 2.4)), Basis(Vector3.UP, _rng.randf() * TAU))
	TempleKit.instance(lv, "Stone", stone, TempleKit.mat("mossy_rock", LIGHT[0]), 0.0, NEAR_END)
	TempleKit.instance(lv, "Floor", floor_b, TempleKit.mat("concrete_muddy", 0.55, Color(0.9, 0.95, 0.85)), 0.0, NEAR_END)
	var vines_mi: = TempleKit.instance(lv, "Vines", moss, TempleKit.mat("moss", LIGHT[0], Color(0.3, 0.55, 0.2)), 0.0, 60.0)
	vines_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mk: = Node3D.new()
	mk.name = "Markers"
	lv.add_child(mk)
	TempleKit.marker(mk, "Entry", Vector3(5.7, y0, 4.75), "entry", 0, "temple")
	TempleKit.marker(mk, "LootWestWall", Vector3(-6.5, y0, -3.0), "loot", 0, "temple", "common")
	TempleKit.marker(mk, "LootShrineTier", Vector3(3.2, y0 + 1.2, -4.2), "loot", 0, "temple", "common")
	TempleKit.marker(mk, "SpawnSouthGate", Vector3(0.0, y0, 7.0), "spawn", 0, "temple")
	TempleKit.marker(mk, "SpawnWestGap", Vector3(-6.4, y0, 0.5), "spawn", 0, "temple")




func _build_chamber(k: int) -> void :
	var lv: = _new_level(k)
	var sb: = TempleKit.body(lv)
	var shell: = TempleKit.Batch.new()
	var flame: = TempleKit.Batch.new()
	var dress: = TempleKit.Batch.new()
	var y: float = LEVEL_Y[k]
	var ceil_y: float = LEVEL_Y[k - 1] - SLAB
	var hgt: float = ceil_y - y
	var o: float = ROOM + WALL
	var mk: = Node3D.new()
	mk.name = "Markers"
	lv.add_child(mk)

	var hole: = Rect2()
	if k < LEVEL_Y.size() - 1:
		hole = _stair_strip(k)
	TempleKit.slab(shell, sb, - o, o, - o, o, y - SLAB, y, hole)

	var wy: float = y + hgt * 0.5
	TempleKit.solid(shell, sb, Vector3( - ROOM - WALL * 0.5, wy, 0), Vector3(WALL, hgt, o * 2.0))
	if k == LEVEL_Y.size() - 1:
		TempleKit.solid(shell, sb, Vector3(ROOM + WALL * 0.5, wy, -6.4), Vector3(WALL, hgt, 0.2))
		TempleKit.solid(shell, sb, Vector3(ROOM + WALL * 0.5, wy, 0.85), Vector3(WALL, hgt, 11.3))
		TempleKit.solid(shell, sb, Vector3(ROOM + WALL * 0.5, y + 2.4 + (hgt - 2.4) * 0.5, -5.55), Vector3(WALL, hgt - 2.4, 1.5))
	else:
		TempleKit.solid(shell, sb, Vector3(ROOM + WALL * 0.5, wy, 0), Vector3(WALL, hgt, o * 2.0))
	TempleKit.solid(shell, sb, Vector3(0, wy, - ROOM - WALL * 0.5), Vector3(ROOM * 2.0, hgt, WALL))
	TempleKit.solid(shell, sb, Vector3(0, wy, ROOM + WALL * 0.5), Vector3(ROOM * 2.0, hgt, WALL))
	if k == 3:
		for cx in [-2.5, 2.5]:
			TempleKit.solid(shell, sb, Vector3(float(cx), wy, 0.0), Vector3(0.8, hgt, 0.8))
	for pz in [-2.0, 2.0]:
		shell.box(Vector3( - ROOM + 0.15, wy, float(pz)), Vector3(0.3, hgt, 0.6))

	var ends: = _stair_ends(k - 1)
	TempleKit.stair(shell, sb, ends[0], ends[1], 2.4, 16, true)
	TempleKit.stair_info(_stairs_node(), "Stair%d_%d" % [k - 1, k], k - 1, k, ends[0], ends[1])
	if k < LEVEL_Y.size() - 1:
		_hole_rails(shell, sb, k)
	var spawns: Array[Vector3] = []
	var loot: Array = []
	if k == 1:
		_tunnels(shell, dress, sb, y, ceil_y)
		spawns = [Vector3(0.0, y, 2.4), Vector3(-0.8, y, -2.2)]
		loot = [[Vector3(5.0, y, 2.4), "common"], [Vector3(-5.0, y, -2.6), "common"]]
	elif k == 2:
		_bone_maze(shell, dress, sb, mk, y, ceil_y)
		spawns = [Vector3(-3.15, y, 0.0), Vector3(1.45, y, -0.8)]
		loot = [[Vector3(-5.2, y, 2.4), "common"], [Vector3(5.0, y, -2.6), "rare"]]
	else:
		loot = _sanctum(lv, shell, sb, mk, y)
		spawns = [Vector3(0.0, y, 3.0), Vector3(-4.5, y, -2.0)]
	if k != 2:
		var sd: float = 1.0
		TempleKit.solid(shell, sb, Vector3(5.2 * sd, y + 0.4, -0.6), Vector3(0.8, 0.8, 0.8), Basis(Vector3.UP, 0.3 * k))
		TempleKit.solid(shell, sb, Vector3(5.1 * sd, y + 0.3, 0.9), Vector3(0.9, 0.6, 0.6), Basis(Vector3.UP, -0.2 * k))

	for i in 4:
		var rp: = Vector3(_rng.randf_range(4.2, 5.6) * (1.0 if i % 2 == 0 else -1.0), y + 0.12, _rng.randf_range(-2.8, 2.8))
		shell.box(rp, Vector3(_rng.randf_range(0.3, 0.6), _rng.randf_range(0.15, 0.3), _rng.randf_range(0.3, 0.6)), Basis(Vector3.UP, _rng.randf() * TAU))

	var tz: float = -1.0
	var tx: float = - ROOM + 0.25
	shell.box(Vector3(tx + 0.1, y + 2.0, tz), Vector3(0.25, 0.08, 0.08))
	shell.box(Vector3(tx + 0.25, y + 2.1, tz), Vector3(0.12, 0.25, 0.12))
	flame.box(Vector3(tx + 0.25, y + 2.32, tz), Vector3(0.14, 0.22, 0.14))
	var light: = OmniLight3D.new()
	light.name = "Torch"
	light.position = Vector3(tx + 0.5, y + 2.3, tz)
	light.light_color = Color(1.0, 0.62, 0.32)
	light.light_energy = TORCH[k]
	light.omni_range = 9.0
	light.shadow_enabled = false
	light.distance_fade_enabled = true
	light.distance_fade_begin = 30.0
	light.distance_fade_length = 8.0
	lv.add_child(light)
	var b: float = LIGHT[k]

	var shell_mi: = TempleKit.instance(lv, "Shell", shell, TempleKit.mat("mossy_rock", b, Color(0.85, 0.85, 0.8)), 0.0, CHAMBER_END)
	if k > 1:
		shell_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var flame_mi: = TempleKit.instance(lv, "Flame", flame, TempleKit.glow(Color(1.0, 0.55, 0.2), 3.0 * b + 0.5), 0.0, CHAMBER_END)
	flame_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not dress.is_empty():
		var dname: = "Roots" if k == 1 else "Bones"
		var dmat: StandardMaterial3D = TempleKit.mat("mossy_bark", b * 1.3, Color(0.75, 0.6, 0.45)) if k == 1 else TempleKit.mat("concrete", b * 1.6, Color(0.95, 0.9, 0.75))
		var dmi: = TempleKit.instance(lv, dname, dress, dmat, 0.0, 30.0)
		dmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dmi.add_to_group("catacomb_roots" if k == 1 else "catacomb_bones")
	for i in loot.size():
		var spot: Array = loot[i]
		var lm: = TempleKit.marker(mk, "Loot%d" % i, spot[0], "loot", k, "temple", spot[1])
		lm.add_to_group("catacomb_loot_spot")
	for i in spawns.size():
		TempleKit.marker(mk, "Spawn%d" % i, spawns[i], "spawn", k, "temple")




func _tunnels(shell: TempleKit.Batch, roots: TempleKit.Batch, sb: StaticBody3D, y: float, ceil_y: float) -> void :
	var h: float = ceil_y - y
	var segs: Array = [
		[Vector3(-3.3, 0, -1.95), Vector3(0.6, 0, 2.5)], [Vector3(-3.3, 0, 1.95), Vector3(0.6, 0, 2.5)], 
		[Vector3(1.0, 0, 1.3), Vector3(3.2, 0, 0.6)], [Vector3(4.9, 0, 1.3), Vector3(1.8, 0, 0.6)], 
		[Vector3(0.3, 0, -1.3), Vector3(5.4, 0, 0.6)], 
	]
	for sg in segs:
		var c: Vector3 = sg[0]
		var sz: Vector3 = sg[1]
		TempleKit.solid(shell, sb, Vector3(c.x, y + h * 0.5, c.z), Vector3(sz.x, h, sz.z))

	for rz in [-2.6, 0.0, 2.6]:
		shell.box(Vector3(-4.8, ceil_y - 0.2, float(rz)), Vector3(2.4, 0.4, 0.4))
	for x in [-1.5, 0.5, 4.0]:
		shell.box(Vector3(float(x), ceil_y - 0.2, 0.0), Vector3(0.4, 0.4, 2.0))

	for i in 46:
		var p: = Vector3(_rng.randf_range(-5.8, 5.8), 0, _rng.randf_range(-3.2, 3.2))
		var ln: float = _rng.randf_range(0.4, 1.5)
		var tilt: = Basis(Vector3(_rng.randf_range(-1, 1), 0, _rng.randf_range(-1, 1)).normalized(), _rng.randf_range(0.0, 0.35))
		roots.box(Vector3(p.x, ceil_y - ln * 0.5, p.z), Vector3(0.07, ln, 0.07), tilt)
	for i in 18:
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var wz: float = _rng.randf_range(-3.0, 3.0)
		roots.box(Vector3(side * (ROOM - 0.05), y + h * 0.55, wz), Vector3(0.08, h * 0.9, 0.1), Basis(Vector3.RIGHT, _rng.randf_range(-0.4, 0.4)))
	for i in 10:
		roots.box(Vector3(_rng.randf_range(-5.5, 5.5), y + 0.04, _rng.randf_range(-3.0, 3.0)), Vector3(_rng.randf_range(0.6, 1.8), 0.08, 0.1), Basis(Vector3.UP, _rng.randf() * TAU))




func _bone_maze(shell: TempleKit.Batch, bones: TempleKit.Batch, sb: StaticBody3D, mk: Node3D, y: float, ceil_y: float) -> void :
	var walls: Array = [
		[-4.3, -3.5, 2.0, [-2.0, 0.6], 1.0], [-2.0, -2.0, 3.2, [-0.8, 1.8], -1.0], 
		[0.3, -3.5, 2.0, [-2.2, 0.4], 1.0], [2.6, -2.0, 3.2, [-0.6, 2.0], -1.0], 
	]
	var n: = 0
	for w in walls:
		var xc: float = w[0]
		var z0: float = w[1]
		var z1: float = w[2]
		var niches: Array = w[3]
		var side: float = w[4]
		n = _niche_wall(shell, bones, sb, mk, y, ceil_y, xc, z0, z1, niches, side, n)


func _niche_wall(shell: TempleKit.Batch, bones: TempleKit.Batch, sb: StaticBody3D, mk: Node3D, y: float, ceil_y: float, 
		xc: float, z0: float, z1: float, niches: Array, side: float, n: int) -> int:
	var h: float = ceil_y - y
	var t: = 1.0
	var cursor: float = z0
	for nzv in niches:
		var nz: float = nzv
		_bone_wall_seg(shell, bones, sb, y, h, xc, t, cursor, nz - 0.45)

		TempleKit.solid(shell, sb, Vector3(xc - side * (t * 0.5 - 0.1), y + h * 0.5, nz), Vector3(0.2, h, 0.9))
		TempleKit.solid(shell, sb, Vector3(xc, y + 1.5 + (h - 1.5) * 0.5, nz), Vector3(t, h - 1.5, 0.9))
		var nc: = Vector3(xc + side * 0.1, y, nz)
		bones.box(nc + Vector3( - side * 0.2, 0.1, 0.15), Vector3(0.18, 0.18, 0.18))
		bones.box(nc + Vector3(0, 0.04, -0.1), Vector3(0.5, 0.07, 0.07), Basis(Vector3.UP, 0.6))
		var m: = TempleKit.marker(mk, "Niche%d" % n, nc, "niche", 2, "temple")
		m.add_to_group("catacomb_niche_spawn")
		m.set_meta("niche_out", Vector3(side, 0, 0))
		n += 1
		cursor = nz + 0.45
	_bone_wall_seg(shell, bones, sb, y, h, xc, t, cursor, z1)
	return n


func _bone_wall_seg(shell: TempleKit.Batch, bones: TempleKit.Batch, sb: StaticBody3D, y: float, h: float, xc: float, t: float, za: float, zb: float) -> void :
	if zb - za < 0.05:
		return
	TempleKit.solid(shell, sb, Vector3(xc, y + h * 0.5, (za + zb) * 0.5), Vector3(t, h, zb - za))

	for f in [-1.0, 1.0]:
		var fx: float = xc + float(f) * (t * 0.5 + 0.03)
		var rows: = [0.25, 0.55, 0.85, 1.4]
		for ry in rows:
			bones.box(Vector3(fx, y + float(ry), (za + zb) * 0.5), Vector3(0.08, 0.09, zb - za - 0.05))
		var cnt: int = int((zb - za) / 0.3)
		for i in cnt:
			bones.box(Vector3(fx + float(f) * 0.04, y + 1.12, za + 0.15 + i * 0.3), Vector3(0.16, 0.17, 0.17))




func _sanctum(lv: Node3D, shell: TempleKit.Batch, sb: StaticBody3D, mk: Node3D, y: float) -> Array:
	TempleKit.solid(shell, sb, Vector3(0, y + 0.2, -1.4), Vector3(3.2, 0.4, 3.6))
	TempleKit.solid(shell, sb, Vector3(0, y + 0.9, -1.4), Vector3(1.3, 1.0, 2.4))
	shell.box(Vector3(0, y + 1.46, -1.4), Vector3(1.45, 0.12, 2.55))
	var water: = MeshInstance3D.new()
	water.name = "Water"
	var pm: = PlaneMesh.new()
	pm.size = Vector2(12.0, 9.4)
	water.mesh = pm
	water.position = Vector3(0, y + 0.25, -1.3)
	var wm: = StandardMaterial3D.new()
	wm.albedo_color = Color(0.05, 0.11, 0.1)
	wm.roughness = 0.55
	wm.metallic_specular = 0.25
	water.material_override = wm
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	water.visibility_range_end = CHAMBER_END
	water.set_meta("water_depth", 0.25)
	water.add_to_group("water")
	lv.add_child(water)
	var boss: = TempleKit.marker(mk, "BossSpot", Vector3(0, y, 1.6), "boss", 3, "temple")
	boss.add_to_group("sanctum_boss_spot")
	var rare: = TempleKit.marker(mk, "SanctumLoot", Vector3(0, y + 1.52, -1.4), "loot", 3, "temple", "rare")
	rare.add_to_group("sanctum_loot_spot")
	rare.add_to_group("catacomb_loot_spot")
	_shortcut_shaft(lv, shell, sb, mk, y)
	return [[Vector3(5.2, y, 2.4), "common"], [Vector3(-5.0, y, -2.6), "common"]]




func _shortcut_shaft(lv: Node3D, shell: TempleKit.Batch, sb: StaticBody3D, mk: Node3D, y: float) -> void :
	var top_y: float = LEVEL_Y[0]
	var inner: = SHAFT_Z - 0.4
	TempleKit.slab(shell, sb, SHAFT_X0, SHAFT_X1, - SHAFT_Z, SHAFT_Z, y - SLAB, y)
	var wy0: float = y
	var wy1: float = top_y - SLAB
	TempleKit.solid(shell, sb, Vector3(SHAFT_X1 - 0.2, (wy0 + wy1) * 0.5, 0), Vector3(0.4, wy1 - wy0, SHAFT_Z * 2.0))
	TempleKit.solid(shell, sb, Vector3((SHAFT_X0 + SHAFT_X1) * 0.5, (wy0 + wy1) * 0.5, - SHAFT_Z + 0.2), Vector3(SHAFT_X1 - SHAFT_X0, wy1 - wy0, 0.4))
	TempleKit.solid(shell, sb, Vector3((SHAFT_X0 + SHAFT_X1) * 0.5, (wy0 + wy1) * 0.5, SHAFT_Z - 0.2), Vector3(SHAFT_X1 - SHAFT_X0, wy1 - wy0, 0.4))
	TempleKit.solid(shell, sb, Vector3(8.15, (wy0 + wy1) * 0.5, 0), Vector3(0.1, wy1 - wy0, 10.0))
	var lx1: float = SHAFT_X1 - 0.4
	TempleKit.slab(shell, sb, SHAFT_X0, lx1, 5.0, inner, -8.15, -8.0)
	TempleKit.slab(shell, sb, SHAFT_X0, lx1, - inner, -5.0, -4.15, -4.0)
	var node: = Node3D.new()
	node.name = "ShortcutStairs"
	lv.add_child(node)
	var flights: Array = [
		[Vector3(LANE1, -8.0, 5.0), Vector3(LANE1, y, -5.0), 1.4], 
		[Vector3(LANE2, -4.0, -5.0), Vector3(LANE2, -8.0, 5.0), 1.6], 
		[Vector3(LANE1, top_y, 5.0), Vector3(LANE1, -4.0, -5.0), 1.4], 
	]
	for i in flights.size():
		var f: Array = flights[i]
		TempleKit.stair(shell, sb, f[0], f[1], f[2], 20, false)
		TempleKit.stair_info(node, "ShortcutFlight%d" % (i + 1), 3, 0, f[0], f[1]).remove_from_group("map_stairs")

	var door: = TempleShortcut.new()
	door.name = "SanctumShortcut"
	door.collision_layer = 1
	door.collision_mask = 0
	door.position = Vector3(ROOM + WALL * 0.5, y + 1.2, -5.55)
	door.add_to_group("sanctum_shortcut")
	var cs: = CollisionShape3D.new()
	var bs: = BoxShape3D.new()
	bs.size = Vector3(WALL, 2.4, 1.5)
	cs.shape = bs
	door.add_child(cs)
	var db: = TempleKit.Batch.new()
	db.box(Vector3.ZERO, Vector3(WALL * 0.9, 2.4, 1.5))
	for by in [-0.8, 0.0, 0.8]:
		db.box(Vector3( - WALL * 0.48, float(by), 0), Vector3(0.06, 0.12, 1.55))
	db.box(Vector3(-0.45, -1.0, 0.2), Vector3(0.5, 0.4, 0.6), Basis(Vector3.UP, 0.5))
	db.box(Vector3(-0.4, -0.95, -0.4), Vector3(0.4, 0.5, 0.4), Basis(Vector3.UP, -0.3))
	var dmi: = TempleKit.instance(door, "DoorMesh", db, TempleKit.mat("wood_planks_007", 0.55), 0.0, CHAMBER_END)
	dmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lv.add_child(door)
	var m: = TempleKit.marker(mk, "ShortcutExit", Vector3(6.0, top_y, 5.7), "shortcut_exit", 0, "temple")
	m.add_to_group("sanctum_shortcut_exit")


func _stairs_node() -> Node3D:
	var n: Node3D = get_node_or_null("Stairs")
	if n == null:
		n = Node3D.new()
		n.name = "Stairs"
		add_child(n)
	return n



func _build_far_proxy() -> void :
	var b: = TempleKit.Batch.new()
	var y0: float = LEVEL_Y[0]
	b.box(Vector3(0, y0 + 1.6, -7.6), Vector3(16, 3.2, 0.8))
	b.box(Vector3(-7.6, y0 + 1.4, -2.5), Vector3(0.8, 2.8, 10))
	b.box(Vector3(7.6, y0 + 1.2, -3.0), Vector3(0.8, 2.4, 8))
	b.box(Vector3(0, y0 + 1.2, -5.0), Vector3(9, 2.4, 4))
	b.box(Vector3(0, y0 + 3.1, -5.6), Vector3(3.5, 1.4, 2))
	var mi: = TempleKit.instance(self, "FarProxy", b, TempleKit.mat("mossy_rock", 1.0, Color(0.7, 0.8, 0.65)), NEAR_END, 400.0)
	mi.visibility_range_begin_margin = 8.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
