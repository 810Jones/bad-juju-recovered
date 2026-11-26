class_name BowlingInterior
extends EnvInterior






const HALL: = "concourse"
const NORTH: = [["lanes", 40.0], ["pin_room", 16.0]]
const SOUTH: = [["front_counter", 14.0], ["shoe_rental", 8.0], ["arcade", 14.0], ["bar", 12.0], ["back_office", 8.0]]
const LANES: = 8


func _init() -> void :
	site = "bowling"
	title = "Strike Zone Lanes"
	stage = EnvInterior.STAGES[site]
	size = EnvInterior.SIZES[site]
	height = 6.0
	zombie_count = 14


func _layout() -> void :
	var carpet: = _mat("bw_carpet", Color("3a2a4a"), 0.95, 0.0, true)
	var floor_m: = _mat("bw_floor", Color("4a4048"), 0.9, 0.0, true)
	var shell: = _mat("bw_shell", Color("6a3a5a"), 0.9, 0.0, true)
	var inner: = _mat("bw_inner", Color("9a8aa0"), 0.9, 0.0, true)
	var maple: = _mat("bw_maple", Color("c8a06a"), 0.25)
	var gutter: = _mat("dark", Color("1d1f22"), 0.4, 0.5)
	var steel: = _mat("steel", Color("7c8186"), 0.4, 0.7)
	var pin: = _mat("bw_pin", Color("ece8dc"), 0.4)
	var neon: = [Color("ff4fd8"), Color("4fd8ff"), Color("f2c94c")]
	var p: = _hall_plan(HALL, 3.0, NORTH, SOUTH, "front_counter", carpet, floor_m, shell, inner)



	var ln: Rect2 = p.lanes
	var lane_w: = (ln.size.x - 2.0) / LANES
	for i in LANES:
		var x: = ln.position.x + 1.0 + (i + 0.5) * lane_w
		_box(Vector3(lane_w - 0.8, 0.03, ln.size.y - 4.0), Vector3(x, 0.05, ln.get_center().y - 0.5), maple)
		for side in [-1, 1]:
			_box(Vector3(0.3, 0.02, ln.size.y - 4.0), Vector3(x + side * (lane_w / 2 - 0.25), 0.03, ln.get_center().y - 0.5), gutter)
		for row in 4:
			for k in row + 1:
				_cyl(0.06, 0.38, Vector3(x + (k - row / 2.0) * 0.3, 0.24, ln.position.y + 2.2 + row * 0.26), pin, Vector3.ZERO, 6)
		_box(Vector3(0.12, 0.12, 0.12), Vector3(x, 1.8, ln.position.y + 1.2), _glow("bw_neon%d" % (i % 3), neon[i % 3], 2.0))
	_solid(Vector3(ln.size.x - 2.0, 2.2, 0.8), Vector3(ln.get_center().x, 1.1, ln.position.y + 0.8), steel, 1.0)
	for x in [ln.position.x + 1.0 + 2 * lane_w, ln.position.x + 1.0 + 6 * lane_w]:
		_solid(Vector3(0.7, 0.9, 1.6), Vector3(x, 0.45, ln.end.y - 3.2), _mat("bw_return", Color("2a4f7a"), 0.5))
	for x in [ln.position.x + 4.0, ln.end.x - 6.0]:
		_solid(Vector3(4.0, 0.45, 0.6), Vector3(x, 0.225, ln.end.y - 1.2), _mat("bw_seat", Color("8a2a6a"), 0.6))
	_container("shelf", _side(ln, true, true, 0.8), _side_rot(true))
	_container("desk", _side(ln, true, false, 0.7), _side_rot(false))
	for i in LANES:
		_sign(str(i + 1), Vector3(ln.position.x + 1.0 + (i + 0.5) * lane_w, 3.0, ln.position.y + 1.4), 0.0, 64, neon[i % 3])


	var pr: Rect2 = p.pin_room
	_solid(Vector3(3.0, 2.4, 2.0), Vector3(pr.get_center().x - 3.0, 1.2, pr.position.y + 6.0), steel, 2.0)
	_cyl(0.4, 6.0, Vector3(pr.get_center().x + 3.0, 1.0, pr.position.y + 1.5), gutter, Vector3(0, 0, PI / 2))
	_container("toolbox", _back(pr, true, 0.3), _back_rot(true))
	_container("toolbox", _back(pr, true, 0.85), _back_rot(true))
	_container("shelf", _side(pr, true, false, 0.5), _side_rot(false))


	var fc: Rect2 = p.front_counter
	_solid(Vector3(0.8, 1.1, 6.0), Vector3(fc.end.x - 2.5, 0.55, fc.get_center().y), _mat("bw_counter", Color("2a2622")))
	_container("desk", _side(fc, false, true, 0.4), _side_rot(true))
	_container("cabinet", _side(fc, false, false, 0.15), _side_rot(false))
	_sign("STRIKE ZONE", Vector3(fc.get_center().x, 3.2, fc.end.y - 0.3), PI, 64, Color("ff4fd8"))


	var sh: Rect2 = p.shoe_rental
	_container("shelf", _back(sh, false, 0.5), _back_rot(false))
	_container("dresser", _side(sh, false, true, 0.3), _side_rot(true))
	_solid(Vector3(0.6, 1.8, 3.0), Vector3(sh.end.x - 0.6, 0.9, sh.end.y - 6.0), _mat("bw_cubby", Color("6a4a30")))


	var ac: Rect2 = p.arcade
	for k in 4:
		var x: = ac.position.x + 1.5 + k * 1.6
		_solid(Vector3(1.0, 1.9, 0.9), Vector3(x, 0.95, ac.end.y - 0.7), _mat("bw_cab", Color("1a1d20"), 0.5))
		_box(Vector3(0.7, 0.5, 0.05), Vector3(x, 1.4, ac.end.y - 1.18), _glow("bw_neon%d" % (k % 3), neon[k % 3], 2.0))
	_container("shelf", _back(ac, false, 0.85), _back_rot(false))
	_container("desk", _side(ac, false, false, 0.3), _side_rot(false))


	var br: Rect2 = p.bar
	_solid(Vector3(8.0, 1.1, 0.8), Vector3(br.get_center().x, 0.55, br.end.y - 3.5), _mat("bw_bar", Color("4a2e1e"), 0.5))
	for k in 5:
		_cyl(0.25, 0.75, Vector3(br.get_center().x - 3.0 + k * 1.5, 0.375, br.end.y - 4.6), steel, Vector3.ZERO, 8)
	_container("fridge", _back(br, false, 0.2), _back_rot(false))
	_container("fridge", _back(br, false, 0.8), _back_rot(false))
	_container("shelf", _side(br, false, true, 1.0), _side_rot(true))
	_sign("BAR", Vector3(br.get_center().x, 3.0, br.end.y - 0.3), PI, 56, Color("4fd8ff"))


	var bo: Rect2 = p.back_office
	_container("desk", _back(bo, false, 0.5), _back_rot(false))
	_container("cabinet", _side(bo, false, false, 0.3), _side_rot(false))

	_plan_lamps(p, HALL, 1.0, Color("e8d8ff"))
	_plan_spots(p, HALL, 8)
