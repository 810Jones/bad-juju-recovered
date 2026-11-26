class_name ItemModels
extends Object






static var run_ctx: Dictionary = {}


static func set_run(run: Dictionary) -> void :
	run_ctx = run


static func gear_sig(atts: Dictionary) -> String:
	return "%d%d" % [int(bool(atts.get("scope", false))), int(bool(atts.get("light", false)))]


const LIGHT_DAY_ENERGY: = 0.8
const LIGHT_NIGHT_ENERGY: = 2.4



static func sync_weapon_light(root: Node, is_night: bool) -> void :
	if root == null:
		return
	var energy: = LIGHT_NIGHT_ENERGY if is_night else LIGHT_DAY_ENERGY
	if root is SpotLight3D:
		(root as SpotLight3D).light_energy = energy
	for c in root.get_children():
		sync_weapon_light(c, is_night)


const GUN_PATHS: = {
	"pistol": "res://assets/items/guns/pistol.glb", 
	"revolver": "res://assets/items/guns/revolver.glb", 
	"shotgun": "res://assets/items/guns/shotgun.glb", 
	"smg": "res://assets/items/guns/smg.glb", 
	"rifle": "res://assets/items/guns/rifle.glb", 
	"hunting_rifle": "res://assets/items/guns/hunting_rifle.glb", 
}
const MELEE_PATHS: = {


	"spiked_bat": "res://assets/items/melee/spiked_bat.glb", 
	"axe": "res://assets/items/melee/axe.glb", 
	"shovel": "res://assets/items/melee/shovel.glb", 
	"kitchen_knife": "res://assets/items/melee/kitchen_knife.glb", 
	"machete": "res://assets/items/melee/machete.glb", 
	"sledgehammer": "res://assets/items/melee/sledgehammer.glb", 
}
const SCOPE_PATH: = "res://assets/items/attachments/scope.glb"
const LIGHT_PATH: = "res://assets/items/attachments/light.glb"
const WORKBENCH_PATH: = "res://assets/items/props/workbench.glb"
const COVER_PATH: = "res://assets/items/props/cover.glb"




const GUN_SHAPES: = {
	"pistol": [0.2, 0.1, 0.05], "revolver": [0.22, 0.11, 0.12], 
	"smg": [0.35, 0.12, 0.12], "shotgun": [0.5, 0.1, 0.45], 
	"rifle": [0.55, 0.12, 0.3], "hunting_rifle": [0.6, 0.09, 0.45], 
}
const GUN_LENGTHS: = {
	"pistol": 0.2, "revolver": 0.22, "smg": 0.35, "shotgun": 0.5, "rifle": 0.55, "hunting_rifle": 0.6, 
}
const MELEE_LENGTHS: = {
	"bat": 0.8, "spiked_bat": 0.8, "machete": 0.65, "axe": 0.7, "crowbar": 0.7, "kitchen_knife": 0.32, 
	"hockey_stick": 0.95, "shovel": 0.9, "sledgehammer": 0.8, 
}


static func has_path(id: String) -> bool:
	var path: = str(GUN_PATHS.get(id, MELEE_PATHS.get(id, "")))
	return path != "" and ResourceLoader.exists(path)


static func gun(id: String) -> Node3D:
	var s: Array = GUN_SHAPES.get(id, [float(GUN_LENGTHS.get(id, 0.3)), 0.1, 0.05])
	var length: float = float(s[0])
	var height: float = float(s[1])
	var barrel_len: float = float(s[2])
	var root: = Node3D.new()
	root.set_meta("muzzle_local", Vector3(length / 2.0 + barrel_len, height * 0.25, 0))

	root.add_child(_hidden_box(Vector3(length, height, 0.05)))
	var barrel: = _tube(barrel_len, 0.023, Vector3(length / 2.0 + barrel_len / 2.0, height * 0.25, 0), _mat(Color("69716f"), 0.58, 0.25))
	barrel.visible = false
	root.add_child(barrel)
	var visual: = _load_fitted(str(GUN_PATHS.get(id, "")), length)
	if visual:
		root.add_child(visual)
	else:
		_proc_gun(root, id, length)
	_attach_gun_gear(root, length)
	return root


static func melee(id: String) -> Node3D:
	var length: float = float(MELEE_LENGTHS.get(id, 0.7))
	var root: = Node3D.new()
	var visual: = _load_fitted(str(MELEE_PATHS.get(id, "")), length)
	if visual:
		root.add_child(visual)
	else:
		_proc_melee(root, id)
	return root


static func throwable(id: String) -> Node3D:
	if id == "smoke_bomb":
		return _proc_smoke()
	return null


static func workbench() -> Node3D:
	var visual: = _load_fitted(WORKBENCH_PATH, 1.8)
	if visual:
		return visual
	return _proc_workbench()


static func cover() -> Node3D:
	var visual: = _load_fitted(COVER_PATH, 1.6)
	if visual:

		var aabb: = _aabb(visual)
		if aabb.size.y < aabb.size.x and aabb.size.y < aabb.size.z:
			visual.rotate_object_local(Vector3(1, 0, 0), PI / 2.0)
		return visual
	return _proc_cover()


static func _attach_gun_gear(root: Node3D, length: float) -> void :
	var atts: Dictionary = run_ctx.get("attachments", {})
	if bool(atts.get("scope", false)):
		var scope: = _load_fitted(SCOPE_PATH, 0.16)
		if scope:
			scope.position = Vector3(0.0, 0.07, 0)
			root.add_child(scope)
		else:
			root.add_child(_mesh_box(Vector3(0.1, 0.04, 0.04), Vector3(0.02, 0.08, 0), _mat(Color("2a2c2e"), 0.5, 0.4)))
			root.add_child(_tube(0.08, 0.018, Vector3(0.02, 0.1, 0), _mat(Color("1a1a1c"), 0.4, 0.6)))
	if bool(atts.get("light", false)):
		var lamp: = _load_fitted(LIGHT_PATH, 0.12)
		if lamp:
			lamp.position = Vector3(length * 0.15, -0.03, 0.04)
			root.add_child(lamp)
		else:
			root.add_child(_tube(0.08, 0.012, Vector3(length * 0.15, -0.03, 0.04), _mat(Color("c8c4b8"), 0.4, 0.3)))
		var spot: = SpotLight3D.new()
		spot.position = Vector3(length * 0.2, -0.02, 0.04)
		spot.rotation.y = - PI / 2.0
		spot.spot_range = 14.0
		spot.spot_angle = 28.0
		spot.light_energy = LIGHT_NIGHT_ENERGY if bool(run_ctx.get("is_night", false)) else LIGHT_DAY_ENERGY
		spot.light_color = Color("fff1c8")
		root.add_child(spot)


static func _load_fitted(path: String, length: float) -> Node3D:
	if path == "" or not ResourceLoader.exists(path):
		return null
	var res: Resource = load(path)
	if res == null:
		return null
	var node: Node3D
	if res is PackedScene:
		node = (res as PackedScene).instantiate() as Node3D
	elif res is Mesh:
		var mi: = MeshInstance3D.new()
		mi.mesh = res
		node = mi
	else:
		return null
	if node == null:
		return null
	_fit_along_x(node, length)
	return node


static func _fit_along_x(node: Node3D, length: float) -> void :
	var aabb: = _aabb(node)
	if aabb.size.length() < 0.0001:
		return
	var dims: = [aabb.size.x, aabb.size.y, aabb.size.z]
	var long_i: = 0
	if dims[1] > dims[long_i]:
		long_i = 1
	if dims[2] > dims[long_i]:
		long_i = 2
	if long_i == 1:
		node.rotate_object_local(Vector3(0, 0, 1), - PI / 2.0)
	elif long_i == 2:
		node.rotate_object_local(Vector3(0, 1, 0), PI / 2.0)
	aabb = _aabb(node)
	var s: = length / maxf(aabb.size.x, 0.001)
	node.scale *= s
	aabb = _aabb(node)
	node.position -= aabb.position + aabb.size * 0.5


static func _aabb(node: Node) -> AABB:
	var out: = AABB()
	var first: = true
	var stack: Array = [[node, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var item: Array = stack.pop_back()
		var n: Node = item[0]
		var t: Transform3D = item[1]
		if n is Node3D:
			t = t * (n as Node3D).transform
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var local: AABB = (n as MeshInstance3D).mesh.get_aabb()
			var corners: = [
				t * local.position, 
				t * (local.position + Vector3(local.size.x, 0, 0)), 
				t * (local.position + Vector3(0, local.size.y, 0)), 
				t * (local.position + Vector3(0, 0, local.size.z)), 
				t * (local.position + Vector3(local.size.x, local.size.y, 0)), 
				t * (local.position + Vector3(local.size.x, 0, local.size.z)), 
				t * (local.position + Vector3(0, local.size.y, local.size.z)), 
				t * (local.position + local.size), 
			]
			for c in corners:
				if first:
					out.position = c
					out.size = Vector3.ZERO
					first = false
				else:
					out = out.expand(c)
		for child in n.get_children():
			stack.append([child, t])
	return out


static func _hidden_box(size: Vector3) -> MeshInstance3D:
	var mi: = _mesh_box(size, Vector3.ZERO, _mat(Color(1, 1, 1, 0), 1.0))
	mi.visible = false
	return mi


static func _proc_gun(root: Node3D, id: String, length: float) -> void :
	var shapes: = {
		"pistol": [0.2, 0.1, 0.05, false, false], "revolver": [0.22, 0.11, 0.12, false, false], 
		"smg": [0.35, 0.12, 0.12, false, true], "shotgun": [0.5, 0.1, 0.45, true, false], 
		"rifle": [0.55, 0.12, 0.3, true, true], "hunting_rifle": [0.6, 0.09, 0.45, true, false], 
	}
	var s: Array = shapes.get(id, [length, 0.1, 0.05, false, false])
	var metal: = _mat(Color("69716f"), 0.58, 0.25)
	var grip: = _mat(Color("3a2a1c") if id in ["revolver", "shotgun", "hunting_rifle"] else Color("15161a"), 0.8)
	root.add_child(_mesh_box(Vector3(s[0], s[1], 0.05), Vector3(0, 0, 0), metal))
	root.add_child(_tube(s[2], 0.023, Vector3(s[0] / 2 + s[2] / 2, s[1] * 0.25, 0), metal))
	root.add_child(_mesh_box(Vector3(0.035, 0.025, 0.015), Vector3(s[0] * 0.35, s[1] / 2 + 0.012, 0), metal))
	root.add_child(_mesh_box(Vector3(0.05, 0.12, 0.045), Vector3( - s[0] * 0.3, - s[1] / 2 - 0.05, 0), grip, 0.25))
	if s[3]:
		root.add_child(_mesh_box(Vector3(0.28, 0.09, 0.045), Vector3( - s[0] / 2 - 0.13, -0.02, 0), grip))
	if s[4]:
		root.add_child(_mesh_box(Vector3(0.05, 0.14, 0.035), Vector3(s[0] * 0.15, - s[1] / 2 - 0.06, 0), metal, -0.15))
	if id == "hunting_rifle":
		root.add_child(_tube(0.24, 0.035, Vector3(-0.02, 0.11, 0), metal))
	elif id == "shotgun":
		root.add_child(_tube(0.18, 0.04, Vector3(0.3, -0.025, 0), grip))
	elif id == "revolver":
		root.add_child(_tube(0.09, 0.065, Vector3(-0.015, 0, 0), metal))


static func _proc_melee(root: Node3D, id: String) -> void :
	var handle: = _mat(Color("5a3a22"), 0.8)
	var metal: = _mat(Color("8a8d90"), 0.3, 0.8)
	match id:
		"bat":
			_baseball_bat(root)
		"spiked_bat":
			root.add_child(_mesh_box(Vector3(0.75, 0.06, 0.06), Vector3.ZERO, handle))
			root.add_child(_mesh_box(Vector3(0.25, 0.14, 0.14), Vector3(0.28, 0, 0), metal))
			for i in 6:
				root.add_child(_mesh_box(Vector3(0.03, 0.08, 0.03), Vector3(0.18 + i * 0.04, 0.08 if i % 2 == 0 else -0.08, 0), metal))
		"machete":
			root.add_child(_mesh_box(Vector3(0.15, 0.04, 0.04), Vector3(-0.3, 0, 0), handle))
			root.add_child(_mesh_box(Vector3(0.5, 0.08, 0.01), Vector3(0.03, 0, 0), metal))
		"axe":
			root.add_child(_mesh_box(Vector3(0.7, 0.04, 0.04), Vector3.ZERO, handle))
			root.add_child(_mesh_box(Vector3(0.08, 0.2, 0.02), Vector3(0.3, 0.07, 0), metal))
		"crowbar":
			var iron: = _mat(Color("6a2e24"), 0.45, 0.7)
			root.add_child(_tube(0.62, 0.016, Vector3(-0.02, 0, 0), iron))

			root.add_child(_mesh_box(Vector3(0.04, 0.14, 0.028), Vector3(0.32, 0.05, 0), iron, 0.7))
			root.add_child(_mesh_box(Vector3(0.1, 0.02, 0.028), Vector3(0.36, 0.12, 0), iron, 0.2))
			root.add_child(_mesh_box(Vector3(0.05, 0.08, 0.01), Vector3(-0.36, 0.03, 0.01), iron, -0.15))
			root.add_child(_mesh_box(Vector3(0.05, 0.08, 0.01), Vector3(-0.36, 0.03, -0.01), iron, -0.15))
		"kitchen_knife":
			root.add_child(_mesh_box(Vector3(0.12, 0.03, 0.025), Vector3(-0.08, 0, 0), _mat(Color("1d1d1d"), 0.6)))
			root.add_child(_mesh_box(Vector3(0.2, 0.045, 0.006), Vector3(0.08, 0, 0), metal))
		"hockey_stick":
			var wood: = _mat(Color("c4a36a"), 0.7)
			var tape: = _mat(Color("d8dce0"), 0.9)
			root.add_child(_tube(0.95, 0.016, Vector3(0.05, 0, 0), wood))
			root.add_child(_tube(0.12, 0.02, Vector3(-0.28, 0, 0), tape))
			root.add_child(_mesh_box(Vector3(0.26, 0.055, 0.022), Vector3(0.58, -0.05, 0), wood, -0.55))
			root.add_child(_mesh_box(Vector3(0.08, 0.04, 0.026), Vector3(0.48, -0.02, 0), tape, -0.4))
		"shovel":
			root.add_child(_tube(0.9, 0.02, Vector3.ZERO, handle))
			root.add_child(_mesh_box(Vector3(0.22, 0.18, 0.015), Vector3(0.52, 0, 0), _mat(Color("5d6166"), 0.45, 0.7)))
		_:
			root.add_child(_mesh_box(Vector3(0.8, 0.05, 0.05), Vector3.ZERO, handle))
			root.add_child(_mesh_box(Vector3(0.14, 0.2, 0.14), Vector3(0.4, 0, 0), metal))


static func _proc_smoke() -> Node3D:
	var root: = Node3D.new()
	var can: = MeshInstance3D.new()
	var c: = CylinderMesh.new()
	c.top_radius = 0.04
	c.bottom_radius = 0.045
	c.height = 0.16
	c.radial_segments = 10
	can.mesh = c
	can.material_override = _mat(Color("5a6a48"), 0.7)
	root.add_child(can)
	root.add_child(_mesh_box(Vector3(0.09, 0.03, 0.09), Vector3(0, 0.02, 0), _mat(Color("efe6d6"), 0.85)))
	root.add_child(_mesh_box(Vector3(0.035, 0.04, 0.035), Vector3(0, 0.1, 0), _mat(Color("888888"), 0.4, 0.8)))
	return root


static func _proc_workbench() -> Node3D:
	var root: = Node3D.new()
	var wood: = _mat(Color("7a5a38"), 0.9)
	var steel: = _mat(Color("8a8e92"), 0.4, 0.6)
	root.add_child(_mesh_box(Vector3(1.8, 0.08, 0.7), Vector3(0, 0.9, 0), wood))
	for x in [-0.8, 0.8]:
		for z in [-0.28, 0.28]:
			root.add_child(_mesh_box(Vector3(0.07, 0.88, 0.07), Vector3(x, 0.44, z), steel))
	root.add_child(_mesh_box(Vector3(1.6, 0.04, 0.55), Vector3(0, 0.3, 0), wood))
	root.add_child(_mesh_box(Vector3(0.3, 0.12, 0.2), Vector3(0.5, 0.98, 0.1), steel))
	return root


static func _proc_cover() -> Node3D:
	var root: = Node3D.new()
	var steel: = _mat(Color("6d7174"), 0.55, 0.5)
	root.add_child(_mesh_box(Vector3(1.4, 1.2, 0.08), Vector3(0, 0.6, 0), steel))
	root.add_child(_mesh_box(Vector3(1.5, 0.08, 0.16), Vector3(0, 0.06, 0), steel))
	return root




static func _baseball_bat(root: Node3D) -> void :
	var wood: = _mat(Color("c9a26b"), 0.55)
	var tape: = _mat(Color("221d1a"), 0.9)
	root.add_child(_taper(-0.4, -0.385, 0.021, 0.021, wood))
	root.add_child(_taper(-0.385, -0.18, 0.0135, 0.014, tape))
	root.add_child(_taper(-0.18, -0.02, 0.014, 0.02, wood))
	root.add_child(_taper(-0.02, 0.16, 0.02, 0.031, wood))
	root.add_child(_taper(0.16, 0.385, 0.031, 0.033, wood))
	var cap: = MeshInstance3D.new()
	var sm: = SphereMesh.new()
	sm.radius = 0.033
	sm.height = 0.03
	sm.radial_segments = 16
	sm.rings = 6
	cap.mesh = sm
	cap.material_override = wood
	cap.rotation.z = PI / 2
	cap.position = Vector3(0.385, 0, 0)
	root.add_child(cap)



static func _taper(x0: float, x1: float, r0: float, r1: float, material: Material) -> MeshInstance3D:
	var part: = MeshInstance3D.new()
	var mesh: = CylinderMesh.new()
	mesh.height = x1 - x0
	mesh.top_radius = r0
	mesh.bottom_radius = r1
	mesh.radial_segments = 16
	part.mesh = mesh
	part.material_override = material
	part.rotation.z = PI / 2
	part.position = Vector3((x0 + x1) * 0.5, 0, 0)
	return part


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
	if c.a < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m
