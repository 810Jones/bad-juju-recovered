class_name Furniture
extends RefCounted






const SOLID: = [
	"counter", "counter_sink", "stove", "table", "couch", "armchair", "tv_stand", "coffee_table", 
	"bookshelf", "bed", "nightstand", "tub", "toilet", "vanity", "workbench", "metal_shelf", "washer", 
	"gondola", "checkout", "store_counter", "cooler", "pallet_stack", "car", "tire_stack", "oil_drums", 
	"gas_pump", "pillar", "fridge", "cabinet", "dresser", "desk", "gun_locker", 
]

const SLOT_FURNITURE: = {
	"fridge": "fridge", "cabinet": "cabinet", "dresser": "dresser", "desk": "desk", "toolbox": "toolbox", 
	"gun_locker": "gun_locker", "shelf": "metal_shelf", "stash": "stash", 
}


const HIGH: = "wall_high"


const OWN_UV: = "own_uv"

const BOOK_COLORS: = [Color("5a2420"), Color("2c3a4a"), Color("4a4a2a"), Color("6a5a3a"), Color("2a2a2a"), Color("7a6a50")]
const PRODUCTS: = ["product_a", "product_b", "product_c", "product_d", "product_e", "cardboard"]

static var _flat: = {}


static func build(kind: String) -> Node3D:
	var root: = Node3D.new()
	root.name = kind.to_pascal_case()
	match kind:
		"counter":
			_counter(root, false)
		"counter_sink":
			_counter(root, true)
		"stove":
			_stove(root)
		"upper_cabinets":
			_upper_cabinets(root)
		"table":
			_table(root)
		"chair":
			_chair(root)
		"chair_fallen":
			var chair: = Node3D.new()
			_chair(chair)
			chair.rotation.z = PI / 2
			chair.position.y = 0.23
			root.add_child(chair)
		"couch":
			_couch(root, 2.1)
		"armchair":
			_couch(root, 1.0)
		"tv_stand":
			_tv_stand(root)
		"coffee_table":
			_coffee_table(root)
		"bookshelf":
			_bookshelf(root)
		"bed":
			_bed(root)
		"nightstand":
			_nightstand(root)
		"tub":
			_tub(root)
		"toilet":
			_toilet(root)
		"vanity":
			_vanity(root)
		"workbench":
			_workbench(root)
		"metal_shelf":
			_metal_shelf(root)
		"washer":
			_washer(root)
		"rug":
			_rug(root)
		"boxes":
			_boxes(root)
		"gondola":
			_gondola(root)
		"checkout":
			_checkout(root)
		"store_counter":
			_store_counter(root)
		"cooler":
			_cooler(root)
		"pallet_stack":
			_pallet_stack(root)
		"car":
			_car(root)
		"tire_stack":
			_tire_stack(root)
		"oil_drums":
			_oil_drums(root)
		"gas_pump":
			_gas_pump(root)
		"canopy":
			_canopy(root)
		"pillar":
			_box(root, Vector3(0.4, 4.6, 0.4), Vector3(0, 2.3, 0), "block")
		"fridge":
			_fridge(root)
		"cabinet":
			_cabinet(root)
		"dresser":
			_dresser(root)
		"desk":
			_desk(root)
		"toolbox":
			_toolbox(root)
		"gun_locker":
			_gun_locker(root)
		"stash":
			_stash(root)
		_:
			push_error("Furniture: unknown kind '%s'" % kind)
	return root




static func _mat(m) -> Material:
	if m is Material:
		return m
	if m is Color:
		var key: String = m.to_html()
		if not _flat.has(key):
			var sm: = StandardMaterial3D.new()
			sm.albedo_color = m
			sm.roughness = 0.85
			_flat[key] = sm
		return _flat[key]
	return BuildingMaterials.get_mat(m)


static func _box(root: Node3D, size: Vector3, pos: Vector3, m, rot: = Vector3.ZERO) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	var b: = BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = _mat(m)
	mi.position = pos
	mi.rotation = rot
	root.add_child(mi)
	return mi


static func _cyl(root: Node3D, r: float, h: float, pos: Vector3, m, rot: = Vector3.ZERO) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	var c: = CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 12
	mi.mesh = c
	mi.material_override = _mat(m)
	mi.position = pos
	mi.rotation = rot
	root.add_child(mi)
	return mi




static func _counter(root: Node3D, sink: bool) -> void :
	_box(root, Vector3(1.2, 0.08, 0.56), Vector3(0, 0.04, -0.02), "black")
	_box(root, Vector3(1.2, 0.8, 0.6), Vector3(0, 0.48, 0), "wood_light")
	_box(root, Vector3(1.24, 0.04, 0.64), Vector3(0, 0.9, 0.01), "counter_top")
	_box(root, Vector3(0.01, 0.62, 0.01), Vector3(0, 0.42, 0.305), "trim_dark")
	for x in [-0.08, 0.08]:
		_box(root, Vector3(0.03, 0.1, 0.03), Vector3(x, 0.62, 0.31), "chrome")
	if sink:
		_box(root, Vector3(0.7, 0.02, 0.42), Vector3(0, 0.915, 0.02), "chrome")
		_box(root, Vector3(0.6, 0.02, 0.34), Vector3(0, 0.92, 0.02), "trim_dark")
		_cyl(root, 0.02, 0.3, Vector3(0, 1.05, -0.22), "chrome")
		_box(root, Vector3(0.03, 0.03, 0.18), Vector3(0, 1.19, -0.14), "chrome")


static func _stove(root: Node3D) -> void :
	_box(root, Vector3(0.76, 0.9, 0.62), Vector3(0, 0.45, 0), "enamel")
	_box(root, Vector3(0.76, 0.02, 0.62), Vector3(0, 0.91, 0), "black")
	for p in [Vector2(-0.18, -0.14), Vector2(0.18, -0.14), Vector2(-0.18, 0.14), Vector2(0.18, 0.14)]:
		_cyl(root, 0.09, 0.02, Vector3(p.x, 0.925, p.y), "trim_dark")
	_box(root, Vector3(0.6, 0.35, 0.01), Vector3(0, 0.45, 0.311), "screen")
	_box(root, Vector3(0.5, 0.03, 0.04), Vector3(0, 0.7, 0.33), "chrome")
	_box(root, Vector3(0.76, 0.2, 0.06), Vector3(0, 1.0, -0.28), "enamel")


static func _upper_cabinets(root: Node3D) -> void :

	for mi in [_box(root, Vector3(1.2, 0.7, 0.34), Vector3(0, 1.85, 0), "wood_light"), 
			_box(root, Vector3(0.01, 0.6, 0.01), Vector3(0, 1.85, 0.172), "trim_dark"), 
			_box(root, Vector3(0.56, 0.6, 0.01), Vector3(0.3, 1.85, 0.16), "black")]:
		mi.set_meta(HIGH, true)


static func _table(root: Node3D) -> void :
	_box(root, Vector3(1.6, 0.05, 0.9), Vector3(0, 0.75, 0), "wood_dark")
	for x in [-0.72, 0.72]:
		for z in [-0.38, 0.38]:
			_box(root, Vector3(0.06, 0.73, 0.06), Vector3(x, 0.365, z), "wood_dark")
	_box(root, Vector3(0.22, 0.01, 0.3), Vector3(-0.3, 0.78, 0.1), "paper", Vector3(0, 0.4, 0))
	_cyl(root, 0.04, 0.12, Vector3(0.4, 0.84, -0.1), "chrome")


static func _chair(root: Node3D) -> void :
	_box(root, Vector3(0.45, 0.05, 0.45), Vector3(0, 0.45, 0), "wood_dark")
	for x in [-0.19, 0.19]:
		for z in [-0.19, 0.19]:
			_box(root, Vector3(0.04, 0.45, 0.04), Vector3(x, 0.225, z), "wood_dark")
	_box(root, Vector3(0.45, 0.5, 0.04), Vector3(0, 0.72, -0.21), "wood_dark")




static func _couch(root: Node3D, w: float) -> void :
	_box(root, Vector3(w, 0.4, 0.9), Vector3(0, 0.22, 0), "fabric")
	var seats: = 2 if w > 1.5 else 1
	var sw: = (w - 0.4) / seats
	for i in seats:
		var cushion: = _box(root, Vector3(sw - 0.04, 0.16, 0.62), Vector3( - w / 2 + 0.2 + sw * (i + 0.5), 0.5, 0.08), "fabric")
		if i == 1:
			cushion.rotation = Vector3(0.08, 0.1, 0)
	_box(root, Vector3(w, 0.5, 0.22), Vector3(0, 0.65, -0.34), "fabric")
	for x in [ - w / 2 + 0.1, w / 2 - 0.1]:
		_box(root, Vector3(0.2, 0.6, 0.9), Vector3(x, 0.3, 0), "fabric")
	_box(root, Vector3(0.35, 0.01, 0.3), Vector3(w * 0.15, 0.585, 0.1), BuildingMaterials.stain(true))


static func _tv_stand(root: Node3D) -> void :
	_box(root, Vector3(1.5, 0.5, 0.45), Vector3(0, 0.25, 0), "wood_dark")
	_box(root, Vector3(1.4, 0.01, 0.01), Vector3(0, 0.3, 0.226), "trim_dark")
	_box(root, Vector3(0.72, 0.56, 0.5), Vector3(0.1, 0.78, -0.02), "black")
	_box(root, Vector3(0.56, 0.42, 0.01), Vector3(0.08, 0.8, 0.231), "screen")


static func _coffee_table(root: Node3D) -> void :
	_box(root, Vector3(1.1, 0.06, 0.6), Vector3(0, 0.4, 0), "wood_dark")
	for x in [-0.5, 0.5]:
		for z in [-0.25, 0.25]:
			_box(root, Vector3(0.05, 0.38, 0.05), Vector3(x, 0.19, z), "wood_dark")
	_box(root, Vector3(0.24, 0.02, 0.32), Vector3(-0.2, 0.44, 0.05), "paper", Vector3(0, -0.3, 0))
	_cyl(root, 0.035, 0.1, Vector3(0.3, 0.48, -0.1), "chrome")


static func _bookshelf(root: Node3D) -> void :
	var w: = 1.2
	var h: = 1.9
	var d: = 0.36
	_box(root, Vector3(w, h, 0.02), Vector3(0, h / 2, - d / 2 + 0.01), "wood_dark")
	for x in [ - w / 2 + 0.02, w / 2 - 0.02]:
		_box(root, Vector3(0.04, h, d), Vector3(x, h / 2, 0), "wood_dark")
	var rng: = RandomNumberGenerator.new()
	rng.seed = 41
	for s in 5:
		var y: = 0.04 + s * 0.44
		_box(root, Vector3(w, 0.03, d), Vector3(0, y, 0), "wood_dark")
		if s == 4:
			continue
		var x: = - w / 2 + 0.06
		while x < w / 2 - 0.1:
			var bw: = rng.randf_range(0.03, 0.06)
			var bh: = rng.randf_range(0.22, 0.34)

			if rng.randf() < 0.2:
				x += 0.1
				continue
			var lean: = 0.25 if rng.randf() < 0.1 else 0.0
			_box(root, Vector3(bw, bh, 0.24), Vector3(x + bw / 2, y + 0.015 + bh / 2, 0.02), BOOK_COLORS[rng.randi() % BOOK_COLORS.size()], Vector3(0, 0, lean))
			x += bw + 0.005




static func _bed(root: Node3D) -> void :
	_box(root, Vector3(1.6, 0.32, 2.1), Vector3(0, 0.16, 0), "wood_dark")
	_box(root, Vector3(1.66, 1.0, 0.08), Vector3(0, 0.5, -1.05), "wood_dark")
	_box(root, Vector3(1.5, 0.22, 2.0), Vector3(0, 0.43, 0.02), "mattress")
	_box(root, Vector3(1.54, 0.07, 1.25), Vector3(0, 0.56, 0.42), "fabric_blue", Vector3(0.02, 0.05, 0))
	for x in [-0.4, 0.4]:
		_box(root, Vector3(0.6, 0.12, 0.35), Vector3(x, 0.6, -0.78), "porcelain")
	_box(root, Vector3(0.6, 0.01, 0.5), Vector3(-0.3, 0.545, -0.3), BuildingMaterials.stain(true))


static func _nightstand(root: Node3D) -> void :
	_box(root, Vector3(0.5, 0.55, 0.4), Vector3(0, 0.275, 0), "wood_dark")
	_box(root, Vector3(0.44, 0.01, 0.01), Vector3(0, 0.4, 0.201), "trim_dark")
	_cyl(root, 0.07, 0.25, Vector3(0.08, 0.68, -0.05), "trim_dark")
	_cyl(root, 0.14, 0.16, Vector3(0.08, 0.86, -0.05), "paper")




static func _tub(root: Node3D) -> void :
	_box(root, Vector3(1.7, 0.55, 0.75), Vector3(0, 0.275, 0), "enamel")
	_box(root, Vector3(1.5, 0.02, 0.55), Vector3(0, 0.555, 0), "trim_dark")
	_box(root, Vector3(1.1, 0.01, 0.4), Vector3(0.1, 0.567, 0), BuildingMaterials.stain(false))
	_cyl(root, 0.025, 0.2, Vector3(-0.78, 0.65, 0), "chrome")


static func _toilet(root: Node3D) -> void :
	_box(root, Vector3(0.4, 0.4, 0.45), Vector3(0, 0.2, 0.08), "porcelain")
	_box(root, Vector3(0.36, 0.02, 0.38), Vector3(0, 0.41, 0.1), "trim_dark")
	_box(root, Vector3(0.46, 0.42, 0.2), Vector3(0, 0.55, -0.22), "porcelain")


static func _vanity(root: Node3D) -> void :
	_box(root, Vector3(0.8, 0.82, 0.5), Vector3(0, 0.41, 0), "wood_light")
	_box(root, Vector3(0.84, 0.04, 0.54), Vector3(0, 0.84, 0.01), "porcelain")
	_box(root, Vector3(0.4, 0.02, 0.3), Vector3(0, 0.855, 0.03), "trim_dark")
	_box(root, Vector3(0.01, 0.6, 0.01), Vector3(0, 0.4, 0.251), "trim_dark")
	_box(root, Vector3(0.6, 0.75, 0.03), Vector3(0, 1.5, -0.23), "chrome").set_meta(HIGH, true)





static func _workbench(root: Node3D) -> void :
	_box(root, Vector3(1.8, 0.06, 0.7), Vector3(0, 0.9, 0), "wood_light")
	for x in [-0.84, 0.84]:
		for z in [-0.3, 0.3]:
			_box(root, Vector3(0.05, 0.87, 0.05), Vector3(x, 0.435, z), "steel")
	_box(root, Vector3(1.7, 0.03, 0.6), Vector3(0, 0.25, 0), "wood_light")
	_box(root, Vector3(1.8, 0.9, 0.03), Vector3(0, 1.5, -0.34), "cardboard").set_meta(HIGH, true)
	for i in 5:
		_box(root, Vector3(0.04, 0.3, 0.02), Vector3(-0.7 + i * 0.35, 1.55, -0.31), "steel", Vector3(0, 0, 0.3 * (i % 2))).set_meta(HIGH, true)


static func _metal_shelf(root: Node3D) -> void :
	for x in [-0.58, 0.58]:
		for z in [-0.2, 0.2]:
			_box(root, Vector3(0.04, 1.8, 0.04), Vector3(x, 0.9, z), "steel")
	var rng: = RandomNumberGenerator.new()
	rng.seed = 17
	for s in 4:
		var y: = 0.1 + s * 0.55
		_box(root, Vector3(1.2, 0.03, 0.45), Vector3(0, y, 0), "steel")
		for i in 3:
			if rng.randf() < 0.35:
				continue
			var x: = -0.4 + i * 0.4
			if rng.randf() < 0.5:
				_cyl(root, 0.09, 0.2, Vector3(x, y + 0.115, 0), "steel_green")
			else:
				_box(root, Vector3(0.3, 0.22, 0.3), Vector3(x, y + 0.125, 0), "cardboard", Vector3(0, rng.randf_range(-0.3, 0.3), 0))


static func _washer(root: Node3D) -> void :
	_box(root, Vector3(0.68, 0.9, 0.65), Vector3(0, 0.45, 0), "enamel")
	_cyl(root, 0.2, 0.02, Vector3(0, 0.5, 0.33), "screen", Vector3(PI / 2, 0, 0))
	_box(root, Vector3(0.68, 0.12, 0.08), Vector3(0, 0.96, -0.29), "enamel")





static func _gondola(root: Node3D) -> void :
	_box(root, Vector3(2.4, 1.5, 0.08), Vector3(0, 0.75, 0), "steel")
	_box(root, Vector3(2.4, 0.12, 0.9), Vector3(0, 0.06, 0), "trim_dark")
	var rng: = RandomNumberGenerator.new()
	rng.seed = 5
	for side in [-1.0, 1.0]:
		for s in 3:
			var y: = 0.35 + s * 0.45
			_box(root, Vector3(2.4, 0.03, 0.4), Vector3(0, y, side * 0.24), "steel")
			var x: = -1.1
			while x < 1.0:
				var w: = rng.randf_range(0.25, 0.55)
				if rng.randf() < 0.35:
					x += w
					continue
				var h: = rng.randf_range(0.15, 0.3)
				_box(root, Vector3(w - 0.03, h, 0.3), Vector3(x + w / 2, y + 0.015 + h / 2, side * 0.25), PRODUCTS[rng.randi() % PRODUCTS.size()])
				x += w

	_box(root, Vector3(0.3, 0.2, 0.25), Vector3(0.6, 0.1, 0.75), "product_c", Vector3(0, 0.7, 0))
	_box(root, Vector3(0.25, 0.15, 0.2), Vector3(-0.8, 0.075, -0.7), "product_a", Vector3(0, -0.4, 0))


static func _checkout(root: Node3D) -> void :
	_box(root, Vector3(1.8, 0.9, 0.7), Vector3(0, 0.45, 0), "wood_light")
	_box(root, Vector3(1.84, 0.04, 0.74), Vector3(0, 0.92, 0), "counter_top")
	_box(root, Vector3(1.0, 0.02, 0.5), Vector3(-0.35, 0.95, 0), "black")
	_box(root, Vector3(0.4, 0.22, 0.35), Vector3(0.6, 1.05, -0.05), "trim_dark")
	_box(root, Vector3(0.36, 0.08, 0.3), Vector3(0.6, 1.2, 0.02), "screen", Vector3(-0.4, 0, 0))

	_box(root, Vector3(0.36, 0.08, 0.3), Vector3(0.6, 0.9, 0.3), "trim_dark")


static func _store_counter(root: Node3D) -> void :
	_box(root, Vector3(2.4, 1.0, 0.7), Vector3(0, 0.5, 0), "wood_dark")
	_box(root, Vector3(2.44, 0.04, 0.74), Vector3(0, 1.02, 0), "counter_top")
	_box(root, Vector3(2.3, 0.5, 0.02), Vector3(0, 0.55, 0.36), "trim")
	_box(root, Vector3(0.4, 0.22, 0.35), Vector3(-0.7, 1.15, -0.05), "trim_dark")
	_box(root, Vector3(0.3, 0.02, 0.4), Vector3(0.4, 1.05, 0), "paper", Vector3(0, 0.3, 0))



static func _cooler(root: Node3D) -> void :
	_box(root, Vector3(2.0, 2.0, 0.8), Vector3(0, 1.0, 0), "enamel")
	var glass: = _box(root, Vector3(1.9, 1.6, 0.02), Vector3(0, 1.05, 0.41), BuildingMaterials.glass())
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x in [-0.32, 0.32]:
		_box(root, Vector3(0.03, 1.6, 0.03), Vector3(x, 1.05, 0.42), "trim_dark")
	for s in 3:
		for i in 6:
			if (s + i) % 3 == 0:
				continue
			_cyl(root, 0.05, 0.22, Vector3(-0.8 + i * 0.32, 0.45 + s * 0.5, 0.2), PRODUCTS[(s * 2 + i) % 5])


static func _pallet_stack(root: Node3D) -> void :
	_box(root, Vector3(1.2, 0.14, 1.0), Vector3(0, 0.07, 0), "wood_light")
	_box(root, Vector3(1.1, 0.5, 0.9), Vector3(0, 0.39, 0), "cardboard")
	_box(root, Vector3(0.8, 0.4, 0.6), Vector3(-0.1, 0.84, 0.05), "cardboard", Vector3(0, 0.2, 0))
	_box(root, Vector3(1.12, 0.3, 0.92), Vector3(0, 0.45, 0), BuildingMaterials.glass())





static func _car(root: Node3D) -> void :
	_box(root, Vector3(1.8, 0.6, 4.2), Vector3(0, 0.55, 0), "car_paint")
	_box(root, Vector3(1.6, 0.5, 2.0), Vector3(0, 1.1, -0.3), "car_paint")
	_box(root, Vector3(1.5, 0.42, 0.02), Vector3(0, 1.1, 0.71), BuildingMaterials.glass(), Vector3(-0.5, 0, 0))
	_box(root, Vector3(1.7, 0.04, 1.2), Vector3(0, 1.25, 1.6), "car_paint", Vector3(-0.9, 0, 0))
	for p in [Vector2(-0.85, 1.35), Vector2(-0.85, -1.35), Vector2(0.85, 1.35)]:
		_cyl(root, 0.34, 0.24, Vector3(p.x, 0.34, p.y), "rubber", Vector3(0, 0, PI / 2))
	_box(root, Vector3(0.3, 0.3, 0.3), Vector3(0.85, 0.15, -1.35), "trim_dark")


static func _tire_stack(root: Node3D) -> void :
	for i in 4:
		_cyl(root, 0.34, 0.22, Vector3(0.02 * (i % 2), 0.11 + i * 0.22, 0), "rubber")


static func _oil_drums(root: Node3D) -> void :
	for p in [Vector2(-0.32, 0), Vector2(0.32, 0.05), Vector2(0, -0.5)]:
		_cyl(root, 0.29, 0.88, Vector3(p.x, 0.44, p.y), "steel_green")
	_box(root, Vector3(0.9, 0.01, 0.7), Vector3(0.1, 0.005, 0.5), BuildingMaterials.stain(false))


static func _gas_pump(root: Node3D) -> void :
	_box(root, Vector3(1.2, 0.2, 0.7), Vector3(0, 0.1, 0), "block")
	_box(root, Vector3(0.7, 1.6, 0.45), Vector3(0, 1.0, 0), "sign")
	_box(root, Vector3(0.5, 0.3, 0.02), Vector3(0, 1.45, 0.23), "screen")
	_box(root, Vector3(0.72, 0.2, 0.47), Vector3(0, 1.72, 0), "sign_red")
	_box(root, Vector3(0.06, 0.25, 0.1), Vector3(0.3, 0.9, 0.26), "black")
	_cyl(root, 0.02, 0.9, Vector3(0.45, 0.45, 0.3), "black", Vector3(0.4, 0, 0))



static func _canopy(root: Node3D) -> void :
	_box(root, Vector3(13.0, 0.5, 7.0), Vector3(0, 4.85, 0), "sign")
	_box(root, Vector3(13.1, 0.3, 7.1), Vector3(0, 4.7, 0), "sign_red")




static func _fridge(root: Node3D) -> void :
	_box(root, Vector3(0.85, 1.8, 0.72), Vector3(0, 0.9, 0), "enamel")
	_box(root, Vector3(0.86, 0.02, 0.02), Vector3(0, 1.22, 0.36), "trim_dark")
	_box(root, Vector3(0.04, 0.35, 0.05), Vector3(0.34, 1.45, 0.38), "chrome")
	_box(root, Vector3(0.04, 0.5, 0.05), Vector3(0.34, 0.85, 0.38), "chrome")

	_box(root, Vector3(0.5, 0.25, 0.01), Vector3(-0.1, 0.15, 0.362), BuildingMaterials.stain(false))



static func _cabinet(root: Node3D) -> void :
	_box(root, Vector3(0.8, 0.08, 0.4), Vector3(0, 0.04, -0.02), "black")
	_box(root, Vector3(0.8, 0.82, 0.45), Vector3(0, 0.49, 0), "wood_light")
	_box(root, Vector3(0.84, 0.04, 0.48), Vector3(0, 0.92, 0.01), "counter_top")
	_box(root, Vector3(0.01, 0.62, 0.01), Vector3(0, 0.44, 0.228), "trim_dark")
	for x in [-0.07, 0.07]:
		_box(root, Vector3(0.03, 0.1, 0.03), Vector3(x, 0.6, 0.235), "chrome")

	_box(root, Vector3(0.38, 0.62, 0.02), Vector3(0.52, 0.44, 0.35), "wood_light", Vector3(0, -1.1, 0))


static func _dresser(root: Node3D) -> void :
	_box(root, Vector3(1.2, 0.9, 0.5), Vector3(0, 0.45, 0), "wood_dark")
	for i in 3:
		var y: = 0.2 + i * 0.25
		_box(root, Vector3(1.14, 0.01, 0.01), Vector3(0, y + 0.12, 0.251), "trim_dark")
		for x in [-0.3, 0.3]:
			_box(root, Vector3(0.1, 0.03, 0.03), Vector3(x, y, 0.26), "chrome")

	_box(root, Vector3(1.1, 0.2, 0.45), Vector3(0, 0.7, 0.28), "wood_dark")
	_box(root, Vector3(1.0, 0.02, 0.4), Vector3(0, 0.8, 0.28), "fabric_blue")


static func _desk(root: Node3D) -> void :
	_box(root, Vector3(1.2, 0.05, 0.6), Vector3(0, 0.74, 0), "wood_light")
	_box(root, Vector3(0.4, 0.72, 0.58), Vector3(-0.38, 0.36, 0), "wood_light")
	for i in 3:
		_box(root, Vector3(0.36, 0.01, 0.01), Vector3(-0.38, 0.2 + i * 0.22, 0.291), "trim_dark")
	for z in [-0.26, 0.26]:
		_box(root, Vector3(0.05, 0.72, 0.05), Vector3(0.56, 0.36, z), "wood_light")
	_box(root, Vector3(0.3, 0.01, 0.22), Vector3(0.15, 0.77, 0.05), "paper", Vector3(0, 0.3, 0))
	_box(root, Vector3(0.24, 0.01, 0.3), Vector3(-0.2, 0.772, -0.05), "paper", Vector3(0, -0.2, 0))


static func _toolbox(root: Node3D) -> void :
	_box(root, Vector3(0.55, 0.26, 0.26), Vector3(0, 0.13, 0), "red")
	_box(root, Vector3(0.57, 0.03, 0.28), Vector3(0, 0.27, 0), "sign_red")
	_box(root, Vector3(0.3, 0.04, 0.04), Vector3(0, 0.31, 0), "black")


static func _gun_locker(root: Node3D) -> void :
	_box(root, Vector3(0.8, 1.8, 0.5), Vector3(0, 0.9, 0), "steel_green")
	_box(root, Vector3(0.01, 1.7, 0.01), Vector3(0, 0.9, 0.251), "black")
	_box(root, Vector3(0.04, 0.2, 0.04), Vector3(0.08, 1.0, 0.27), "chrome")
	_box(root, Vector3(0.12, 0.16, 0.02), Vector3(0.25, 1.25, 0.26), "black")



static func _stash(root: Node3D) -> void :
	_box(root, Vector3(0.9, 0.01, 0.36), Vector3(0, 0.002, 0), "black")
	_box(root, Vector3(0.9, 0.025, 0.17), Vector3(0, 0.012, -0.09), "wood_dark")
	_box(root, Vector3(0.9, 0.025, 0.17), Vector3(0.05, 0.05, 0.16), "wood_dark", Vector3(0.35, 0.08, 0))




static func _rug(root: Node3D) -> void :
	var m: StandardMaterial3D = BuildingMaterials.get_mat("rug").duplicate()
	m.uv1_scale = Vector3(1.0 / 2.4, 1.0, 1.0 / 1.6)
	m.uv1_offset = Vector3(0.5, 0, 0.5)
	_box(root, Vector3(2.4, 0.01, 1.6), Vector3(0, 0.005, 0), m).set_meta(OWN_UV, true)


static func _boxes(root: Node3D) -> void :
	_box(root, Vector3(0.5, 0.4, 0.4), Vector3(0, 0.2, 0), "cardboard", Vector3(0, 0.2, 0))
	_box(root, Vector3(0.4, 0.3, 0.35), Vector3(0.1, 0.55, 0.02), "cardboard", Vector3(0, -0.3, 0))
	_box(root, Vector3(0.45, 0.35, 0.4), Vector3(0.5, 0.175, 0.2), "cardboard", Vector3(0, 0.6, 0))
