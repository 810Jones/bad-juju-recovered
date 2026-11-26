class_name ContainerProps




const WOOD: = Color("6b4a2c")
const WOOD_LIGHT: = Color("8a6440")
const WOOD_DARK: = Color("3f2a19")
const STEEL: = Color("7c8186")
const DARK: = Color("26282a")

static var _materials: = {}


static func build(theme: String) -> Node3D:
	var root: = Node3D.new()
	root.name = "Container_" + theme
	match theme:
		"fridge":
			_box(root, Vector3(0.8, 1.8, 0.7), Vector3(0, 0.9, 0), Color("d9d6cc"))
			_box(root, Vector3(0.78, 0.02, 0.02), Vector3(0, 1.25, 0.35), Color("8e8b84"))
			_box(root, Vector3(0.04, 0.3, 0.05), Vector3(0.3, 1.45, 0.37), STEEL)
			_box(root, Vector3(0.04, 0.5, 0.05), Vector3(0.3, 0.85, 0.37), STEEL)
		"cabinet":
			_box(root, Vector3(0.7, 0.9, 0.4), Vector3(0, 0.45, 0), Color("c7d6cc"))
			_box(root, Vector3(0.02, 0.86, 0.02), Vector3(0, 0.45, 0.2), Color("8fa096"))
			_box(root, Vector3(0.26, 0.08, 0.02), Vector3(0.17, 0.62, 0.21), Color("c0392b"))
			_box(root, Vector3(0.08, 0.26, 0.02), Vector3(0.17, 0.62, 0.21), Color("c0392b"))
		"dresser":
			_box(root, Vector3(1.2, 1.0, 0.5), Vector3(0, 0.5, 0), WOOD)
			for y in [0.2, 0.5, 0.8]:
				_box(root, Vector3(1.1, 0.24, 0.02), Vector3(0, y, 0.25), WOOD_LIGHT)
				_box(root, Vector3(0.12, 0.04, 0.04), Vector3(0, y, 0.27), WOOD_DARK)
		"desk":
			_box(root, Vector3(1.4, 0.06, 0.7), Vector3(0, 0.75, 0), WOOD_LIGHT)
			for x in [-0.64, -0.2]:
				for z in [-0.29, 0.29]:
					_box(root, Vector3(0.06, 0.72, 0.06), Vector3(x, 0.36, z), WOOD_DARK)
			_box(root, Vector3(0.5, 0.72, 0.66), Vector3(0.43, 0.36, 0), WOOD)
			for y in [0.2, 0.52]:
				_box(root, Vector3(0.44, 0.26, 0.02), Vector3(0.43, y, 0.33), WOOD_LIGHT)
			_box(root, Vector3(0.3, 0.01, 0.22), Vector3(-0.3, 0.785, 0.05), Color("ece6d6"))
		"toolbox":
			_box(root, Vector3(0.6, 0.26, 0.3), Vector3(0, 0.13, 0), Color("b3261e"))
			_box(root, Vector3(0.62, 0.04, 0.32), Vector3(0, 0.27, 0), Color("7d1a15"))
			for x in [-0.16, 0.16]:
				_box(root, Vector3(0.03, 0.08, 0.03), Vector3(x, 0.33, 0), STEEL)
			_box(root, Vector3(0.36, 0.03, 0.04), Vector3(0, 0.37, 0), STEEL)
		"gun_locker":
			_box(root, Vector3(0.7, 1.9, 0.5), Vector3(0, 0.95, 0), Color("3d4a33"))
			_box(root, Vector3(0.02, 1.86, 0.02), Vector3(0, 0.95, 0.25), DARK)
			for i in 4:
				_box(root, Vector3(0.22, 0.02, 0.02), Vector3(-0.18, 1.7 - i * 0.05, 0.25), DARK)
				_box(root, Vector3(0.22, 0.02, 0.02), Vector3(0.18, 1.7 - i * 0.05, 0.25), DARK)
			_box(root, Vector3(0.06, 0.1, 0.04), Vector3(0.08, 1.0, 0.27), Color("c9a33b"))
		"shelf":
			for x in [-0.58, 0.58]:
				for z in [-0.18, 0.18]:
					_box(root, Vector3(0.04, 1.8, 0.04), Vector3(x, 0.9, z), STEEL)
			for y in [0.1, 0.6, 1.1, 1.6]:
				_box(root, Vector3(1.2, 0.03, 0.4), Vector3(0, y, 0), STEEL)
			_box(root, Vector3(0.34, 0.26, 0.3), Vector3(-0.3, 0.745, 0), Color("b08a5a"))
			_box(root, Vector3(0.28, 0.2, 0.28), Vector3(0.32, 1.215, 0), Color("a47f50"))
			for x in [0.1, 0.2, 0.3]:
				_box(root, Vector3(0.08, 0.12, 0.08), Vector3(x, 0.175, 0.05), Color("8f3b2e"))
		"stash":

			for i in 3:
				var plank: = _box(root, Vector3(0.8, 0.04, 0.22), Vector3(0, 0.02 + i * 0.01, (i - 1) * 0.24), WOOD_DARK)
				plank.rotation.y = (i - 1) * 0.08
			_box(root, Vector3(0.3, 0.16, 0.24), Vector3(0.28, 0.08, 0.36), Color("7a6a4a"))
		_:
			push_error("ContainerProps.build: unknown theme '%s', building a shelf" % theme)
			root.free()
			return build("shelf")
	return root


static func _box(root: Node3D, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
	var m: = MeshInstance3D.new()
	var mesh: = BoxMesh.new()
	mesh.size = size
	m.mesh = mesh
	m.position = pos
	m.material_override = _material(color)
	root.add_child(m)
	return m



static func _material(color: Color) -> StandardMaterial3D:
	if not _materials.has(color):
		var mat: = StandardMaterial3D.new()
		mat.albedo_color = color
		mat.roughness = 0.85
		_materials[color] = mat
	return _materials[color]
