class_name MallInterior
extends EnvInterior






const HALL: = "concourse"
const NORTH: = [["clothing_store", 22.0], ["electronics", 18.0], ["toy_store", 14.0], ["pharmacy", 16.0], ["storage", 20.0]]
const SOUTH: = [["entrance", 14.0], ["food_court", 26.0], ["grocery", 30.0], ["restrooms", 8.0], ["security", 12.0]]


func _init() -> void :
	site = "mall"
	title = "Riverside Mall"
	stage = EnvInterior.STAGES[site]
	size = EnvInterior.SIZES[site]
	height = 8.0
	zombie_count = 22


func _layout() -> void :
	var marble: = _mat("ml_marble", Color("b8b2a4"), 0.35, 0.0, true)
	var carpet: = _mat("ml_carpet", Color("5a4f5e"), 0.95, 0.0, true)
	var shell: = _mat("ml_shell", Color("8a8478"), 0.9, 0.0, true)
	var drywall: = _mat("ml_dry", Color("d2ccbc"), 0.9, 0.0, true)
	var steel: = _mat("steel", Color("7c8186"), 0.4, 0.7)
	var dark: = _mat("dark", Color("1d1f22"), 0.4, 0.5)
	var wood: = _mat("ml_wood", Color("7a5a3c"), 0.8)
	var green: = _mat("ml_plant", Color("3f6b34"), 0.9)
	var p: = _hall_plan(HALL, 5.0, NORTH, SOUTH, "entrance", marble, carpet, shell, drywall)


	for x in [-26.0, -14.0, 22.0, 36.0]:
		_solid(Vector3(2.4, 1.1, 2.0), Vector3(x, 0.55, 0), wood)
		_box(Vector3(2.6, 0.1, 2.2), Vector3(x, 2.4, 0), _mat("ml_awning", Color("b3261e")))
	_cyl(2.0, 0.6, Vector3(4.0, 0.3, 0), marble, Vector3.ZERO, 20)
	_collider(Vector3(3.6, 0.8, 3.6), Vector3(4.0, 0.4, 0))
	_cyl(0.3, 2.2, Vector3(4.0, 1.1, 0), marble)
	for x in [-40.0, -4.0, 12.0, 30.0]:
		_cyl(0.7, 0.8, Vector3(x, 0.4, 0), _mat("ml_pot", Color("6f5a4c")), Vector3.ZERO, 10)
		_collider(Vector3(1.4, 0.8, 1.4), Vector3(x, 0.4, 0))
		_cyl(0.9, 1.4, Vector3(x, 1.5, 0), green, Vector3.ZERO, 8)
	for n in NORTH + SOUTH:
		var r: Rect2 = p[n[0]]
		var north: = r.get_center().y < 0
		_sign((n[0] as String).replace("_", " ").to_upper(), Vector3(r.get_center().x, 3.0, (-5.0 + 0.3) if north else (5.0 - 0.3)), 0.0 if north else PI, 48, Color("f2e6c8"))


	var cl: Rect2 = p.clothing_store
	for x in [cl.position.x + 4.0, cl.end.x - 4.0]:
		for z in [cl.position.y + 6.0, cl.position.y + 12.0]:
			_solid(Vector3(3.0, 1.4, 0.5), Vector3(x, 0.7, z), steel, 1.2)
			_box(Vector3(2.8, 0.9, 0.6), Vector3(x, 0.9, z), _mat("ml_clothes%d" % (int(absf(z)) % 3), [Color("8a2a24"), Color("2a4f7a"), Color("c9a227")][int(absf(z)) % 3]))
	_container("dresser", _back(cl, true, 0.2), _back_rot(true))
	_container("dresser", _back(cl, true, 0.8), _back_rot(true))
	_container("dresser", _side(cl, true, true, 0.3), _side_rot(true))
	_container("dresser", _side(cl, true, false, 0.3), _side_rot(false))


	var el: Rect2 = p.electronics
	_container("desk", _back(el, true, 0.25), _back_rot(true))
	_container("desk", _back(el, true, 0.75), _back_rot(true))
	_container("shelf", _side(el, true, true, 0.5), _side_rot(true))
	for k in 5:
		_box(Vector3(1.8, 1.0, 0.08), Vector3(el.position.x + 3.0 + k * 3.0, 2.6, el.position.y + 0.25), _glow("tv%d" % (k % 2), [Color("2a5a8a"), Color("1a1d20")][k % 2], 0.6))
	_solid(Vector3(0.8, 1.0, 6.0), Vector3(el.end.x - 1.0, 0.5, el.position.y + 6.0), dark)


	var ty: Rect2 = p.toy_store
	_container("shelf", _back(ty, true, 0.5), _back_rot(true))
	_container("shelf", _side(ty, true, false, 0.4), _side_rot(false))
	_cyl(1.2, 2.0, Vector3(ty.position.x + 2.0, 1.0, ty.position.y + 2.0), _mat("ml_teddy", Color("8a5a34")), Vector3.ZERO, 12)
	_collider(Vector3(2.4, 2.0, 2.4), Vector3(ty.position.x + 2.0, 1.0, ty.position.y + 2.0))
	_cyl(0.8, 1.2, Vector3(ty.position.x + 2.0, 2.6, ty.position.y + 2.0), _mat("ml_teddy", Color("8a5a34")), Vector3.ZERO, 12)


	var ph: Rect2 = p.pharmacy
	_container("cabinet", _back(ph, true, 0.2), _back_rot(true))
	_container("cabinet", _back(ph, true, 0.8), _back_rot(true))
	_container("cabinet", _side(ph, true, false, 0.3), _side_rot(false))
	_solid(Vector3(8.0, 1.1, 0.8), Vector3(ph.get_center().x, 0.55, ph.position.y + 4.0), _mat("ml_counter", Color("e8e4da"), 0.4))
	_box(Vector3(0.9, 0.9, 0.1), Vector3(ph.get_center().x, 4.0, ph.end.y - 0.2), _glow("ml_cross", Color("39c25a"), 1.2))


	var st: Rect2 = p.storage
	for x in [st.position.x + 4.0, st.position.x + 8.0]:
		_solid(Vector3(1.6, 1.6, 1.2), Vector3(x, 0.8, st.position.y + 8.0), _mat("crate", Color("7a5f3c"), 0.9))
	_solid(Vector3(10.0, 3.0, 1.0), Vector3(st.get_center().x + 2.0, 1.5, st.position.y + 1.6), steel, 2.4)
	_container("shelf", _side(st, true, true, 0.1), _side_rot(true))
	_container("shelf", _side(st, true, false, 0.5), _side_rot(false))
	_container("toolbox", _side(st, true, false, 0.9), _side_rot(false))


	var en: Rect2 = p.entrance
	_box(Vector3(2.4, 1.6, 0.1), Vector3(en.position.x + 3.0, 1.2, en.get_center().y), _glow("ml_dir", Color("c8d8e8"), 0.5))
	_container("desk", _side(en, false, false, 0.5), _side_rot(false))
	_sign("RIVERSIDE MALL", Vector3(en.get_center().x, 3.2, en.end.y - 0.3), PI, 64, Color("e8e0c8"))


	var fc: Rect2 = p.food_court
	for x in [fc.position.x + 4.0, fc.position.x + 8.0, fc.end.x - 8.0, fc.end.x - 4.0]:
		for z in [fc.position.y + 5.0, fc.position.y + 10.0]:
			_solid(Vector3(1.4, 0.75, 1.4), Vector3(x, 0.375, z), wood, 0.75)
	_container("fridge", _back(fc, false, 0.15), _back_rot(false))
	_container("fridge", _back(fc, false, 0.5), _back_rot(false))
	_container("fridge", _back(fc, false, 0.85), _back_rot(false))
	_container("shelf", _side(fc, false, true, 0.3), _side_rot(true))
	_sign("FOOD COURT", Vector3(fc.get_center().x, 3.6, fc.end.y - 0.4), PI, 56, Color("f2c94c"))


	var gr: Rect2 = p.grocery
	for x in [gr.position.x + 4.0, gr.position.x + 9.0, gr.end.x - 9.0, gr.end.x - 4.0]:
		_solid(Vector3(1.0, 2.0, 10.0), Vector3(x, 1.0, gr.get_center().y - 1.5), steel, 1.8)
	_container("fridge", _back(gr, false, 0.15), _back_rot(false))
	_container("fridge", _back(gr, false, 0.85), _back_rot(false))
	_container("shelf", _back(gr, false, 0.5), _back_rot(false))
	_container("shelf", _side(gr, false, true, 0.2), _side_rot(true))


	var rr: Rect2 = p.restrooms
	for k in 3:
		_solid(Vector3(0.1, 2.0, 1.8), Vector3(rr.position.x + 1.6 + k * 1.6, 1.0, rr.end.y - 1.0), drywall)
	_container("cabinet", _side(rr, false, true, 0.6), _side_rot(true))


	var se: Rect2 = p.security
	_container("desk", _back(se, false, 0.5), _back_rot(false))
	_container("gun_locker", _side(se, false, false, 0.3), _side_rot(false))
	for k in 4:
		_box(Vector3(0.7, 0.5, 0.05), Vector3(se.get_center().x - 1.2 + k * 0.8, 1.4, se.end.y - 0.2), _glow("ml_cctv", Color("8fd0a0"), 0.7))

	_plan_lamps(p, HALL, 1.3, Color("fff1d6"))
	_plan_spots(p, HALL, 14)
