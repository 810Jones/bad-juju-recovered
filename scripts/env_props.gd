class_name EnvProps






static var _mats: = {}


static func make(name: String) -> Node3D:
	var root: = Node3D.new()
	var kind: = name.get_slice("/", 0)
	var id: = name.get_slice("/", 1)
	match kind:
		"town":
			_house(root, id)
		"cars":
			_car_or_debris(root, id)
		_:
			_urban(root, id)
	return root




static func _mat(c: Color) -> StandardMaterial3D:
	var key: = c.to_html()
	if not _mats.has(key):
		var m: = StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.9
		_mats[key] = m
	return _mats[key]


static func _put(parent: Node3D, mesh: Mesh, c: Color, pos: Vector3, rot: = Vector3.ZERO) -> MeshInstance3D:
	mesh.material = _mat(c)
	var mi: = MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi



static func _box(parent: Node3D, size: Vector3, c: Color, at: Vector3, rot: = Vector3.ZERO) -> MeshInstance3D:
	var m: = BoxMesh.new()
	m.size = size
	return _put(parent, m, c, at + Vector3(0, size.y * 0.5, 0), rot)



static func _cyl(parent: Node3D, r: float, h: float, c: Color, at: Vector3, rot: = Vector3.ZERO, seg: = 10) -> MeshInstance3D:
	var m: = CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	var lift: = h * 0.5 if rot == Vector3.ZERO else 0.0
	return _put(parent, m, c, at + Vector3(0, lift, 0), rot)




const WALLS: = [Color("a89a86"), Color("8f8a7c"), Color("9c8672"), Color("7e8a8c"), Color("a08c78"), Color("8a7d70"), Color("b0a48e")]
const ROOFS: = [Color("5b4a42"), Color("4a4f52"), Color("62524a")]
const GLASS: = Color("2a3236")
const TRIM: = Color("6d655a")


static func _house(root: Node3D, id: String) -> void :
	var parts: = id.split("_")
	var stories: = int(parts[0].substr(0, 1))
	var variant: = parts[1] if parts.size() > 2 else ""
	if parts.size() > 3 and parts[2] == "2Doors":
		variant = "Wide2"
	var w: = 2.15
	var d: = 2.15
	var cx: = 0.0
	match variant:
		"Slim":
			w = 1.12
		"Wide":
			w = 3.83
			d = 2.26
		"Wide2":
			w = 6.83
			d = 2.26
		"Small":
			w = 1.91
			d = 1.97
		"Center", "Double":
			w = 2.42
		"Sidehouse":
			w = 3.47
			cx = -0.65
	if variant in ["Balcony", "Columns", "Stairs", "Sidehouse", "Center", "Double"] or variant == "" and stories >= 2 and parts[1] == "Mat":
		d = 2.5
	var h_story: = 0.88
	var h: = stories * h_story + (0.1 if stories == 1 else 0.0)
	if stories == 6:
		h = 7.5
	var wall: Color = WALLS[hash(id) % WALLS.size()]
	var roof: Color = ROOFS[hash(id + "r") % ROOFS.size()]
	_box(root, Vector3(w, h, d), wall, Vector3(cx, 0, 0))
	_box(root, Vector3(w + 0.06, 0.06, d + 0.06), TRIM, Vector3(cx, 0, 0))
	match variant:
		"GableRoof":
			var p: = PrismMesh.new()
			p.size = Vector3(w + 0.1, 0.5 if stories == 1 else 0.38, d + 0.1)
			_put(root, p, roof, Vector3(cx, h + p.size.y * 0.5, 0))
		"RoundRoof":
			var c: = _cyl(root, d * 0.5, w, roof, Vector3(cx, h, 0), Vector3(0, 0, PI / 2), 12)

			c.scale = Vector3(0.5, 1, 1)
		_:
			_box(root, Vector3(w + 0.08, 0.08, d + 0.08), roof, Vector3(cx, h, 0))
			_box(root, Vector3(w * 0.3, 0.12, d * 0.3), TRIM, Vector3(cx + w * 0.2, h + 0.08, - d * 0.15))

	var fz: = d * 0.5 + 0.01
	var cols: = maxi(1, int(round(w / 0.7)))
	for s in stories:
		for k in cols:
			var x: = cx - w * 0.5 + (k + 0.5) * w / cols
			if s == 0 and k == cols / 2:
				_box(root, Vector3(0.28, 0.6, 0.04), Color("4a3a30"), Vector3(x, 0.0, fz))
			else:
				_box(root, Vector3(0.3, 0.32, 0.04), GLASS, Vector3(x, s * h_story + 0.32, fz))
	match variant:
		"Sign":
			_box(root, Vector3(w * 0.8, 0.24, 0.06), Color("8c3a30"), Vector3(cx, 0.9, fz + 0.03))
		"Balcony":
			_box(root, Vector3(w, 0.05, 0.4), TRIM, Vector3(cx, h_story, d * 0.5 + 0.2))
			_box(root, Vector3(w, 0.22, 0.03), TRIM, Vector3(cx, h_story + 0.05, d * 0.5 + 0.39))
		"Columns":
			for sx in [-1, 1]:
				_cyl(root, 0.06, h_story, Color("b4aa98"), Vector3(cx + sx * (w * 0.5 - 0.1), 0, d * 0.5 + 0.2))
			_box(root, Vector3(w, 0.06, 0.4), TRIM, Vector3(cx, h_story, d * 0.5 + 0.2))
		"Stairs":
			for i in 4:
				_box(root, Vector3(0.4, 0.1 * (i + 1), 0.12), TRIM, Vector3(cx + w * 0.5 - 0.3, 0, d * 0.5 + 0.06 + (3 - i) * 0.12))




static func _wheel(parent: Node3D, x: float, z: float, r: float) -> void :
	_cyl(parent, r, 0.2, Color("1c1c1c"), Vector3(x, r, z), Vector3(0, 0, PI / 2), 10)


static func _car(root: Node3D, length: float, body: Color, cab_h: float, cab_len: float, cab_off: float) -> void :
	var w: = 1.5
	_box(root, Vector3(w, 0.5, length), body, Vector3(0, 0.18, 0))
	_box(root, Vector3(w - 0.1, cab_h, cab_len), body, Vector3(0, 0.68, cab_off))
	_box(root, Vector3(w - 0.06, cab_h * 0.55, cab_len - 0.12), GLASS, Vector3(0, 0.68 + cab_h * 0.25, cab_off))
	_box(root, Vector3(w - 0.1, 0.04, cab_len), body.darkened(0.2), Vector3(0, 0.68 + cab_h, cab_off))
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_wheel(root, sx * (w * 0.5 - 0.05), sz * (length * 0.5 - 0.5), 0.27)
	_box(root, Vector3(w, 0.14, 0.06), Color("2a2a2a"), Vector3(0, 0.12, length * 0.5))
	_box(root, Vector3(w, 0.14, 0.06), Color("2a2a2a"), Vector3(0, 0.12, - length * 0.5))


static func _car_or_debris(root: Node3D, id: String) -> void :
	match id:
		"sedan":
			_car(root, 2.55, Color("6a7a8a"), 0.42, 1.2, -0.1)
		"suv":
			_car(root, 2.7, Color("5a6a50"), 0.55, 1.7, -0.15)
		"taxi":
			_car(root, 2.75, Color("c9a227"), 0.45, 1.3, -0.1)
			_box(root, Vector3(0.4, 0.14, 0.2), Color("e8d9a0"), Vector3(0, 1.18, -0.1))
		"van":
			_car(root, 2.75, Color("8a8a84"), 0.7, 2.2, -0.2)
		"police":
			_car(root, 3.1, Color("e8e8e8"), 0.45, 1.4, -0.1)
			_box(root, Vector3(1.52, 0.2, 1.0), Color("1f2a44"), Vector3(0, 0.3, 0.9))
			_box(root, Vector3(0.9, 0.1, 0.18), Color("a02020"), Vector3(0, 1.16, -0.1))
		"ambulance":
			_car(root, 3.25, Color("d8d8d0"), 1.0, 2.1, -0.4)
			_box(root, Vector3(1.52, 0.18, 1.8), Color("a02020"), Vector3(0, 0.5, -0.4))
		"box":
			_box(root, Vector3(0.71, 0.71, 0.71), Color("8a6c48"), Vector3.ZERO)
		"cone":
			var m: = CylinderMesh.new()
			m.top_radius = 0.04
			m.bottom_radius = 0.2
			m.height = 0.6
			m.radial_segments = 8
			_put(root, m, Color("c8581c"), Vector3(0, 0.3, 0))
			_box(root, Vector3(0.48, 0.04, 0.48), Color("c8581c"), Vector3.ZERO)
		"debris-bumper":
			_box(root, Vector3(1.3, 0.18, 0.4), Color("4a4a4a"), Vector3(0, 0.1, 0), Vector3(0, 0.2, 0))
		"debris-door":
			_box(root, Vector3(0.12, 0.9, 0.8), Color("6a7a8a"), Vector3.ZERO, Vector3(0, 0.3, 0.25))
		"debris-tire":
			_cyl(root, 0.3, 0.35, Color("1c1c1c"), Vector3(0, 0.3, 0), Vector3(0, 0, PI / 2), 12)
		_:
			_box(root, Vector3(0.7, 0.7, 0.7), Color("808080"), Vector3.ZERO)




static func _urban(root: Node3D, id: String) -> void :
	match id:
		"detail-barrier-type-a", "detail-barrier-strong-type-a", "detail-barrier-strong-damaged":
			var strong: = id.begins_with("detail-barrier-strong")
			var s: = Vector3(0.66, 0.33, 0.25) if strong else Vector3(0.43, 0.4, 0.13)
			_box(root, s, Color("8a8a84"), Vector3.ZERO)
			for i in 3:
				_box(root, Vector3(s.x / 7, s.y * 0.3, s.z + 0.01), Color("c8581c"), Vector3((i - 1) * s.x * 0.3, s.y * 0.55, 0))
		"detail-bricks-type-a":
			for i in 6:
				_box(root, Vector3(0.26, 0.09, 0.13), Color("8a4a3a").darkened(0.05 * i), Vector3(-0.1 + (i % 2) * 0.2, (i / 4) * 0.1, -0.15 + (i % 3) * 0.15), Vector3(0, i * 0.4, 0))
		"detail-dumpster-closed", "detail-dumpster-open":
			_box(root, Vector3(0.6, 0.4, 0.45), Color("3d5a3d"), Vector3.ZERO)
			if id.ends_with("closed"):
				_box(root, Vector3(0.62, 0.05, 0.47), Color("2f472f"), Vector3(0, 0.4, 0))
			else:
				_box(root, Vector3(0.62, 0.05, 0.3), Color("2f472f"), Vector3(0, 0.44, -0.2), Vector3(-0.9, 0, 0))
				_box(root, Vector3(0.5, 0.08, 0.35), Color("2a2620"), Vector3(0, 0.39, 0.03))
			for sx in [-1, 1]:
				_cyl(root, 0.03, 0.06, Color("1c1c1c"), Vector3(sx * 0.25, -0.06, 0.2))
		"detail-light-single":
			_cyl(root, 0.025, 0.96, Color("55575a"), Vector3.ZERO, Vector3.ZERO, 6)
			_box(root, Vector3(0.05, 0.04, 0.26), Color("55575a"), Vector3(0, 0.94, -0.1))
			_box(root, Vector3(0.09, 0.04, 0.1), Color("c8c4a0"), Vector3(0, 0.9, -0.2))
		"detail-light-traffic":
			_cyl(root, 0.025, 1.0, Color("55575a"), Vector3.ZERO, Vector3.ZERO, 6)
			_box(root, Vector3(0.04, 0.04, 0.5), Color("55575a"), Vector3(0, 1.0, -0.27))
			_box(root, Vector3(0.16, 0.24, 0.1), Color("2a2a2a"), Vector3(0, 0.8, -0.5))
			_box(root, Vector3(0.1, 0.05, 0.02), Color("a02020"), Vector3(0, 0.95, -0.45))
		"pallet":
			for i in 3:
				_box(root, Vector3(1.0, 0.04, 0.2), Color("9a7a50"), Vector3(0, 0.11, -0.4 + i * 0.4))
				_box(root, Vector3(0.15, 0.1, 1.0), Color("8a6a44"), Vector3(-0.42 + i * 0.42, 0, 0))
		"planks":
			for i in 4:
				_box(root, Vector3(1.1 - i * 0.1, 0.025, 0.13), Color("8a6a44").darkened(0.06 * i), Vector3(0, i * 0.026, -0.2 + i * 0.13), Vector3(0, (i - 1.5) * 0.12, 0))
		"tree-large":
			_cyl(root, 0.07, 1.0, Color("4b4034"), Vector3.ZERO, Vector3.ZERO, 7)
			for i in 5:
				var a: = i * TAU / 5.0
				_box(root, Vector3(0.04, 0.55, 0.04), Color("4b4034"), Vector3(cos(a) * 0.12, 0.85, sin(a) * 0.12), Vector3(sin(a) * 0.9, 0, - cos(a) * 0.9))
		"tree-small":
			for i in 4:
				var a: = i * TAU / 4.0
				_box(root, Vector3(0.03, 0.3, 0.03), Color("4b4034"), Vector3(cos(a) * 0.1, 0, sin(a) * 0.1), Vector3(sin(a) * 0.6, 0, - cos(a) * 0.6))
		"truck-green", "truck-grey-cargo":
			var cargo: = id.ends_with("cargo")
			var body: = Color("8a8e90") if cargo else Color("4a5a3a")
			var length: = 1.17 if cargo else 1.64
			_box(root, Vector3(0.7, 0.14, length), Color("2a2a2a"), Vector3(0, 0.08, 0))
			_box(root, Vector3(0.76, 0.36, 0.4), body, Vector3(0, 0.22, - length * 0.5 + 0.22))
			_box(root, Vector3(0.7, 0.14, 0.04), GLASS, Vector3(0, 0.45, - length * 0.5 + 0.02))
			if cargo:
				_box(root, Vector3(0.83, 0.5, 0.7), Color("b0b4b6"), Vector3(0, 0.22, 0.2))
			else:
				_box(root, Vector3(0.8, 0.14, 1.0), body.darkened(0.15), Vector3(0, 0.22, 0.3))
			for sx in [-1, 1]:
				for sz in [-1, 1]:
					_cyl(root, 0.1, 0.1, Color("1c1c1c"), Vector3(sx * 0.36, 0.1, sz * (length * 0.5 - 0.25)), Vector3(0, 0, PI / 2), 8)
		"wall-broken-type-a", "wall-broken-type-b":
			var hgt: = 0.4 if id.ends_with("a") else 0.5
			_box(root, Vector3(1.0, hgt * 0.6, 0.07), Color("8f8a7c"), Vector3.ZERO)
			_box(root, Vector3(0.45, hgt, 0.07), Color("8f8a7c"), Vector3(-0.27, 0, 0))
			_box(root, Vector3(0.2, hgt * 0.8, 0.07), Color("8f8a7c"), Vector3(0.38, 0, 0))
		"wall-fence":
			_box(root, Vector3(1.0, 0.03, 0.05), Color("7a7468"), Vector3(0, 0.12, 0))
			_box(root, Vector3(1.0, 0.03, 0.05), Color("7a7468"), Vector3(0, 0.35, 0))
			for i in 9:
				_box(root, Vector3(0.05, 0.5, 0.04), Color("8a8478"), Vector3(-0.46 + i * 0.115, 0, 0))
		_:
			_box(root, Vector3(0.5, 0.5, 0.5), Color("808080"), Vector3.ZERO)
