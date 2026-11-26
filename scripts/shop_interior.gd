class_name ShopInterior
extends Node3D




const W: = 10.0
const D: = 10.0
const H: = 3.2
const COUNTER_Z: = -0.6
const MERCHANT_POS: = Vector3(1.3, 0, -1.6)

const MERCHANT_LOOK: = {"body": 0, "tone": 3, "hair": 3, "hair_color": 5, "eyes": 0, "shirt_color": 4, "pants_color": 2}

var merchant: GameCharacter
var camera_pos: = Vector3(-1.4, 1.9, 4.0)
var camera_target: = Vector3(-0.6, 1.35, -2.5)
var _display: Node3D
var _t: = 0.0
var _flicker: SpotLight3D


func build() -> void :

	var concrete: = _grimy(Color("3b3a36"), 0.95, 3.0, 11)
	var tile: = _grimy(Color("2a2622"), 0.8, 5.0, 12)
	var peg: = _grimy(Color("6b5132"), 0.9, 2.0, 13)
	var wood: = _grimy(Color("4a2f1c"), 0.7, 2.5, 14)
	var steel: = _mat(Color("1d1f22"), 0.35, 0.8)

	_box(Vector3(W, 0.1, D), Vector3(0, -0.05, 0), tile)
	_box(Vector3(W, 0.1, D), Vector3(0, H + 0.05, 0), concrete)
	_box(Vector3(W, H, 0.2), Vector3(0, H / 2, - D / 2), concrete)
	_box(Vector3(W, H, 0.2), Vector3(0, H / 2, D / 2), concrete)
	_box(Vector3(0.2, H, D), Vector3( - W / 2, H / 2, 0), concrete)
	_box(Vector3(0.2, H, D), Vector3(W / 2, H / 2, 0), concrete)


	_box(Vector3(7.5, 2.0, 0.05), Vector3(0, 1.75, - D / 2 + 0.13), peg)
	var long_guns: = ["rifle", "shotgun", "hunting_rifle", "smg", "rifle", "shotgun"]
	for i in long_guns.size():
		var g: = gun_model(long_guns[i])
		g.scale = Vector3.ONE * 1.6
		g.position = Vector3(-3.0 + i * 1.2, 2.35, - D / 2 + 0.2)
		g.rotation = Vector3(0, PI / 2, 0.12)
		add_child(g)
	for i in 8:
		var g: = gun_model("pistol" if i % 2 == 0 else "revolver")
		g.scale = Vector3.ONE * 1.6
		g.position = Vector3(-3.2 + i * 0.9, 1.35, - D / 2 + 0.2)
		g.rotation = Vector3(0, PI / 2, 0)
		add_child(g)


	for side in [-1, 1]:
		for shelf in 3:
			var y: = 0.5 + shelf * 0.6
			_box(Vector3(0.45, 0.04, 5.0), Vector3(side * (W / 2 - 0.35), y, -0.5), steel)
			for b in 9:
				var col: Color = [Color("7a5a1c"), Color("3c5a2a"), Color("6a2a1c")][(b + shelf) % 3]
				_box(Vector3(0.3, 0.22, 0.4), Vector3(side * (W / 2 - 0.35), y + 0.13, -2.7 + b * 0.55), _mat(col, 0.8))


	_box(Vector3(6.0, 0.9, 0.8), Vector3(0, 0.45, COUNTER_Z), wood)
	var glass: = _mat(Color(0.55, 0.5, 0.4, 0.4), 0.5, 0.0)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_box(Vector3(6.0, 0.04, 0.8), Vector3(0, 0.92, COUNTER_Z), glass)
	for i in 3:
		var g: = gun_model(["pistol", "revolver", "smg"][i])
		g.position = Vector3(-2.2 + i * 0.8, 0.8, COUNTER_Z)
		add_child(g)

	_box(Vector3(0.45, 0.3, 0.35), Vector3(2.4, 1.09, COUNTER_Z), steel)

	var sign: = Label3D.new()
	sign.text = "Guns · Supplies · Repairs"
	sign.font_size = 96
	sign.pixel_size = 0.004
	sign.modulate = Color("e6ad62")
	sign.outline_size = 0
	sign.shaded = false
	sign.position = Vector3(1.0, 2.95, - D / 2 + 0.15)
	add_child(sign)

	_add_dirt()

	for x in [-2.5, 0.0, 2.5]:
		var l: = SpotLight3D.new()
		l.position = Vector3(x, H - 0.1, -0.5)
		l.rotation_degrees = Vector3(-80, 0, 0)
		l.light_color = Color("ffd6a0")
		l.light_energy = 6.0
		l.spot_range = 6.0
		l.spot_angle = 50
		l.shadow_enabled = x == 0
		add_child(l)
		if x > 0:
			_flicker = l
	var fill: = OmniLight3D.new()
	fill.position = Vector3(-1.0, 2.2, 2.5)
	fill.light_color = Color("c9d4ff")
	fill.light_energy = 1.0
	fill.omni_range = 7.0
	add_child(fill)
	var neon: = OmniLight3D.new()
	neon.position = sign.position + Vector3(0, -0.2, 0.4)
	neon.light_color = Color("e6ad62")
	neon.light_energy = 0.7
	neon.omni_range = 3.5
	add_child(neon)

	merchant = GameCharacter.new()
	add_child(merchant)
	merchant.setup()
	merchant.apply_look(MERCHANT_LOOK)
	merchant.position = MERCHANT_POS
	merchant.rotation.y = -0.2


	var wash: = SpotLight3D.new()
	wash.position = Vector3(0, H - 0.2, -1.5)
	wash.rotation_degrees = Vector3(-35, 0, 0)
	wash.light_color = Color("ffe2b8")
	wash.light_energy = 5.0
	wash.spot_range = 5.0
	wash.spot_angle = 60
	add_child(wash)

	_display = Node3D.new()
	_display.position = Vector3(0.2, 1.15, COUNTER_Z)
	add_child(_display)



func show_item(id: String) -> void :
	for c in _display.get_children():
		c.queue_free()
	var it: = ShopStock.item(id)
	if it.is_empty():
		return
	var key: String = it.get("gun", id)
	var m: Node3D
	match it.kind:
		"supply":
			m = _box_node(Vector3(0.24, 0.24, 0.18), Color("89926d"))
		"gun", "upgrade":
			m = gun_model(key)
		"melee":
			m = _melee_model(key)
		"ammo":
			m = _box_node(Vector3(0.35, 0.2, 0.25), Color("7a5a1c"))
		"throwable":
			m = _throwable_model(id)
		"armor":
			m = _box_node(Vector3(0.5, 0.6, 0.18), Color("33402c"))
		"sell":
			m = _box_node(Vector3(0.22, 0.1, 0.16), Color("c9a33b"))
	m.scale = Vector3.ONE * 2.0
	_display.add_child(m)


func update(delta: float, reduced_flash: = false) -> void :
	_t += delta
	_display.rotation.y = _t * 0.8

	var s: = fmod(_t, 4.3)
	_flicker.light_energy = 0.4 if ( not reduced_flash and s > 3.6 and fmod(s * 13.0, 1.0) < 0.5) else 6.0



static func _grimy(c: Color, rough: float, scale: float, seed_: int) -> StandardMaterial3D:
	var m: = _mat(Color.WHITE, rough)
	var noise: = FastNoiseLite.new()
	noise.seed = seed_
	noise.frequency = 0.012
	noise.fractal_octaves = 5
	var tex: = NoiseTexture2D.new()
	tex.noise = noise
	tex.seamless = true
	tex.width = 256
	tex.height = 256
	var ramp: = Gradient.new()
	ramp.set_color(0, c.darkened(0.32))
	ramp.set_color(1, c.lightened(0.08))
	ramp.add_point(0.45, c.darkened(0.12))
	tex.color_ramp = ramp
	m.albedo_texture = tex
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * scale / 4.0
	return m



func _add_dirt() -> void :
	var rng: = RandomNumberGenerator.new()
	rng.seed = 7
	var stain: = _mat(Color(0.05, 0.04, 0.03, 0.55), 0.9)
	stain.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var blood: = _mat(Color(0.18, 0.02, 0.01, 0.6), 0.6)
	blood.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in 14:
		var d: = MeshInstance3D.new()
		var cyl: = CylinderMesh.new()
		var r: = rng.randf_range(0.2, 0.9)
		cyl.top_radius = r
		cyl.bottom_radius = r
		cyl.height = 0.004
		d.mesh = cyl
		d.material_override = blood if i % 5 == 0 else stain
		d.position = Vector3(rng.randf_range(-4.4, 4.4), 0.003 + i * 0.0005, rng.randf_range(-4.3, 4.4))
		d.scale = Vector3(1.0, 1.0, rng.randf_range(0.4, 1.0))
		d.rotation.y = rng.randf() * TAU
		add_child(d)

	for i in 9:
		var side: = i % 3
		var w: = rng.randf_range(0.2, 0.7)
		var h: = rng.randf_range(0.8, 2.2)
		var pos: = Vector3(rng.randf_range(-4.2, 4.2), H - h / 2, - D / 2 + 0.11)
		var size: = Vector3(w, h, 0.01)
		if side == 1:
			pos = Vector3( - W / 2 + 0.11, H - h / 2, rng.randf_range(-4.0, 4.0))
			size = Vector3(0.01, h, w)
		elif side == 2:
			pos = Vector3(W / 2 - 0.11, H - h / 2, rng.randf_range(-4.0, 4.0))
			size = Vector3(0.01, h, w)
		_box(size, pos, stain)

	var crack: = _mat(Color("141210"), 1.0)
	for i in 6:
		var m: = _mesh_box(Vector3(rng.randf_range(0.4, 1.2), 0.015, 0.01), Vector3(rng.randf_range(-4.0, 4.0), rng.randf_range(0.4, 2.9), - D / 2 + 0.11), crack, rng.randf_range(-0.8, 0.8))
		add_child(m)

	var card: = _grimy(Color("6e5433"), 0.95, 1.5, 21)
	for i in 7:
		var b: = _mesh_box(Vector3(rng.randf_range(0.3, 0.6), rng.randf_range(0.02, 0.35), rng.randf_range(0.3, 0.5)), 
			Vector3(rng.randf_range(-4.3, 4.3), 0.0, rng.randf_range(0.6, 4.3)), card, rng.randf_range(-0.2, 0.2))
		b.position.y = (b.mesh as BoxMesh).size.y / 2
		b.rotation.y = rng.randf() * TAU
		add_child(b)
	var tin: = _mat(Color("7c7a72"), 0.4, 0.8)
	var paper: = _mat(Color("bdb6a0"), 1.0)
	var bottle: = _mat(Color(0.2, 0.35, 0.15, 0.7), 0.1)
	bottle.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for i in 16:
		var n: = MeshInstance3D.new()
		var kind: = i % 3
		if kind == 0:
			var can: = CylinderMesh.new()
			can.top_radius = 0.035
			can.bottom_radius = 0.035
			can.height = 0.12
			n.mesh = can
			n.material_override = tin
			n.rotation = Vector3(PI / 2, rng.randf() * TAU, 0)
			n.position.y = 0.035
		elif kind == 1:
			var ball: = SphereMesh.new()
			ball.radius = 0.06
			ball.height = 0.1
			n.mesh = ball
			n.material_override = paper
			n.position.y = 0.04
		else:
			var bot: = CylinderMesh.new()
			bot.top_radius = 0.02
			bot.bottom_radius = 0.04
			bot.height = 0.28
			n.mesh = bot
			n.material_override = bottle
			n.rotation = Vector3(PI / 2, rng.randf() * TAU, 0)
			n.position.y = 0.04
		n.position.x = rng.randf_range(-4.5, 4.5)
		n.position.z = rng.randf_range(-0.1, 4.5)
		add_child(n)

	var brass: = _mat(Color("b08a3a"), 0.3, 0.9)
	for i in 30:
		var c: = MeshInstance3D.new()
		var shell: = CylinderMesh.new()
		shell.top_radius = 0.006
		shell.bottom_radius = 0.006
		shell.height = 0.03
		c.mesh = shell
		c.material_override = brass
		c.position = Vector3(rng.randf_range(-2.5, 2.5), 0.006, COUNTER_Z + rng.randf_range(0.5, 1.6))
		c.rotation = Vector3(PI / 2, rng.randf() * TAU, 0)
		add_child(c)
	for i in 10:
		var p: = _mesh_box(Vector3(0.11, 0.003, 0.28), Vector3(-0.6 + (i % 2) * 0.25, 0.004, 0.2 + i * 0.45), stain)
		add_child(p)

	var ceil: = _grimy(Color("8a857a"), 0.9, 1.0, 31)
	add_child(_mesh_box(Vector3(0.6, 0.02, 0.6), Vector3(-3.2, H - 0.35, 2.4), ceil, 0.6))


static func gun_model(id: String) -> Node3D:
	return ItemModels.gun(id)


static func _tube(length: float, radius: float, at: Vector3, material: Material) -> MeshInstance3D:
	var part: = MeshInstance3D.new()
	var mesh: = CylinderMesh.new()
	mesh.height = length
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.radial_segments = 8
	part.mesh = mesh
	part.material_override = material
	part.rotation.z = PI / 2
	part.position = at
	return part


static func _melee_model(id: String) -> Node3D:
	return ItemModels.melee(id)


static func _throwable_model(id: String) -> Node3D:
	var custom: = ItemModels.throwable(id)
	if custom:
		return custom
	var root: = Node3D.new()
	if id == "grenade":
		var m: = MeshInstance3D.new()
		var s: = SphereMesh.new()
		s.radius = 0.08
		s.height = 0.18
		m.mesh = s
		m.material_override = _mat(Color("3c4a2a"), 0.7)
		root.add_child(m)
		root.add_child(_mesh_box(Vector3(0.04, 0.05, 0.04), Vector3(0, 0.1, 0), _mat(Color("888888"), 0.4, 0.8)))
	else:
		var m: = MeshInstance3D.new()
		var c: = CylinderMesh.new()
		c.top_radius = 0.035
		c.bottom_radius = 0.07
		c.height = 0.3
		m.mesh = c
		var g: = _mat(Color(0.4, 0.6, 0.3, 0.7), 0.1)
		g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.material_override = g
		root.add_child(m)
		root.add_child(_mesh_box(Vector3(0.03, 0.1, 0.03), Vector3(0, 0.19, 0), _mat(Color("d8d0c0"), 0.9)))
	return root


static func _box_node(size: Vector3, c: Color) -> Node3D:
	var root: = Node3D.new()
	root.add_child(_mesh_box(size, Vector3.ZERO, _mat(c, 0.8)))
	return root


static func _mesh_box(size: Vector3, pos: Vector3, m: Material, tilt: = 0.0) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	var b: = BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.material_override = m
	mi.position = pos
	mi.rotation.z = tilt
	return mi


static func _mat(c: Color, rough: float, metal: = 0.0) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _box(size: Vector3, pos: Vector3, m: Material) -> void :
	add_child(_mesh_box(size, pos, m))
