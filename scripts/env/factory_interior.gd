class_name FactoryInterior
extends EnvInterior






const ROOMS: = ["loading_dock", "assembly", "storage", "lockers", "machine_shop", "office", "boiler_room"]


func _init() -> void :
	site = "factory"
	title = "Halvorsen Machine Works"
	stage = EnvInterior.STAGES[site]
	size = EnvInterior.SIZES[site]
	height = 7.0
	exit_local = Vector3(-26, 0, 21.5)
	zombie_count = 20


func _layout() -> void :
	var concrete: = _mat("concrete", Color("5d5b55"), 0.95, 0.0, true)
	var oily: = _mat("oily", Color("3a3936"), 0.9, 0.0, true)
	var sheet: = _mat("sheet", Color("6f746c"), 0.6, 0.3, true)
	var block: = _mat("block", Color("a39d8e"), 0.95, 0.0, true)
	var steel: = _mat("steel", Color("7c8186"), 0.4, 0.7)
	var dark: = _mat("dark", Color("1d1f22"), 0.4, 0.5)
	var yellow: = _mat("yellow", Color("c9a227"), 0.6)
	var orange: = _mat("orange", Color("c8641e"), 0.6)
	var rust: = _mat("rust", Color("6b3f22"), 0.8, 0.0, true)
	var wood: = _mat("pallet", Color("8a6a46"), 0.9)
	var belt: = _mat("belt", Color("222222"), 0.9)
	var hw: = size.x / 2
	var hd: = size.y / 2

	_room("loading_dock", Rect2(-35, 5, 18, 18), concrete)
	_room("assembly", Rect2(-17, -23, 34, 46), oily)
	_room("storage", Rect2(-35, -23, 18, 14), concrete)
	_room("lockers", Rect2(-35, -9, 18, 14), concrete)
	_room("machine_shop", Rect2(17, 5, 18, 18), oily)
	_room("office", Rect2(17, -9, 18, 14), concrete)
	_room("boiler_room", Rect2(17, -23, 18, 14), concrete)
	_solid(Vector3(size.x + THICK * 2, 0.2, size.y + THICK * 2), Vector3(0, -0.1, 0), concrete)

	_wall(Vector2( - hw, - hd), Vector2(hw, - hd), sheet, [], true)
	_wall(Vector2( - hw, hd), Vector2(hw, hd), sheet, [[-26.0, 5.0]])
	_wall(Vector2( - hw, - hd), Vector2( - hw, hd), sheet)
	_wall(Vector2(hw, - hd), Vector2(hw, hd), sheet, wing_gaps())
	_wall(Vector2(-17, - hd), Vector2(-17, hd), block, [[-16.0, 3.0], [-2.0, 2.0], [14.0, 5.0]])
	_wall(Vector2(17, - hd), Vector2(17, hd), block, [[-16.0, 2.0], [-2.0, 2.0], [14.0, 4.0]])
	_wall(Vector2( - hw, -9), Vector2(-17, -9), block, [[-26.0, 2.0]])
	_wall(Vector2( - hw, 5), Vector2(-17, 5), block, [[-26.0, 2.0]])
	_wall(Vector2(17, -9), Vector2(hw, -9), block)
	_wall(Vector2(17, 5), Vector2(hw, 5), block, [[26.0, 2.0]])


	_box(Vector3(5.0, 4.0, 0.1), Vector3(-26.0, 5.5, hd - 0.1), rust)
	for k in 8:
		_box(Vector3(5.0, 0.05, 0.12), Vector3(-26.0, 4.0 + k * 0.4, hd - 0.05), steel)
	_box(Vector3(5.0, 0.04, 2.0), Vector3(-26.0, 0.03, hd - 1.2), yellow)
	_forklift(Vector3(-31.0, 0, 12.0), 0.4, yellow, dark)
	for p in [Vector3(-21.0, 0, 18.0), Vector3(-21.0, 0, 15.6), Vector3(-33.0, 0, 19.0), Vector3(-24.0, 0, 8.0)]:
		_pallet(p, wood, _mat("crate", Color("7a5f3c"), 0.9))
	_container("shelf", Vector3(-34.3, 0, 7.5), PI / 2)
	_container("toolbox", Vector3(-18.0, 0, 21.0), PI)
	_sign("DOCK 1", Vector3(-26.0, 4.4, hd - 0.4), PI, 64, Color("f2c94c"))



	var kit_belt: = EnvAssets.has_model("factory/conveyor-long-stripe-sides")
	for x in [-9.0, 7.0]:
		if kit_belt:
			_collider(Vector3(1.6, 0.9, 36.0), Vector3(x, 0.45, -3.0))
			var piece: = EnvAssets.mesh("factory/conveyor-long-stripe-sides")
			var pa: = piece.get_aabb()
			var seg: = 3.0
			var s: = 1.6 / maxf(minf(pa.size.x, pa.size.z), 0.01)
			var along_x: = pa.size.x > pa.size.z
			for k in int(36.0 / seg):
				var mi: = MeshInstance3D.new()
				mi.mesh = piece
				var sz: = Vector3(s, 0.92 / maxf(pa.size.y, 0.01), seg / maxf(pa.size.x if along_x else pa.size.z, 0.01))
				var b: = Basis(Vector3.UP, PI / 2 if along_x else 0.0) * Basis.from_scale(Vector3(sz.z, sz.y, sz.x) if along_x else sz)
				var c: = Vector3(pa.position.x + pa.size.x / 2, pa.position.y, pa.position.z + pa.size.z / 2)
				mi.transform = Transform3D(b, Vector3(x, 0, -21.0 + seg * (k + 0.5)) - b * c)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				nav.add_child(mi)
			dressing += 1
		else:
			_solid(Vector3(1.6, 0.9, 36.0), Vector3(x, 0.45, -3.0), steel, 0.75)
			_box(Vector3(1.4, 0.06, 36.0), Vector3(x, 0.92, -3.0), belt)
		for k in 6:
			_box(Vector3(0.6, 0.4, 0.5), Vector3(x + (k % 2) * 0.2 - 0.1, 1.15, -18.0 + k * 6.0), _mat("part", Color("8d9094"), 0.4, 0.8))
		for z in [-14.0, 0.0, 12.0]:
			_press(Vector3(x + 2.6, 0, z), steel, orange, dark)
			_robot_arm(Vector3(x - 2.4, 0, z + 3.0), orange, dark, int(z) % 4 == 0)
	for z in [-20.0, -8.0, 4.0, 16.0]:
		for x in [-15.5, 15.5]:
			_solid(Vector3(0.3, height, 0.3), Vector3(x, height / 2, z), yellow, 3.0)
	_box(Vector3(30.0, 0.15, 1.2), Vector3(0, 4.5, -21.5), steel)
	_container("toolbox", Vector3(-1.0, 0, -21.5), 0.0)
	_container("shelf", Vector3(1.0, 0, 20.5), PI)
	_container("gun_locker", Vector3(15.8, 0, 20.5), - PI / 2)
	_box(Vector3(30.0, 0.02, 0.15), Vector3(0, 0.05, 19.0), yellow)
	_sign("LINE A", Vector3(-9.0, 3.0, 16.0), PI, 48, Color("f2c94c"))
	_sign("LINE B", Vector3(7.0, 3.0, 16.0), PI, 48, Color("f2c94c"))


	for z in [-20.5, -15.0]:
		_solid(Vector3(14.0, 2.6, 1.2), Vector3(-26.0, 1.3, z), steel, 2.0)
	_container("shelf", Vector3(-33.0, 0, -11.0), 0.0)
	_container("shelf", Vector3(-24.0, 0, -11.0), 0.0)


	for k in 8:
		_solid(Vector3(0.6, 1.9, 0.5), Vector3(-34.0 + k * 0.62, 0.95, -8.3), _mat("locker", Color("4a6a7a"), 0.5, 0.4))
	_container("dresser", Vector3(-28.4, 0, -8.4), 0.0)
	_solid(Vector3(2.4, 0.75, 1.2), Vector3(-25.0, 0.375, -2.0), wood, 0.75)
	_container("fridge", Vector3(-34.4, 0, 3.0), PI / 2)
	_solid(Vector3(1.0, 1.9, 0.8), Vector3(-18.2, 0.95, 3.0), _mat("vend", Color("a32a22"), 0.6))
	_sign("STAFF ONLY", Vector3(-26.0, 2.2, 4.6), PI, 36)


	for k in 2:
		_lathe(Vector3(22.0 + k * 7.0, 0, 9.0), steel, dark)
	_solid(Vector3(0.8, 2.0, 0.8), Vector3(32.5, 1.0, 14.0), dark)
	_solid(Vector3(3.0, 0.95, 1.2), Vector3(26.0, 0.475, 20.5), steel)
	_box(Vector3(0.3, 0.3, 0.3), Vector3(26.5, 1.1, 20.5), _glow("weld", Color("7fd8ff"), 3.0))
	_container("toolbox", Vector3(34.0, 0, 19.0), - PI / 2)
	_container("toolbox", Vector3(18.6, 0, 18.0), PI / 2)
	_sign("MACHINE SHOP", Vector3(26.0, 2.4, 5.4), PI, 40)


	for k in 2:
		_container("desk", Vector3(22.0 + k * 6.0, 0, -4.0), 0.0)
	_solid(Vector3(0.6, 1.4, 0.6), Vector3(34.4, 0.7, -7.0), steel)
	_solid(Vector3(0.6, 1.4, 0.6), Vector3(34.4, 0.7, -6.2), steel)
	_solid(Vector3(5.0, 1.3, 0.8), Vector3(30.5, 0.65, 4.3), dark)
	for k in 6:
		_box(Vector3(0.6, 0.4, 0.04), Vector3(28.3 + k * 0.88, 1.1, 3.88), _glow("panel%d" % (k % 3), [Color("39ff5a"), Color("ff6b5a"), Color("f2c94c")][k % 3], 1.0))
	_container("cabinet", Vector3(18.6, 0, -7.0), PI / 2)
	_sign("CONTROL", Vector3(30.5, 2.6, 4.6), PI, 40)


	for x in [22.0, 30.0]:
		_cyl(2.0, 4.0, Vector3(x, 2.0, -17.0), rust, Vector3.ZERO, 16)
		_collider(Vector3(4.0, 4.0, 4.0), Vector3(x, 2.0, -17.0))
		_cyl(0.25, height - 4.0, Vector3(x, 4.0 + (height - 4.0) / 2, -17.0), steel)
		_cyl(0.3, 0.1, Vector3(x, 2.0, -14.9), _mat("valve", Color("a32a22"), 0.5), Vector3(PI / 2, 0, 0))
	_cyl(0.2, 14.0, Vector3(26.0, 5.0, -22.0), steel, Vector3(0, 0, PI / 2))
	_container("toolbox", Vector3(34.0, 0, -11.0), - PI / 2)
	_sign("BOILER ROOM", Vector3(26.0, 2.4, -9.4), PI, 36)

	for p in [Vector3(-26, 6.5, 14), Vector3(-26, 6.5, -16), Vector3(-26, 6.5, -2), Vector3(-8, 6.5, -14), 
			Vector3(8, 6.5, -14), Vector3(-8, 6.5, 6), Vector3(8, 6.5, 6), Vector3(0, 6.5, 18), 
			Vector3(26, 6.5, 14), Vector3(26, 6.5, -2), Vector3(26, 6.5, -16)]:
		_lamp(p, 1.3, 14.0, Color("ffd9a0"))

	for p in [Vector3(-28, 0, 16), Vector3(-20, 0, 10), Vector3(-13, 0, -18), Vector3(-13, 0, 0), Vector3(-13, 0, 14), 
			Vector3(-1, 0, -16), Vector3(-1, 0, -4), Vector3(-1, 0, 8), Vector3(12, 0, -10), Vector3(12, 0, 6), 
			Vector3(12, 0, 18), Vector3(-30, 0, -12), Vector3(-22, 0, -18), Vector3(-30, 0, 0), Vector3(-22, 0, -5), 
			Vector3(22, 0, 15), Vector3(30, 0, 12), Vector3(24, 0, -1), Vector3(26, 0, -12), Vector3(33, 0, -20)]:
		_spot(p)
	_dress(steel, dark, yellow)





func _dress(steel: Material, dark: Material, yellow: Material) -> void :
	var drums: = [Vector3(-34.2, 0, -17.6), Vector3(-34.2, 0, -16.7), Vector3(-33.3, 0, -17.6), Vector3(-19.0, 0, 9.0), 
		Vector3(-19.0, 0, 10.0), Vector3(-19.9, 0, 9.5), Vector3(34.2, 0, -21.0), Vector3(33.3, 0, -21.6)]
	for i in drums.size():
		_model("survival/barrel", drums[i], i * 0.7, 1.0, Vector3(0.7, 1.0, 0.7), Color("2a4a6a"), false, 
			[Color(0.45, 0.55, 0.8), Color(0.85, 0.4, 0.35), Color(0.8, 0.75, 0.4)][i % 3])
	for x in [-9.0, 7.0]:
		_model("factory/hopper-high-square", Vector3(x, 0, -21.8), 0.0, 3.2, Vector3(1.6, 3.2, 1.2), Color("7c8186"))
	for k in 3:
		_model("factory/screen-panel-wide", Vector3(28.5 + k * 2.0, 1.3, 4.3), PI, 0.7, Vector3(1.2, 0.7, 0.1), Color("1d1f22"))
	_model("factory/lever-double", Vector3(-6.6, 0, 14.0), PI / 2, 1.1, Vector3(0.4, 1.1, 0.4), Color("c8641e"))
	_model("factory/lever-double", Vector3(9.4, 0, 14.0), - PI / 2, 1.1, Vector3(0.4, 1.1, 0.4), Color("c8641e"))
	for p in [[Vector3(-16.7, 1.6, -16.0), PI / 2], [Vector3(16.7, 1.6, -16.0), - PI / 2], [Vector3(-23.5, 1.5, 4.7), PI]]:
		_model("factory/warning-traffic", p[0], p[1], 0.8, Vector3(0.8, 0.8, 0.05), Color("f2c94c"))

	var chrome: = _mat("chrome", Color("b8bcc0"), 0.25, 0.9)
	for k in 8:
		_box(Vector3(0.04, 0.2, 0.04), Vector3(-33.8 + k * 0.62, 1.0, -8.03), chrome)
		for j in 3:
			_box(Vector3(0.4, 0.03, 0.01), Vector3(-34.0 + k * 0.62, 1.6 + j * 0.06, -8.04), dark)

	var fb: = Basis(Vector3.UP, 0.4)
	var f0: = Vector3(-31.0, 0, 12.0)
	_box(Vector3(0.6, 0.5, 0.5), f0 + fb * Vector3(0, 1.65, -0.5), dark).basis = fb
	for sx: float in [-0.6, 0.6]:
		for sz: float in [-0.8, 0.8]:
			var w: = _cyl(0.32, 0.25, f0 + fb * Vector3(sx * 1.2, 0.32, sz), dark, Vector3.ZERO, 10)
			w.basis = fb * Basis(Vector3.FORWARD, PI / 2)
			_box(Vector3(0.06, 0.8, 0.06), f0 + fb * Vector3(sx, 1.8, sz * 0.6 - 0.2), yellow).basis = fb
	dressing += 4


func _pallet(at: Vector3, wood: Material, crate: Material) -> void :
	if EnvAssets.has_model("urban/pallet") and EnvAssets.has_model("factory/box-large"):

		_collider(Vector3(1.6, 1.4, 1.2), at + Vector3(0, 0.7, 0))
		_model("urban/pallet", at, 0.0, 1.7, Vector3(1.7, 0.15, 1.3), Color("8a6a46"), true)
		_model("factory/box-large", at + Vector3(0, 0.15, 0), 0.1, 1.25, Vector3(1.6, 1.25, 1.2), Color("7a5f3c"))
		return
	_solid(Vector3(1.6, 1.4, 1.2), at + Vector3(0, 0.7, 0), crate)
	_box(Vector3(1.7, 0.15, 1.3), at + Vector3(0, 0.075, 0), wood)


func _forklift(at: Vector3, rot: float, body: Material, dark: Material) -> void :
	var root: = Node3D.new()
	root.position = at
	root.rotation.y = rot
	nav.add_child(root)
	for e in [[Vector3(1.4, 1.2, 2.2), Vector3(0, 0.8, 0), body], [Vector3(1.3, 0.08, 1.2), Vector3(0, 2.2, -0.2), dark], 
			[Vector3(0.1, 2.2, 0.1), Vector3(-0.55, 1.1, 1.1), dark], [Vector3(0.1, 2.2, 0.1), Vector3(0.55, 1.1, 1.1), dark], 
			[Vector3(0.15, 0.08, 1.2), Vector3(-0.35, 0.1, 1.8), dark], [Vector3(0.15, 0.08, 1.2), Vector3(0.35, 0.1, 1.8), dark]]:
		root.add_child(ShopInterior._mesh_box(e[0], e[1], e[2]))
	_collider(Vector3(1.8, 2.0, 2.8), at + Vector3(0, 1.0, 0))


func _press(at: Vector3, steel: Material, paint: Material, dark: Material) -> void :
	if EnvAssets.has_model("factory/machine"):

		_collider(Vector3(2.2, 3.2, 2.0), at + Vector3(0, 1.6, 0))
		_model("factory/machine", at, PI, 2.2, Vector3(2.2, 2.4, 2.0), Color("c8641e"), true)
		_model("factory/piston-square", at + Vector3(0, 2.0, 0), 0.0, 1.4, Vector3(0.8, 1.4, 0.8), Color("7c8186"))
		_box(Vector3(0.3, 0.3, 0.1), at + Vector3(0.7, 1.6, 1.02), _glow("estop", Color("ff3b2f"), 1.5))
		return
	_solid(Vector3(2.2, 3.2, 2.0), at + Vector3(0, 1.6, 0), paint, 2.4)
	_box(Vector3(1.6, 0.4, 1.6), at + Vector3(0, 1.1, 0.1), dark)
	_box(Vector3(0.3, 0.3, 0.1), at + Vector3(0.7, 1.6, 1.02), _glow("estop", Color("ff3b2f"), 1.5))


func _robot_arm(at: Vector3, paint: Material, dark: Material, alt: = false) -> void :
	_collider(Vector3(1.2, 2.0, 1.2), at + Vector3(0, 1.0, 0))
	var key: = "factory/robot-arm-b" if alt else "factory/robot-arm-a"
	if EnvAssets.has_model(key):

		_model(key, at, PI / 2, 2.6, Vector3(1.0, 2.6, 1.0), Color("c8641e"))
		return
	_cyl(0.6, 0.5, at + Vector3(0, 0.25, 0), dark)
	_cyl(0.2, 1.4, at + Vector3(0, 1.2, 0), paint)
	_cyl(0.16, 1.4, at + Vector3(0.5, 2.0, 0.3), paint, Vector3(0.6, 0, -0.9))
	_box(Vector3(0.3, 0.3, 0.3), at + Vector3(1.1, 2.3, 0.6), dark)


func _lathe(at: Vector3, steel: Material, dark: Material) -> void :
	_solid(Vector3(4.0, 1.0, 1.0), at + Vector3(0, 0.5, 0), dark)
	_box(Vector3(0.8, 0.6, 0.8), at + Vector3(-1.6, 1.3, 0), steel)
	_cyl(0.08, 2.6, at + Vector3(0.3, 1.2, 0), steel, Vector3(0, 0, PI / 2))
