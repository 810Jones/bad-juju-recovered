class_name MapTowerStation
extends Node3D







const DECK_Y: = 9.0
const NEAR_END: = 140.0

var levels: Array[Node3D] = []


func _init() -> void :
	set_meta("piece", "tower_station")
	var ground: = _level(0, 0.02, 1.0)
	var deck: = _level(1, DECK_Y, 1.0)
	var sb0: = TempleKit.body(ground)
	var sb1: = TempleKit.body(deck)
	var metal: = TempleKit.Batch.new()
	var wood: = TempleKit.Batch.new()
	var concrete: = TempleKit.Batch.new()
	var glow: = TempleKit.Batch.new()

	TempleKit.slab(concrete, sb0, -3.5, 6.0, -4.3, 4.3, -0.3, 0.02)

	for lx in [-2.0, 2.0]:
		for lz in [-2.0, 2.0]:
			TempleKit.solid(metal, sb0, Vector3(float(lx), DECK_Y * 0.5 - 0.1, float(lz)), Vector3(0.35, DECK_Y - 0.2, 0.35))
	for tier in 2:
		var ya: float = 0.3 + tier * 4.3
		var yb: float = ya + 4.2
		var ang: float = atan2(yb - ya, 4.0)
		var diag: float = Vector2(4.0, yb - ya).length()
		var ym: float = (ya + yb) * 0.5
		for face in [Vector3(0, 0, -2.0), Vector3(0, 0, 2.0)]:
			var fz: Vector3 = face
			metal.box(fz + Vector3(0, ym, 0), Vector3(diag, 0.12, 0.08), Basis(Vector3.BACK, ang))
			metal.box(fz + Vector3(0, ym, 0), Vector3(diag, 0.12, 0.08), Basis(Vector3.BACK, - ang))
		for face in [Vector3(-2.0, 0, 0), Vector3(2.0, 0, 0)]:
			var fx: Vector3 = face
			metal.box(fx + Vector3(0, ym, 0), Vector3(0.08, 0.12, diag), Basis(Vector3.RIGHT, ang))
			metal.box(fx + Vector3(0, ym, 0), Vector3(0.08, 0.12, diag), Basis(Vector3.RIGHT, - ang))

	var stairs: = Node3D.new()
	stairs.name = "Stairs"
	add_child(stairs)
	var flights: Array = [
		[Vector3(3.4, 3.0, 2.5), Vector3(3.4, 0.02, -2.5)], 
		[Vector3(4.8, 6.0, -2.5), Vector3(4.8, 3.0, 2.5)], 
		[Vector3(3.4, DECK_Y, 2.5), Vector3(3.4, 6.0, -2.5)], 
	]
	for i in flights.size():
		var f: Array = flights[i]
		var top: Vector3 = f[0]
		var bot: Vector3 = f[1]
		TempleKit.stair(wood, sb0, top, bot, 1.2, 14, false)
		TempleKit.stair_info(stairs, "Flight%d" % (i + 1), 0, 1, top, bot).set_meta("flight", i + 1)

	var landings: Array = [[2.8, 5.4, 2.5, 3.7, 3.0], [2.8, 5.4, -3.7, -2.5, 6.0], [2.6, 4.0, 2.5, 3.7, DECK_Y]]
	for l in landings:
		var x0: float = l[0]
		var x1: float = l[1]
		var z0: float = l[2]
		var z1: float = l[3]
		var ly: float = l[4]
		TempleKit.slab(wood, sb0, x0, x1, z0, z1, ly - 0.15, ly)
		var zo: float = z1 if z1 > 0.0 else z0
		TempleKit.solid(wood, sb0, Vector3((x0 + x1) * 0.5, ly + 0.55, zo), Vector3(x1 - x0, 0.08, 0.08))
		TempleKit.solid(wood, sb0, Vector3(x1, ly + 0.55, (z0 + z1) * 0.5), Vector3(0.08, 0.08, z1 - z0))
		for px in [x0 + 0.1, x1 - 0.1]:
			metal.box(Vector3(float(px), ly * 0.5, zo), Vector3(0.14, ly, 0.14))

	metal.box(Vector3(5.4, 4.5 + 0.9, 0), Vector3(0.06, 0.06, 5.4), Basis(Vector3.RIGHT, atan2(3.0, 5.0)))

	TempleKit.slab(wood, sb1, -2.6, 2.6, -2.6, 3.7, DECK_Y - 0.2, DECK_Y)
	var ry: float = DECK_Y + 0.55
	var rails: Array = [[Vector3(-2.6, ry, 0.55), Vector3(0.08, 1.1, 6.3)], [Vector3(0, ry, -2.6), Vector3(5.2, 1.1, 0.08)], 
		[Vector3(0, ry, 3.7), Vector3(5.2, 1.1, 0.08)], [Vector3(2.6, ry, -0.05), Vector3(0.08, 1.1, 5.1)]]
	for r in rails:
		var rc: Vector3 = r[0]
		var rs: Vector3 = r[1]
		TempleKit.collider(sb1, rc, rs)
		wood.box(rc + Vector3(0, 0.5, 0), Vector3(maxf(rs.x, 0.1), 0.1, maxf(rs.z, 0.1)))
		wood.box(rc, Vector3(maxf(rs.x, 0.06), 0.06, maxf(rs.z, 0.06)))

	var cy: float = DECK_Y
	var cab: Array = [
		[Vector3(0, cy + 0.5, -2.2), Vector3(4.4, 1.0, 0.1)], [Vector3(-2.2, cy + 0.5, -0.3), Vector3(0.1, 1.0, 3.8)], 
		[Vector3(2.2, cy + 0.5, -0.3), Vector3(0.1, 1.0, 3.8)], [Vector3(-0.8, cy + 0.5, 1.6), Vector3(2.8, 1.0, 0.1)], 
		[Vector3(1.9, cy + 0.5, 1.6), Vector3(0.6, 1.0, 0.1)], 
	]
	for w in cab:
		TempleKit.solid(wood, sb1, w[0], w[1])
	wood.box(Vector3(0, cy + 2.2, -0.3), Vector3(4.4, 0.4, 3.9))
	for p in [Vector3(-2.15, 0, -2.15), Vector3(2.15, 0, -2.15), Vector3(-2.15, 0, 1.55), Vector3(2.15, 0, 1.55), Vector3(0.55, 0, 1.55), Vector3(1.65, 0, 1.55)]:
		var pv: Vector3 = p
		TempleKit.solid(wood, sb1, Vector3(pv.x, cy + 1.0, pv.z), Vector3(0.14, 2.0, 0.14))
	TempleKit.solid(metal, sb1, Vector3(0, cy + 2.47, -0.3), Vector3(5.2, 0.14, 4.6))

	TempleKit.solid(wood, sb1, Vector3(-1.2, cy + 0.4, -1.75), Vector3(1.6, 0.8, 0.6))
	metal.box(Vector3(-1.2, cy + 0.98, -1.8), Vector3(0.7, 0.36, 0.4))
	glow.box(Vector3(-1.0, cy + 1.0, -1.59), Vector3(0.12, 0.06, 0.02))

	metal.box(Vector3(1.9, cy + 5.0, -2.0), Vector3(0.12, 5.0, 0.12))
	metal.box(Vector3(1.9, cy + 6.2, -2.0), Vector3(1.4, 0.06, 0.06))
	metal.box(Vector3(1.9, cy + 6.9, -2.0), Vector3(0.06, 0.06, 1.0))
	glow.box(Vector3(1.9, cy + 7.6, -2.0), Vector3(0.22, 0.22, 0.22))

	TempleKit.solid(wood, sb0, Vector3(-2.7, 0.42, 3.2), Vector3(0.8, 0.8, 0.8))
	TempleKit.solid(wood, sb0, Vector3(-2.55, 1.07, 3.25), Vector3(0.5, 0.5, 0.5), Basis(Vector3.UP, 0.4))
	TempleKit.instance(self, "Metal", metal, TempleKit.mat("rusty_metal"), 0.0, NEAR_END)
	TempleKit.instance(self, "Wood", wood, TempleKit.mat("wood_planks_007", 0.75), 0.0, NEAR_END)
	TempleKit.instance(self, "Concrete", concrete, TempleKit.mat("concrete", 0.5), 0.0, 90.0)
	TempleKit.instance(self, "Glow", glow, TempleKit.glow(Color(1.0, 0.15, 0.1), 4.0), 0.0, 400.0)

	var radio_area: = Area3D.new()
	radio_area.name = "RadioArea"
	radio_area.collision_layer = 0
	radio_area.collision_mask = 4
	radio_area.monitorable = false
	radio_area.set_meta("action", "radio")
	radio_area.add_to_group("tower_radio")
	radio_area.add_to_group("map_interact")
	var rcs: = CollisionShape3D.new()
	var sph: = SphereShape3D.new()
	sph.radius = 1.4
	rcs.shape = sph
	rcs.position = Vector3(-1.2, cy + 0.9, -1.1)
	radio_area.add_child(rcs)
	deck.add_child(radio_area)
	var mk0: = Node3D.new()
	mk0.name = "Markers"
	ground.add_child(mk0)
	var mk1: = Node3D.new()
	mk1.name = "Markers"
	deck.add_child(mk1)
	TempleKit.marker(mk0, "Entry", Vector3(3.4, 0.02, -3.4), "entry", 0, "tower_station")
	TempleKit.marker(mk0, "LootSupplyCrates", Vector3(-2.0, 0.02, 2.4), "loot", 0, "tower_station", "common")
	TempleKit.marker(mk0, "SpawnWest", Vector3(-6.0, 0.0, 0.0), "spawn", 0, "tower_station")
	TempleKit.marker(mk0, "SpawnNorth", Vector3(0.0, 0.0, -6.5), "spawn", 0, "tower_station")
	TempleKit.marker(mk0, "SpawnEast", Vector3(7.5, 0.0, 2.0), "spawn", 0, "tower_station")
	TempleKit.marker(mk1, "LootRadioRoom", Vector3(0.8, cy, -1.0), "loot", 1, "tower_station", "rare")
	var use: = TempleKit.marker(mk1, "RadioUse", Vector3(-1.2, cy, -1.1), "use", 1, "tower_station")
	use.add_to_group("tower_radio")
	use.set_meta("action", "radio")

	var far: = TempleKit.Batch.new()
	far.box(Vector3(0, DECK_Y * 0.5, 0), Vector3(3.6, DECK_Y, 3.6))
	far.box(Vector3(0, DECK_Y + 1.2, 0.5), Vector3(5.2, 2.6, 6.3))
	far.box(Vector3(1.9, cy + 5.0, -2.0), Vector3(0.2, 5.0, 0.2))
	var fp: = TempleKit.instance(self, "FarProxy", far, TempleKit.mat("rusty_metal", 0.6), NEAR_END, 450.0)
	fp.visibility_range_begin_margin = 8.0
	fp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _level(k: int, floor_y: float, light: float) -> Node3D:
	var lv: = Node3D.new()
	lv.name = "Level%d" % k
	lv.set_meta("level", k)
	lv.set_meta("floor_y", floor_y)
	lv.set_meta("light_level", light)
	add_child(lv)
	levels.append(lv)
	return lv


func level_count() -> int:
	return levels.size()
