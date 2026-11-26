class_name WarehouseInterior
extends Node3D






const STAGE: = Vector3(3000, 0, 0)
const W: = 30.0
const D: = 20.0
const H: = 6.0
const THICK: = 0.3

const NEAR_WALL_H: = 1.0
const EXIT: = Vector3(-13.5, 0, 0)
const EXIT_RANGE: = 3.0
const ZOMBIES: = 20
const SHELF_ROWS: = [-5.0, 1.0, 7.0]
const SHELF_Z: = Vector2(-7.0, 5.0)
const SHELF_DEPTH: = 1.2

const SHELF_H: = 2.2
const SHELF_STEP: = 0.68


const CONTAINERS: = [
	[-6.3, -4.0, "shelf", - PI / 2], [-3.7, 2.0, "cabinet", PI / 2], [-0.3, -5.0, "toolbox", - PI / 2], 
	[2.3, 0.0, "shelf", PI / 2], [-0.3, 4.0, "cabinet", - PI / 2], [5.7, -2.0, "shelf", - PI / 2], 
	[8.3, 3.0, "toolbox", PI / 2], [14.2, -6.0, "cabinet", - PI / 2], [14.2, 5.0, "shelf", - PI / 2], 
	[-12.0, -9.2, "toolbox", 0.0], 
]

var nav: NavigationRegion3D
var markers: Array[LootMarker] = []


func build() -> void :
	nav = NavigationRegion3D.new()
	nav.name = "Nav"
	nav.position = STAGE
	var nm: = NavigationMesh.new()
	nm.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nm.geometry_collision_mask = 1
	nm.cell_size = 0.1
	nm.cell_height = 0.25
	nm.agent_radius = 0.4
	nm.agent_height = 2.0
	nm.agent_max_climb = 0.5

	nm.filter_baking_aabb = AABB(Vector3( - W / 2, -1.0, - D / 2), Vector3(W, 2.0, D))
	nav.navigation_mesh = nm
	add_child(nav)

	var concrete: = ShopInterior._grimy(Color("3a3936"), 0.95, 2.0, 21)
	var floor_mat: = ShopInterior._grimy(Color("2c2a27"), 0.9, 6.0, 22)
	var sheet: = ShopInterior._grimy(Color("4a4d4f"), 0.6, 3.0, 23)
	var rust: = ShopInterior._grimy(Color("6b3f22"), 0.8, 2.0, 24)
	var steel: = ShopInterior._mat(Color("1d1f22"), 0.4, 0.7)
	var cardboard: = [ShopInterior._mat(Color("7a5f3c"), 0.9), ShopInterior._mat(Color("5e4a30"), 0.9), ShopInterior._mat(Color("8a7048"), 0.9)]


	_solid(Vector3(W + THICK * 2, 0.2, D + THICK * 2), Vector3(0, -0.1, 0), floor_mat)
	_solid(Vector3(W + THICK * 2, H, THICK), Vector3(0, H / 2, - D / 2 - THICK / 2), sheet)
	_solid(Vector3(THICK, H, D), Vector3( - W / 2 - THICK / 2, H / 2, 0), sheet)
	_solid(Vector3(THICK, H, D), Vector3(W / 2 + THICK / 2, H / 2, 0), sheet)
	_solid(Vector3(W + THICK * 2, H, THICK), Vector3(0, H / 2, D / 2 + THICK / 2), concrete, NEAR_WALL_H)

	_box(Vector3(W, 0.6, 0.05), Vector3(0, 0.3, - D / 2 + 0.03), rust)

	for x in SHELF_ROWS:
		_shelf_row(x, steel, cardboard)


	_box(Vector3(0.08, 2.8, 3.0), Vector3( - W / 2 + 0.04, 1.4, EXIT.z), rust)
	for i in 7:
		_box(Vector3(0.1, 0.04, 3.0), Vector3( - W / 2 + 0.09, 0.3 + i * 0.4, EXIT.z), steel)
	_lamp(Vector3( - W / 2 + 0.6, 3.4, EXIT.z), 1.6, 7.0)

	_locked_door(Vector3(10.0, 0, - D / 2), steel, rust)

	for p in [Vector3(-9, 4.8, -3), Vector3(-2, 4.8, 3), Vector3(4, 4.8, -4), Vector3(11, 4.8, 2)]:
		_lamp(p, 1.1, 10.0)

	for c in CONTAINERS:
		var at: Vector3 = STAGE + Vector3(c[0], 0, c[1])
		var m: = LootMarker.new()
		m.tier = "rare"
		m.theme = c[2]
		m.position = at
		add_child(m)
		m.set_theme(c[2])
		var prop: = ContainerProps.build(c[2])
		prop.position = at
		prop.rotation.y = c[3]
		prop.set_meta("full_scale", 1.0)
		add_child(prop)
		m.prop = prop
		markers.append(m)



func get_exit_point() -> Vector3:
	return STAGE + EXIT


func near_exit(pos: Vector3) -> bool:
	return pos.distance_to(get_exit_point()) < EXIT_RANGE



func zombie_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for x in [-2.0, 4.0, 10.0, 13.0]:
		for z in [-8.5, -4.0, 0.0, 4.0, 8.5]:
			out.append(STAGE + Vector3(x, 0, z))
	return out


static func contains(pos: Vector3) -> bool:
	var local: = pos - STAGE
	return absf(local.x) <= W / 2 + 1.0 and absf(local.z) <= D / 2 + 1.0



func _shelf_row(x: float, steel: Material, cardboard: Array) -> void :
	var length: = SHELF_Z.y - SHELF_Z.x
	var mid: = (SHELF_Z.x + SHELF_Z.y) / 2
	_collider(Vector3(SHELF_DEPTH, SHELF_H, length), Vector3(x, SHELF_H / 2, mid))
	for k in 5:
		var z: = SHELF_Z.x + k * length / 4
		for side in [-1, 1]:
			_box(Vector3(0.08, SHELF_H, 0.08), Vector3(x + side * (SHELF_DEPTH / 2 - 0.04), SHELF_H / 2, z), steel)
	for level in 4:
		var y: = 0.15 + level * SHELF_STEP
		_box(Vector3(SHELF_DEPTH, 0.05, length), Vector3(x, y, mid), steel)
		if level == 3:
			continue
		var n: = 0
		var z: = SHELF_Z.x + 0.4
		while z < SHELF_Z.y - 0.5:

			var size: = Vector3(0.9, 0.3 + float((n * 7 + level * 3 + int(x)) % 4) * 0.08, 0.6 + float((n + level) % 3) * 0.15)
			if (n * 5 + level * 2 + int(x)) % 4 != 0:
				_box(size, Vector3(x, y + 0.025 + size.y / 2, z + size.z / 2), cardboard[(n + level) % cardboard.size()])
			z += size.z + 0.25
			n += 1



func _locked_door(at: Vector3, steel: Material, rust: Material) -> void :
	var door: = Node3D.new()
	door.name = "LockedDoor"
	door.position = at
	nav.add_child(door)
	for e in [
			[Vector3(2.8, 3.2, 0.12), Vector3(0, 1.6, 0.06), steel], 
			[Vector3(2.4, 2.9, 0.08), Vector3(0, 1.45, 0.14), rust], 
			[Vector3(3.2, 0.2, 0.14), Vector3(0, 1.35, 0.25), steel], 
			[Vector3(0.12, 0.3, 0.12), Vector3(-1.45, 1.35, 0.3), steel], 
			[Vector3(0.12, 0.3, 0.12), Vector3(1.45, 1.35, 0.3), steel], 
			[Vector3(0.24, 0.28, 0.1), Vector3(0.0, 1.12, 0.36), ShopInterior._mat(Color("a8892f"), 0.35, 0.8)], 
			[Vector3(0.14, 0.12, 0.04), Vector3(0.0, 1.31, 0.36), steel]]:
		door.add_child(ShopInterior._mesh_box(e[0], e[1], e[2]))



func _lamp(pos: Vector3, energy: float, reach: float) -> void :
	var glow: = ShopInterior._mat(Color("ffd9a0"), 0.5)
	glow.emission_enabled = true
	glow.emission = Color("ffc070")
	glow.emission_energy_multiplier = 2.0
	_box(Vector3(0.03, H - pos.y, 0.03), Vector3(pos.x, (H + pos.y) / 2, pos.z), ShopInterior._mat(Color("111111"), 0.9))
	_box(Vector3(0.5, 0.12, 0.5), pos + Vector3(0, 0.1, 0), ShopInterior._mat(Color("2a2d2a"), 0.6, 0.6))
	_box(Vector3(0.16, 0.16, 0.16), pos, glow)
	var light: = OmniLight3D.new()
	light.light_color = Color("ffcf8f")
	light.light_energy = energy
	light.omni_range = reach
	light.position = pos + Vector3(0, -0.2, 0)
	nav.add_child(light)



func _box(size: Vector3, pos: Vector3, m: Material) -> void :
	nav.add_child(ShopInterior._mesh_box(size, pos, m))



func _solid(size: Vector3, pos: Vector3, m: Material, visual_h: = -1.0) -> void :
	if visual_h > 0:
		_box(Vector3(size.x, visual_h, size.z), Vector3(pos.x, visual_h / 2, pos.z), m)
	else:
		_box(size, pos, m)
	_collider(size, pos)


func _collider(size: Vector3, pos: Vector3) -> void :
	var body: = StaticBody3D.new()
	body.collision_layer = 1
	body.position = pos
	var shape: = CollisionShape3D.new()
	var box: = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	nav.add_child(body)
