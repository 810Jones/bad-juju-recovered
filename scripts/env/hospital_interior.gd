class_name HospitalInterior
extends EnvInterior





const ROOMS: = ["lobby", "emergency", "pharmacy", "cafeteria", "corridor", "surgery", "radiology", "lab", "ward", "morgue"]


func _init() -> void :
	site = "hospital"
	title = "Mercy General Hospital"
	stage = EnvInterior.STAGES[site]
	size = EnvInterior.SIZES[site]
	height = 4.5
	exit_local = Vector3(-21, 0, 20.5)
	zombie_count = 18


func _layout() -> void :
	var tile: = _mat("tile", Color("b9bdb4"), 0.5, 0.0, true)
	var lino: = _mat("lino", Color("8fa29b"), 0.5, 0.0, true)
	var wall: = _mat("wall", Color("cfd4cc"), 0.8, 0.0, true)
	var steel: = _mat("steel", Color("8d9094"), 0.35, 0.7)
	var white: = _mat("white", Color("e4e2da"), 0.6)
	var green: = _mat("scrubs", Color("4f7a6a"), 0.8)
	var curtain: = _mat("curtain", Color("6f8fa0"), 0.9)
	var wood: = _mat("wood", Color("6a4a2e"), 0.7)
	var red: = _mat("red", Color("a32a22"), 0.6)
	var dark: = _mat("dark", Color("1d1f22"), 0.4, 0.5)
	var blood: = BuildingMaterials.stain(true)
	var hw: = size.x / 2
	var hd: = size.y / 2

	_room("lobby", Rect2(-32, 6, 22, 16), tile)
	_room("emergency", Rect2(-10, 6, 22, 16), lino)
	_room("pharmacy", Rect2(12, 6, 10, 16), tile)
	_room("cafeteria", Rect2(22, 6, 10, 16), tile)
	_room("corridor", Rect2(-32, -2, 64, 8), lino)
	_room("surgery", Rect2(-32, -22, 14, 20), tile)
	_room("radiology", Rect2(-18, -22, 10, 20), lino)
	_room("lab", Rect2(-8, -22, 10, 20), tile)
	_room("ward", Rect2(2, -22, 16, 20), lino)
	_room("morgue", Rect2(18, -22, 14, 20), tile)

	_solid(Vector3(size.x + THICK * 2, 0.2, size.y + THICK * 2), Vector3(0, -0.1, 0), tile)


	_wall(Vector2( - hw, - hd), Vector2(hw, - hd), wall, [], true)
	_wall(Vector2( - hw, hd), Vector2(hw, hd), wall, [[-21.0, 3.0]])
	_wall(Vector2( - hw, - hd), Vector2( - hw, hd), wall)
	_wall(Vector2(hw, - hd), Vector2(hw, hd), wall, wing_gaps())

	_wall(Vector2( - hw, 6), Vector2(hw, 6), wall, [[-21.0, 3.0], [1.0, 3.0], [17.0, 1.6], [27.0, 2.0]])
	_wall(Vector2(-10, 6), Vector2(-10, hd), wall, [[14.0, 3.0]])
	_wall(Vector2(12, 6), Vector2(12, hd), wall)
	_wall(Vector2(22, 6), Vector2(22, hd), wall)

	_wall(Vector2( - hw, -2), Vector2(hw, -2), wall, [[-25.0, 2.2], [-13.0, 1.6], [-3.0, 1.6], [10.0, 2.2], [25.0, 2.2]])
	for x in [-18.0, -8.0, 2.0, 18.0]:
		_wall(Vector2(x, - hd), Vector2(x, -2), wall)


	_solid(Vector3(6.0, 1.1, 1.0), Vector3(-26, 0.55, 10.5), wood)
	_box(Vector3(6.2, 0.06, 1.2), Vector3(-26, 1.13, 10.5), white)
	_sign("RECEPTION", Vector3(-26, 2.4, 9.9), 0.0, 48)
	for row in 3:
		for k in 5:
			_waiting_chair(Vector3(-18.5 + k * 1.0, 0, 13.0 + row * 2.4), steel, green)
	_solid(Vector3(1.0, 1.9, 0.8), Vector3(-31.2, 0.95, 19.0), red)
	_box(Vector3(0.7, 1.2, 0.05), Vector3(-30.78, 1.2, 19.0), _glow("vend", Color("9fd0ff"), 0.8))
	_wheelchair(Vector3(-12.0, 0, 19.5), steel)
	_wheelchair(Vector3(-13.4, 0, 20.0), steel)
	_container("desk", Vector3(-28.0, 0, 12.0), 0.0)
	_container("gun_locker", Vector3(-31.4, 0, 8.0), PI / 2)
	_sign("MERCY GENERAL", Vector3(-21, 3.6, hd - 0.4), PI, 80, Color("e8f0ff"))


	for k in 4:
		var x: = -7.0 + k * 5.2
		_bed(Vector3(x, 0, 18.5), PI, white, steel)
		_box(Vector3(0.05, 2.2, 3.4), Vector3(x + 2.4, 1.1, 18.4), curtain)
		_monitor(Vector3(x - 1.2, 0, 20.6), steel, dark)
	_solid(Vector3(1.0, 1.0, 0.6), Vector3(9.0, 0.5, 10.0), red)
	_sign("EMERGENCY", Vector3(1.0, 2.4, 6.4), PI, 48, Color("ff6b5a"))
	_container("cabinet", Vector3(-9.4, 0, 9.0), PI / 2)
	_container("cabinet", Vector3(11.4, 0, 14.0), - PI / 2)
	_box(Vector3(1.4, 0.02, 0.9), Vector3(-2.0, 0.05, 15.0), blood)


	_solid(Vector3(6.0, 1.0, 0.8), Vector3(17.0, 0.5, 9.0), white)
	_container("cabinet", Vector3(13.0, 0, 20.5), PI)
	_container("cabinet", Vector3(15.0, 0, 20.5), PI)
	_container("shelf", Vector3(19.0, 0, 20.5), PI)
	_container("shelf", Vector3(21.3, 0, 15.0), - PI / 2)
	_sign("PHARMACY", Vector3(17.0, 2.4, 6.4), PI, 40)


	for k in 2:
		for j in 2:
			_table(Vector3(25.0 + k * 4.0, 0, 11.0 + j * 5.0), wood, steel)
	_container("fridge", Vector3(31.2, 0, 8.0), - PI / 2)
	_solid(Vector3(0.8, 1.0, 5.0), Vector3(31.3, 0.5, 18.0), steel)


	_solid(Vector3(5.0, 1.1, 1.2), Vector3(-4.0, 0.55, 2.0), white)
	_container("desk", Vector3(-1.0, 0, 3.5), PI)
	_gurney(Vector3(14.0, 0, 0.5), 0.2, white, steel)
	_gurney(Vector3(-28.0, 0, 3.0), -0.1, white, steel)
	_wheelchair(Vector3(28.0, 0, 4.0), steel)


	_solid(Vector3(2.4, 0.95, 0.9), Vector3(-25.0, 0.475, -12.0), steel)
	_box(Vector3(2.2, 0.08, 0.8), Vector3(-25.0, 0.99, -12.0), green)
	_cyl(0.7, 0.2, Vector3(-25.0, 3.0, -12.0), _glow("or_lamp", Color("fff6e0"), 2.5))
	_solid(Vector3(1.0, 0.9, 0.6), Vector3(-22.6, 0.45, -12.0), steel)
	_solid(Vector3(0.8, 1.4, 0.7), Vector3(-27.6, 0.7, -13.2), dark)
	_solid(Vector3(3.0, 1.0, 0.7), Vector3(-25.0, 0.5, -21.3), steel)
	_container("cabinet", Vector3(-31.4, 0, -8.0), PI / 2)
	_box(Vector3(1.8, 0.02, 1.2), Vector3(-24.0, 0.05, -10.0), blood)
	_sign("SURGERY", Vector3(-25.0, 2.4, -2.4), PI, 40)


	_cyl(1.4, 1.0, Vector3(-13.0, 1.4, -14.0), white, Vector3(PI / 2, 0, 0), 20)
	_collider(Vector3(3.0, 2.8, 1.2), Vector3(-13.0, 1.4, -14.0))
	_solid(Vector3(0.8, 0.8, 4.0), Vector3(-13.0, 0.4, -10.8), white)
	_solid(Vector3(2.4, 1.8, 0.4), Vector3(-13.0, 0.9, -21.5), dark)
	_container("cabinet", Vector3(-8.6, 0, -18.0), - PI / 2)
	_sign("RADIOLOGY", Vector3(-13.0, 2.4, -2.4), PI, 40)


	for z in [-18.0, -12.0]:
		_solid(Vector3(7.0, 0.95, 1.2), Vector3(-3.0, 0.475, z), white)
		for k in 3:
			_cyl(0.12, 0.4, Vector3(-5.5 + k * 2.4, 1.15, z), dark)
	_cyl(0.35, 0.5, Vector3(-0.5, 1.2, -18.0), steel)
	_container("fridge", Vector3(-7.4, 0, -6.0), PI / 2)
	_container("cabinet", Vector3(1.4, 0, -6.0), - PI / 2)
	_sign("LABORATORY", Vector3(-3.0, 2.4, -2.4), PI, 40)


	for k in 3:
		for side in [0, 1]:
			var x: = 4.5 + k * 5.0
			var z: = -19.0 if side == 0 else -9.0
			_bed(Vector3(x, 0, z), 0.0 if side == 0 else PI, white, steel)
			_cyl(0.03, 2.0, Vector3(x + 1.2, 1.0, z), steel)
	_container("dresser", Vector3(17.4, 0, -14.0), - PI / 2)
	_container("dresser", Vector3(2.6, 0, -14.0), PI / 2)
	_sign("WARD B", Vector3(10.0, 2.4, -2.4), PI, 40)


	_solid(Vector3(12.0, 2.4, 1.0), Vector3(25.0, 1.2, -21.3), steel)
	for k in 5:
		for j in 3:
			_box(Vector3(1.9, 0.6, 0.05), Vector3(20.2 + k * 2.4, 0.4 + j * 0.75, -20.77), dark)
	_solid(Vector3(2.4, 0.9, 1.0), Vector3(25.0, 0.45, -13.0), steel)
	for k in 3:
		_box(Vector3(1.9, 0.3, 0.7), Vector3(21.0 + k * 0.4, 0.15, -7.0 + k * 1.1), _mat("bag", Color("141414"), 0.4))
	_container("stash", Vector3(30.5, 0, -6.0), 0.3)
	_sign("MORGUE", Vector3(25.0, 2.4, -2.4), PI, 40, Color("9fd0ff"))

	for p in [Vector3(-21, 4.2, 14), Vector3(1, 4.2, 14), Vector3(17, 4.2, 14), Vector3(27, 4.2, 14), 
			Vector3(-20, 4.2, 2), Vector3(0, 4.2, 2), Vector3(20, 4.2, 2), 
			Vector3(-25, 4.2, -12), Vector3(-13, 4.2, -12), Vector3(-3, 4.2, -12), Vector3(10, 4.2, -12), Vector3(25, 4.2, -12)]:
		_lamp(p, 1.0, 11.0)

	for p in [Vector3(-3, 0, 12), Vector3(6, 0, 15), Vector3(16, 0, 14), Vector3(27, 0, 13), Vector3(-26, 0, 2), 
			Vector3(-12, 0, 2), Vector3(8, 0, 2), Vector3(22, 0, 2), Vector3(-25, 0, -8), Vector3(-29, 0, -17), 
			Vector3(-13, 0, -7), Vector3(-3, 0, -15), Vector3(7, 0, -14), Vector3(13, 0, -14), Vector3(22, 0, -10), 
			Vector3(28, 0, -16), Vector3(30, 0, 2), Vector3(-6, 0, 8)]:
		_spot(p)
	_dress(steel, white, dark)





func _dress(steel: Material, white: Material, dark: Material) -> void :
	var chrome: = _mat("chrome", Color("b8bcc0"), 0.25, 0.9)
	var bag: = _mat("iv_bag", Color(0.85, 0.9, 0.8), 0.2)

	for p in [Vector3(-27.5, 0, 9.6), Vector3(-24.5, 0, 9.6)]:
		_model("furniture/chairDesk", p, PI, 1.0, Vector3(0.6, 1.0, 0.6), Color("26282a"))
	for p in [Vector3(-27.0, 1.16, 10.5), Vector3(-25.0, 1.16, 10.5), Vector3(-4.5, 1.16, 2.0)]:
		_model("station/computer-screen", p, PI, 0.45, Vector3(0.5, 0.4, 0.1), Color("1d1f22"))
	_model("furniture/chairDesk", Vector3(-4.0, 0, 3.2), 0.0, 1.0, Vector3(0.6, 1.0, 0.6), Color("26282a"))

	for k in 2:
		for j in 2:
			var c: = Vector3(25.0 + k * 4.0, 0, 11.0 + j * 5.0)
			for side in [[Vector3(0, 0, -0.9), 0.0], [Vector3(0, 0, 0.9), PI], [Vector3(-1.2, 0, 0), PI / 2], [Vector3(1.2, 0, 0), - PI / 2]]:
				_model("furniture/chair", c + side[0], side[1] + 0.2 * ((k + j) % 2), 0.95, Vector3(0.5, 0.9, 0.5), Color("6a4a2e"), false, Color(0.8, 0.78, 0.75))

	for k in 4:
		_iv(Vector3(-7.0 + k * 5.2 + 0.9, 0, 17.2), chrome, bag)
	for k in 3:
		for side in [0, 1]:
			var x: = 4.5 + k * 5.0
			var z: = -19.0 if side == 0 else -9.0
			_iv_bag(Vector3(x + 1.2, 0, z), chrome, bag)
			_monitor(Vector3(x - 1.1, 0, z + (-0.6 if side == 0 else 0.6)), steel, dark)

	for g in [[Vector3(14.0, 0, 0.5), 0.2], [Vector3(-28.0, 0, 3.0), -0.1]]:
		var b: = Basis(Vector3.UP, g[1])
		for sx: float in [-0.3, 0.3]:
			for sz: float in [-0.85, 0.85]:
				var mi: = _cyl(0.08, 0.05, g[0] + b * Vector3(sx, 0.08, sz), dark, Vector3(0, 0, PI / 2), 8)
				mi.basis = b * Basis(Vector3.FORWARD, PI / 2)
			var rail: = _box(Vector3(0.04, 0.04, 1.8), g[0] + b * Vector3(sx * 1.15, 1.05, 0), chrome)
			rail.basis = b
		dressing += 1

	_cyl(0.05, height - 3.3, Vector3(-25.0, 3.3 + (height - 3.3) / 2, -12.0), chrome)
	_box(Vector3(1.4, 0.06, 0.06), Vector3(-25.0, 3.3, -12.0), chrome)
	var spot: = SpotLight3D.new()
	spot.light_color = Color("fff6e0")
	spot.light_energy = 3.0
	spot.spot_range = 5.0
	spot.spot_angle = 35.0
	spot.shadow_enabled = false
	spot.position = Vector3(-25.0, 2.85, -12.0)
	spot.rotation = Vector3( - PI / 2, 0, 0)
	nav.add_child(spot)
	for p in [Vector3(-22.6, 0.92, -12.0), Vector3(-25.0, 1.02, -21.3), Vector3(-1.5, 0.97, -12.0), Vector3(-4.5, 0.97, -18.0)]:
		_tray(p, chrome, steel)

	for k in 5:
		for j in 3:
			_box(Vector3(0.5, 0.05, 0.05), Vector3(20.2 + k * 2.4, 0.55 + j * 0.75, -20.72), chrome)
			_box(Vector3(0.22, 0.12, 0.01), Vector3(20.75 + k * 2.4, 0.4 + j * 0.75, -20.74), _mat("tag", Color("d8cfb8"), 0.9))
	_box(Vector3(1.9, 0.08, 1.8), Vector3(22.6, 0.4, -19.9), steel)
	_box(Vector3(0.6, 0.25, 1.7), Vector3(22.6, 0.56, -19.9), white)
	dressing += 18

	_box(Vector3(30.0, 0.012, 0.25), Vector3(-15.0, 0.046, 0.6), _mat("stripe_red", Color("a32a22"), 0.6))
	_box(Vector3(30.0, 0.012, 0.25), Vector3(10.0, 0.046, -0.2), _mat("stripe_blue", Color("2a4fb3"), 0.6))
	_sign("< EMERGENCY", Vector3(-15.0, 1.8, 5.85), PI, 32, Color("ff6b5a"))
	_sign("WARD B >", Vector3(6.0, 1.8, -1.85), 0.0, 32, Color("9fd0ff"))
	_sign("NO SMOKING", Vector3(-30.0, 2.0, 5.85), PI, 28)
	_sign("SILENCE PLEASE", Vector3(10.0, 2.0, -21.8), 0.0, 28)
	dressing += 4


func _iv(at: Vector3, chrome: Material, bag: Material) -> void :
	_cyl(0.025, 1.9, at + Vector3(0, 0.95, 0), chrome, Vector3.ZERO, 6)
	_box(Vector3(0.5, 0.03, 0.03), at + Vector3(0, 1.9, 0), chrome)
	_box(Vector3(0.16, 0.24, 0.05), at + Vector3(0.18, 1.72, 0), bag)
	_box(Vector3(0.01, 0.6, 0.01), at + Vector3(0.18, 1.3, 0.02), bag)
	for k in 4:
		var a: = k * PI / 2
		_box(Vector3(0.3, 0.03, 0.03), at + Vector3(cos(a) * 0.15, 0.04, sin(a) * 0.15), chrome).rotation.y = - a
	dressing += 1



func _iv_bag(at: Vector3, chrome: Material, bag: Material) -> void :
	_box(Vector3(0.5, 0.03, 0.03), at + Vector3(0, 1.95, 0), chrome)
	_box(Vector3(0.16, 0.24, 0.05), at + Vector3(0.18, 1.78, 0), bag)
	_box(Vector3(0.01, 0.7, 0.01), at + Vector3(0.18, 1.32, 0.02), bag)
	dressing += 1


func _tray(at: Vector3, chrome: Material, steel: Material) -> void :
	_box(Vector3(0.5, 0.02, 0.35), at, steel)
	for k in 4:
		_box(Vector3(0.18, 0.012, 0.02), at + Vector3(-0.12 + k * 0.08, 0.015, -0.05 + (k % 2) * 0.1), chrome)
	dressing += 1


func _bed(at: Vector3, rot: float, sheet: Material, steel: Material) -> void :
	var b: = Basis(Vector3.UP, rot)
	_solid_rot(Vector3(1.0, 0.6, 2.1), at + Vector3(0, 0.3, 0), b, steel)
	_box_rot(Vector3(0.95, 0.15, 2.0), at + Vector3(0, 0.67, 0), b, sheet)
	_box_rot(Vector3(0.9, 0.12, 0.4), at + b * Vector3(0, 0.8, -0.75), b, sheet)


func _gurney(at: Vector3, rot: float, sheet: Material, steel: Material) -> void :
	var b: = Basis(Vector3.UP, rot)
	_solid_rot(Vector3(0.7, 0.85, 2.0), at + Vector3(0, 0.425, 0), b, steel, 0.1)
	_box_rot(Vector3(0.7, 0.1, 2.0), at + Vector3(0, 0.9, 0), b, sheet)


func _wheelchair(at: Vector3, steel: Material) -> void :
	_box(Vector3(0.6, 0.08, 0.6), at + Vector3(0, 0.5, 0), _mat("seat", Color("26282a"), 0.8))
	_box(Vector3(0.6, 0.6, 0.08), at + Vector3(0, 0.8, -0.3), _mat("seat", Color("26282a"), 0.8))
	for side in [-1, 1]:
		_cyl(0.3, 0.05, at + Vector3(side * 0.33, 0.3, 0), steel, Vector3(0, 0, PI / 2), 14)


func _waiting_chair(at: Vector3, steel: Material, seat: Material) -> void :
	_box(Vector3(0.5, 0.06, 0.5), at + Vector3(0, 0.45, 0), seat)
	_box(Vector3(0.5, 0.5, 0.06), at + Vector3(0, 0.72, 0.22), seat)
	_box(Vector3(0.05, 0.45, 0.05), at + Vector3(0, 0.22, 0), steel)


func _monitor(at: Vector3, steel: Material, dark: Material) -> void :
	_cyl(0.03, 1.4, at + Vector3(0, 0.7, 0), steel)
	_box(Vector3(0.5, 0.35, 0.1), at + Vector3(0, 1.5, 0), dark)
	_box(Vector3(0.42, 0.25, 0.02), at + Vector3(0, 1.5, -0.06), _glow("ecg", Color("39ff5a"), 1.2))


func _table(at: Vector3, top: Material, steel: Material) -> void :
	_solid(Vector3(1.8, 0.75, 1.0), at + Vector3(0, 0.375, 0), top, 0.1)
	_box(Vector3(1.8, 0.05, 1.0), at + Vector3(0, 0.75, 0), top)
	_cyl(0.05, 0.72, at + Vector3(0, 0.36, 0), steel)


func _box_rot(s: Vector3, pos: Vector3, b: Basis, m: Material) -> void :
	var mi: = _box(s, pos, m)
	mi.basis = b


func _solid_rot(s: Vector3, pos: Vector3, b: Basis, m: Material, visual_h: = -1.0) -> void :
	var mi: = _box(s if visual_h < 0 else Vector3(s.x, visual_h, s.z), pos if visual_h < 0 else Vector3(pos.x, visual_h / 2, pos.z), m)
	mi.basis = b
	var body: = StaticBody3D.new()
	body.collision_layer = 1
	body.position = pos
	body.basis = b
	var shape: = CollisionShape3D.new()
	var box: = BoxShape3D.new()
	box.size = s
	shape.shape = box
	body.add_child(shape)
	nav.add_child(body)
