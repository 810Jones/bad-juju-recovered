class_name PoliceInterior
extends EnvInterior






const HALL: = "hallway"
const NORTH: = [["armory", 10.0], ["evidence", 10.0], ["cells", 16.0], ["interrogation", 12.0]]
const SOUTH: = [["lobby", 14.0], ["bullpen", 16.0], ["locker_room", 10.0], ["chief_office", 8.0]]


func _init() -> void :
	site = "police"
	title = "Town Police Station"
	stage = EnvInterior.STAGES[site]
	size = EnvInterior.SIZES[site]
	height = 4.5
	zombie_count = 14


func _layout() -> void :
	var tile: = _mat("pd_tile", Color("8d8f8a"), 0.8, 0.0, true)
	var lino: = _mat("pd_lino", Color("5f6b62"), 0.85, 0.0, true)
	var brick: = _mat("pd_brick", Color("6f5a4c"), 0.95, 0.0, true)
	var paint: = _mat("pd_paint", Color("b9b9a8"), 0.9, 0.0, true)
	var steel: = _mat("steel", Color("7c8186"), 0.4, 0.7)
	var dark: = _mat("dark", Color("1d1f22"), 0.4, 0.5)
	var wood: = _mat("pd_wood", Color("6a4a30"), 0.8)
	var blue: = _mat("pd_blue", Color("2a3f6a"), 0.7)
	var p: = _hall_plan(HALL, 2.5, NORTH, SOUTH, "lobby", lino, tile, brick, paint)


	var lobby: Rect2 = p.lobby
	_solid(Vector3(6.0, 1.1, 0.8), Vector3(lobby.get_center().x - 1.0, 0.55, lobby.position.y + 3.2), wood)
	_box(Vector3(6.0, 1.0, 0.05), Vector3(lobby.get_center().x - 1.0, 1.6, lobby.position.y + 3.2), _mat("glass", Color(0.7, 0.85, 0.9), 0.1, 0.2))
	for z in [lobby.end.y - 2.5, lobby.end.y - 5.0]:
		_solid(Vector3(0.6, 0.5, 2.4), Vector3(lobby.position.x + 0.8, 0.25, z), wood)
	_cyl(1.4, 0.03, Vector3(lobby.get_center().x, 0.05, lobby.get_center().y + 1.0), _mat("seal", Color("c9a227"), 0.5, 0.4), Vector3.ZERO, 24)
	_container("desk", Vector3(lobby.get_center().x - 3.0, 0, lobby.position.y + 1.2), 0.0)
	_container("cabinet", _side(lobby, false, true, 0.9), _side_rot(true))
	_sign("POLICE", Vector3(lobby.get_center().x, 2.6, lobby.end.y - 0.3), PI, 72, Color("e8e0c8"))
	_box(Vector3(2.0, 1.2, 0.05), Vector3(lobby.end.x - 0.2, 1.6, lobby.get_center().y), _mat("board", Color("8a6a46")))


	var pen: Rect2 = p.bullpen
	for i in 4:
		var at: = Vector3(pen.position.x + 2.5 + (i % 2) * 11.0, 0, pen.position.y + 4.0 + floorf(i / 2.0) * 5.0)
		_container("desk", at, PI)
		_box(Vector3(0.5, 0.35, 0.05), at + Vector3(0, 1.0, 0.2), _glow("monitor", Color("6fb8ff"), 0.8))
	_container("fridge", _back(pen, false, 0.5), _back_rot(false))
	_solid(Vector3(1.6, 0.9, 0.6), _back(pen, false, 0.2) + Vector3(0, 0.45, 0), steel)
	_sign("DETECTIVES", Vector3(pen.get_center().x, 2.2, pen.position.y + 0.3), 0.0, 40)


	var lk: Rect2 = p.locker_room
	for k in 8:
		_solid(Vector3(0.6, 1.9, 0.5), Vector3(lk.position.x + 1.0 + k * 0.62, 0.95, lk.end.y - 0.5), blue)
	_container("dresser", _side(lk, false, false, 0.1), _side_rot(false))
	_container("gun_locker", _side(lk, false, true, 0.6), _side_rot(true))
	_solid(Vector3(3.0, 0.45, 0.5), Vector3(lk.get_center().x, 0.225, lk.end.y - 3.2), wood)


	var co: Rect2 = p.chief_office
	_container("desk", _back(co, false, 0.5) + Vector3(0, 0, -1.5), PI)
	_container("cabinet", _side(co, false, false, 0.2), _side_rot(false))
	_cyl(0.05, 2.4, Vector3(co.end.x - 0.6, 1.2, co.end.y - 0.6), steel)
	_box(Vector3(0.05, 0.7, 1.1), Vector3(co.end.x - 0.6, 2.0, co.end.y - 1.2), _mat("flag", Color("8a2a24")))


	var ar: Rect2 = p.armory
	_container("gun_locker", _back(ar, true, 0.15), _back_rot(true))
	_container("gun_locker", _back(ar, true, 0.85), _back_rot(true))
	_container("gun_locker", _side(ar, true, true, 0.6), _side_rot(true))
	_solid(Vector3(0.5, 1.8, 4.0), Vector3(ar.end.x - 0.6, 0.9, ar.position.y + 4.0), steel)
	_sign("ARMORY", Vector3(ar.get_center().x, 2.2, ar.end.y - 0.3), PI, 40, Color("f2c94c"))


	var ev: Rect2 = p.evidence
	_container("shelf", _back(ev, true, 0.2), _back_rot(true))
	_container("shelf", _back(ev, true, 0.8), _back_rot(true))
	_container("shelf", _side(ev, true, false, 0.4), _side_rot(false))
	for k in 6:
		_box(Vector3(0.04, 2.4, 0.04), Vector3(ev.position.x + 1.0 + k * 1.6, 1.2, ev.position.y + 3.0), steel)


	var ce: Rect2 = p.cells
	for k in 3:
		var x0: = ce.position.x + 0.5 + k * 5.0
		for b in 9:
			_box(Vector3(0.05, 2.6, 0.05), Vector3(x0 + 0.4 + b * 0.5, 1.3, ce.position.y + 4.6), steel)
		_solid(Vector3(0.3, height, 0.3), Vector3(x0 + 4.9, height / 2, ce.position.y + 2.3), paint, 2.6)
		_solid(Vector3(2.0, 0.5, 0.8), Vector3(x0 + 1.5, 0.25, ce.position.y + 0.8), steel)
		_box(Vector3(0.5, 0.45, 0.6), Vector3(x0 + 3.8, 0.225, ce.position.y + 0.8), _mat("porcelain", Color("dcdcd2"), 0.3))
	_container("dresser", _side(ce, true, false, 0.2), _side_rot(false))
	_sign("HOLDING", Vector3(ce.get_center().x, 2.2, ce.end.y - 0.3), PI, 40)


	var ir: Rect2 = p.interrogation
	_solid(Vector3(1.8, 0.75, 1.0), Vector3(ir.get_center().x + 3.0, 0.375, ir.position.y + 3.0), steel)
	_box(Vector3(4.0, 1.4, 0.06), Vector3(ir.get_center().x, 1.7, ir.position.y + 0.2), _mat("mirror", Color("2f3a40"), 0.05, 0.8))
	_container("desk", _side(ir, true, false, 0.3), _side_rot(false))
	_container("cabinet", _side(ir, true, true, 0.1), _side_rot(true))

	_plan_lamps(p, HALL, 1.1, Color("e6f0ff"))
	_plan_spots(p, HALL, 6)
