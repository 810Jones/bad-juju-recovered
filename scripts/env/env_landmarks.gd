class_name EnvLandmarks
extends RefCounted








const LANDMARKS: = [
	["mall", "RIVERSIDE MALL", Rect2(150, -310, 140, 60), 12.0, Color("8a8478"), Color("3a3936")], 
	["bowling", "STRIKE ZONE LANES", Rect2(275, 5, 50, 70), 9.0, Color("6a3a5a"), Color("2a2622")], 
	["aquarium", "BLUE HARBOR AQUARIUM", Rect2(155, 245, 90, 50), 11.0, Color("3e6a8a"), Color("23384a")], 
]
const WATER_TOWER: = Vector3(60, 0, -110)
const MALL_LOT: = Rect2(150, -245, 140, 40)



const SHELL_SKIN: = {"hospital": "wall_store", "factory": "metal_siding", "police": "brick", "mall": "block", 
	"bowling": "brick", "aquarium": "siding_blue"}
const SKIN_TINT: = {"hospital": Color("e4e2da"), "factory": Color("b9bdb4"), "police": Color("c8c0b8"), "mall": Color("d6d0c4"), 
	"bowling": Color("b89aa8"), "aquarium": Color("a8c0d0")}


static func build(world: World) -> Node3D:
	var root: = Node3D.new()
	root.name = "Landmarks"
	for s in EnvLayout.SITES:
		_site_shell(world, root, s)
	for l in LANDMARKS:
		_block(world, root, l[2], l[3], l[4], l[5], l[1], l[0])
	_mall_lot(root)
	_bowling_pin(root)
	_aquarium_dome(root)
	_water_tower(world, root)
	return root


static func _site_shell(world: World, root: Node3D, site: String) -> void :
	var s: Dictionary = EnvLayout.SITES[site]
	var r: Rect2 = s.rect
	var door: Vector3 = s.door


	var landmark: = LANDMARKS.any( func(l): return l[0] == site)
	if landmark:
		_entrance(root, door)
		return
	var tall: = 14.0 if site == "hospital" else (8.0 if site == "police" else 10.0)
	var wall: = Color("d6d2c6") if site == "hospital" else (Color("56637a") if site == "police" else Color("6f746c"))
	var roof: = Color("4a4d4f") if site == "hospital" else Color("2e2c2a")
	_block(world, root, r, tall, wall, roof, s.title.to_upper(), site)
	if site == "police":
		_entrance(root, door)

		_mesh(root, Vector3(3.0, 0.4, 0.6), Vector3(door.x - 0.8, tall + 0.6, r.end.y - 1.0), Color("b3261e"))
		_mesh(root, Vector3(1.6, 0.4, 0.6), Vector3(door.x + 1.5, tall + 0.6, r.end.y - 1.0), Color("2a4fb3"))
		_mesh(root, Vector3(0.15, 9.0, 0.15), Vector3(r.end.x - 4.0, 4.5, r.end.y + 3.0), Color("bdb6a0"))
		_mesh(root, Vector3(1.8, 1.1, 0.05), Vector3(r.end.x - 3.0, 8.3, r.end.y + 3.0), Color("8a2a24"))
		return
	_entrance(root, door)
	if site == "hospital":
		_mesh(root, Vector3(3.0, 0.8, 0.2), Vector3(r.get_center().x + 20, tall - 3.0, r.end.y + 0.15), Color("b3261e"))
		_mesh(root, Vector3(0.8, 3.0, 0.2), Vector3(r.get_center().x + 20, tall - 3.0, r.end.y + 0.15), Color("b3261e"))
	else:
		for k in 2:
			var stack: = MeshInstance3D.new()
			var cm: = CylinderMesh.new()
			cm.top_radius = 1.2
			cm.bottom_radius = 1.5
			cm.height = 14.0
			cm.material = EnvNature._flat(Color("6b3f22"))
			stack.mesh = cm
			stack.position = Vector3(r.position.x + 12 + k * 8, tall + 7.0, r.get_center().y - 8)
			root.add_child(stack)



static func _entrance(root: Node3D, door: Vector3) -> void :
	_mesh(root, Vector3(4.0, 3.0, 0.2), door + Vector3(0, 1.5, -0.4), Color("101214"))
	_mesh(root, Vector3(6.0, 0.25, 3.0), door + Vector3(0, 3.4, 0.8), Color("2a2622"))
	var lamp: = OmniLight3D.new()
	lamp.light_color = Color("ffd9a0")
	lamp.light_energy = 1.4
	lamp.omni_range = 10
	lamp.position = door + Vector3(0, 3.0, 1.5)
	root.add_child(lamp)



static func _block(world: World, root: Node3D, r: Rect2, h: float, wall: Color, roof: Color, title: String, site: = "") -> void :
	var c: = r.get_center()
	var body_mesh: = _mesh(root, Vector3(r.size.x, h, r.size.y), Vector3(c.x, h / 2, c.y), wall)
	_mesh(root, Vector3(r.size.x + 0.6, 0.4, r.size.y + 0.6), Vector3(c.x, h + 0.2, c.y), roof)
	if SHELL_SKIN.has(site):

		var skin: StandardMaterial3D = BuildingMaterials.get_mat(SHELL_SKIN[site]).duplicate()
		skin.albedo_color = SKIN_TINT[site]
		body_mesh.material_override = skin
		_windows(root, r, h)
		EnvShells.dress(root, site, r, h)
	else:

		for y in range(3, int(h) - 1, 4):
			_mesh(root, Vector3(r.size.x - 4.0, 1.0, 0.1), Vector3(c.x, y, r.end.y + 0.05), Color("1a1d20"))
	var sign: = Label3D.new()
	sign.text = title
	sign.font_size = 160
	sign.pixel_size = 0.02
	sign.outline_size = 16
	sign.modulate = Color("e8e0c8")
	sign.position = Vector3(c.x, h + 2.0, r.end.y)
	sign.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	root.add_child(sign)
	var body: = StaticBody3D.new()
	body.collision_layer = 1
	body.add_to_group(World.NAV_GROUP)
	var shape: = CollisionShape3D.new()
	var box: = BoxShape3D.new()
	box.size = Vector3(r.size.x, h, r.size.y)
	shape.shape = box
	shape.position = Vector3(c.x, h / 2, c.y)
	body.add_child(shape)
	root.add_child(body)




static func _windows(root: Node3D, r: Rect2, h: float) -> void :
	var c: = r.get_center()
	var mat: = EnvDressing.window_material()
	for y in range(3, int(h) - 1, 4):
		for face in [["front", Vector3(c.x, y, r.end.y + 0.06), 0.0, r.size.x - 4.0], ["west", Vector3(r.position.x - 0.06, y, c.y), - PI / 2, r.size.y - 4.0], 
				["east", Vector3(r.end.x + 0.06, y, c.y), PI / 2, r.size.y - 4.0], ["back", Vector3(c.x, y, r.position.y - 0.06), PI, r.size.x - 4.0]]:
			var mi: = MeshInstance3D.new()
			var qm: = QuadMesh.new()
			qm.size = Vector2(face[3], 1.6)
			mi.mesh = qm
			mi.material_override = mat
			mi.position = face[1]
			mi.rotation.y = face[2]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.visibility_range_end = EnvAssets.FAR
			mi.name = "Windows_%s_%d" % [face[0], y]
			root.add_child(mi)


static func _mall_lot(root: Node3D) -> void :
	var lot: = MALL_LOT
	_mesh(root, Vector3(lot.size.x, 0.02, lot.size.y), Vector3(lot.get_center().x, 0.01, lot.get_center().y), Color("333234"))
	for k in 18:
		_mesh(root, Vector3(0.15, 0.025, 5.0), Vector3(lot.position.x + 6 + k * 7.5, 0.015, lot.get_center().y - 8), Color("bdb6a0"))
		_mesh(root, Vector3(0.15, 0.025, 5.0), Vector3(lot.position.x + 6 + k * 7.5, 0.015, lot.get_center().y + 8), Color("bdb6a0"))


static func _bowling_pin(root: Node3D) -> void :
	var r: Rect2 = LANDMARKS[1][2]
	var at: = Vector3(r.get_center().x, LANDMARKS[1][3], r.get_center().y + 20)
	var body: = MeshInstance3D.new()
	var cm: = CylinderMesh.new()
	cm.top_radius = 0.9
	cm.bottom_radius = 1.4
	cm.height = 6.0
	cm.material = EnvNature._flat(Color("e8e4da"))
	body.mesh = cm
	body.position = at + Vector3(0, 3.0, 0)
	root.add_child(body)
	var head: = MeshInstance3D.new()
	var sm: = SphereMesh.new()
	sm.radius = 1.0
	sm.height = 2.0
	sm.material = EnvNature._flat(Color("e8e4da"))
	head.mesh = sm
	head.position = at + Vector3(0, 6.8, 0)
	root.add_child(head)
	_mesh(root, Vector3(2.0, 0.4, 2.0), at + Vector3(0, 4.6, 0), Color("b3261e"))


static func _aquarium_dome(root: Node3D) -> void :
	var r: Rect2 = LANDMARKS[2][2]
	var dome: = MeshInstance3D.new()
	var sm: = SphereMesh.new()
	sm.radius = 14.0
	sm.height = 14.0
	sm.is_hemisphere = true
	var m: = StandardMaterial3D.new()
	m.albedo_color = Color(0.4, 0.7, 0.85, 0.45)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.05
	m.metallic = 0.3
	sm.material = m
	dome.mesh = sm
	dome.position = Vector3(r.get_center().x, LANDMARKS[2][3], r.get_center().y)
	root.add_child(dome)


static func _water_tower(world: World, root: Node3D) -> void :
	var at: = WATER_TOWER
	for dx: float in [-2.5, 2.5]:
		for dz: float in [-2.5, 2.5]:
			_mesh(root, Vector3(0.4, 16.0, 0.4), at + Vector3(dx, 8.0, dz), Color("5a5a52"))
	var tank: = MeshInstance3D.new()
	var cm: = CylinderMesh.new()
	cm.top_radius = 4.5
	cm.bottom_radius = 4.5
	cm.height = 6.0
	cm.material = EnvNature._flat(Color("8a8f86"))
	tank.mesh = cm
	tank.position = at + Vector3(0, 19.0, 0)
	root.add_child(tank)
	var sign: = Label3D.new()
	sign.text = "TOWN"
	sign.font_size = 200
	sign.pixel_size = 0.02
	sign.outline_size = 16
	sign.position = at + Vector3(0, 19.0, 4.6)
	root.add_child(sign)
	var body: = StaticBody3D.new()
	body.collision_layer = 1
	body.add_to_group(World.NAV_GROUP)
	var shape: = CollisionShape3D.new()
	var box: = BoxShape3D.new()
	box.size = Vector3(5.4, 4.0, 5.4)
	shape.shape = box
	shape.position = at + Vector3(0, 2.0, 0)
	body.add_child(shape)
	root.add_child(body)


static func _mesh(root: Node3D, s: Vector3, pos: Vector3, c: Color) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	var bm: = BoxMesh.new()
	bm.size = s
	bm.material = EnvNature._flat(c)
	mi.mesh = bm
	mi.position = pos
	root.add_child(mi)
	return mi
