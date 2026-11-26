class_name AquariumInterior
extends EnvInterior







const HALL: = "main_hall"
const NORTH: = [["shark_tunnel", 20.0], ["reef_hall", 18.0], ["jelly_room", 14.0], ["life_support", 18.0]]
const SOUTH: = [["entrance", 14.0], ["touch_pool", 16.0], ["gift_shop", 14.0], ["cafe", 16.0], ["office", 10.0]]


func _init() -> void :
	site = "aquarium"
	title = "Blue Harbor Aquarium"
	stage = EnvInterior.STAGES[site]
	size = EnvInterior.SIZES[site]
	height = 6.5
	zombie_count = 16


func _layout() -> void :
	var slate: = _mat("aq_slate", Color("2c3a44"), 0.6, 0.0, true)
	var tile: = _mat("aq_tile", Color("6a7c84"), 0.8, 0.0, true)
	var shell: = _mat("aq_shell", Color("3e6a8a"), 0.9, 0.0, true)
	var inner: = _mat("aq_inner", Color("9fb4bc"), 0.9, 0.0, true)
	var steel: = _mat("steel", Color("7c8186"), 0.4, 0.7)
	var dark: = _mat("dark", Color("1d1f22"), 0.4, 0.5)
	var wood: = _mat("aq_wood", Color("7a5a3c"), 0.8)
	var p: = _hall_plan(HALL, 4.0, NORTH, SOUTH, "entrance", slate, tile, shell, inner)


	var sk: Rect2 = p.shark_tunnel
	for x in [sk.position.x + 2.0, sk.end.x - 2.0]:
		_tank(Vector3(3.0, 3.4, 13.0), Vector3(x, 0, sk.position.y + 7.5), Color("1f6f9f"))
		_box(Vector3(0.6, 0.5, 2.4), Vector3(x, 2.0, sk.position.y + 5.0 + absf(x - sk.position.x) * 0.2), dark)
	_box(Vector3(sk.size.x - 6.0, 0.3, 13.0), Vector3(sk.get_center().x, 4.2, sk.position.y + 7.5), _glow("aq_arch", Color("2a7fb0"), 0.4))
	_container("cabinet", _back(sk, true, 0.5), _back_rot(true))
	_sign("SHARK TUNNEL", Vector3(sk.get_center().x, 3.0, sk.end.y - 0.3), PI, 48, Color("bfe8ff"))


	var rf: Rect2 = p.reef_hall
	_tank(Vector3(rf.size.x - 2.0, 3.0, 2.2), Vector3(rf.get_center().x, 0, rf.position.y + 1.4), Color("2fa0a8"))
	for k in 6:
		_box(Vector3(0.6, 0.4, 0.3), Vector3(rf.position.x + 2.0 + k * 2.6, 1.0 + (k % 3) * 0.6, rf.position.y + 2.4), _glow("aq_fish%d" % (k % 3), [Color("ff8a3a"), Color("f2e04c"), Color("ff5aa0")][k % 3], 1.0))
	_solid(Vector3(4.0, 0.45, 0.6), Vector3(rf.get_center().x - 4.0, 0.225, rf.position.y + 7.0), wood)
	_container("shelf", _side(rf, true, true, 0.6), _side_rot(true))
	_sign("CORAL REEF", Vector3(rf.get_center().x, 3.0, rf.end.y - 0.3), PI, 48, Color("bfe8ff"))


	var jl: Rect2 = p.jelly_room
	for c in [Vector2(jl.position.x + 2.2, jl.position.y + 2.2), Vector2(jl.end.x - 2.2, jl.position.y + 2.2), Vector2(jl.position.x + 2.2, jl.position.y + 9.0)]:
		_cyl(1.4, 3.2, Vector3(c.x, 1.6, c.y), _glow("aq_jelly", Color("b07fff"), 0.9), Vector3.ZERO, 16)
		_collider(Vector3(2.8, 3.2, 2.8), Vector3(c.x, 1.6, c.y))
	_container("cabinet", _side(jl, true, false, 0.6), _side_rot(false))
	_sign("JELLIES", Vector3(jl.get_center().x, 3.0, jl.end.y - 0.3), PI, 48, Color("e0c8ff"))


	var ls: Rect2 = p.life_support
	for k in 3:
		_cyl(1.0, 2.4, Vector3(ls.position.x + 4.0 + k * 3.0, 1.2, ls.position.y + 6.0), _mat("aq_filter", Color("4a6a7a"), 0.5, 0.4), Vector3.ZERO, 12)
		_collider(Vector3(2.0, 2.4, 2.0), Vector3(ls.position.x + 4.0 + k * 3.0, 1.2, ls.position.y + 6.0))
	_cyl(0.2, ls.size.x - 2.0, Vector3(ls.get_center().x, 4.0, ls.position.y + 1.0), steel, Vector3(0, 0, PI / 2))
	_container("toolbox", _back(ls, true, 0.2), _back_rot(true))
	_container("toolbox", _back(ls, true, 0.8), _back_rot(true))
	_container("toolbox", _side(ls, true, false, 0.5), _side_rot(false))
	_container("shelf", _side(ls, true, true, 0.9), _side_rot(true))
	_sign("STAFF ONLY", Vector3(ls.get_center().x, 2.4, ls.end.y - 0.3), PI, 36)


	var en: Rect2 = p.entrance
	_solid(Vector3(0.8, 1.1, 5.0), Vector3(en.position.x + 3.0, 0.55, en.get_center().y), _mat("aq_desk", Color("23384a")))
	_container("desk", _side(en, false, true, 0.5), _side_rot(true))
	_container("cabinet", _side(en, false, false, 0.2), _side_rot(false))
	_sign("BLUE HARBOR AQUARIUM", Vector3(en.get_center().x, 3.4, en.end.y - 0.3), PI, 56, Color("bfe8ff"))


	var tp: Rect2 = p.touch_pool
	_tank(Vector3(tp.size.x - 4.0, 0.8, 3.0), Vector3(tp.get_center().x + 1.0, 0, tp.end.y - 2.0), Color("3fa0b0"))
	_container("shelf", _side(tp, false, true, 0.6), _side_rot(true))


	var gs: Rect2 = p.gift_shop
	_container("shelf", _back(gs, false, 0.15), _back_rot(false))
	_container("shelf", _back(gs, false, 0.5), _back_rot(false))
	_container("shelf", _back(gs, false, 0.85), _back_rot(false))
	_container("dresser", _side(gs, false, true, 0.4), _side_rot(true))


	var cf: Rect2 = p.cafe
	for x in [cf.position.x + 3.0, cf.end.x - 3.0]:
		for z in [cf.position.y + 5.0, cf.position.y + 10.0]:
			_solid(Vector3(1.2, 0.75, 1.2), Vector3(x, 0.375, z), wood, 0.75)
	_container("fridge", _back(cf, false, 0.3), _back_rot(false))
	_container("fridge", _back(cf, false, 0.7), _back_rot(false))
	_container("desk", _side(cf, false, false, 0.4), _side_rot(false))


	var of: Rect2 = p.office
	_container("desk", _back(of, false, 0.5), _back_rot(false))
	_container("cabinet", _side(of, false, false, 0.3), _side_rot(false))

	_plan_lamps(p, HALL, 1.0, Color("bfe0ff"))
	_plan_spots(p, HALL, 8)



func _tank(s: Vector3, base: Vector3, c: Color) -> void :
	_box(Vector3(s.x, 0.5, s.z), base + Vector3(0, 0.25, 0), _mat("dark", Color("1d1f22"), 0.4, 0.5))
	_box(Vector3(s.x - 0.1, s.y - 0.5, s.z - 0.1), base + Vector3(0, 0.5 + (s.y - 0.5) / 2, 0), _glow("aq_water_" + c.to_html(), c, 0.7))
	_collider(s, base + Vector3(0, s.y / 2, 0))
