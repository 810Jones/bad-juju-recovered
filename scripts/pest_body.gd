class_name PestBody
extends MixamoCharacter






const RAT_COLOR: = Color("4a4038")
const BIRD_COLOR: = Color("2b2b30")

const BIRD_HOVER: = 1.2

const WAREHOUSE_COUNT: = 9

var kind: = "rat"
var _root: Node3D
var _mats: Array[StandardMaterial3D] = []
var _colors: Array[Color] = []


func setup(model_key: String, target_height: = 1.8) -> void :
	kind = model_key
	height = target_height
	_root = Node3D.new()
	_root.name = "Pest"
	add_child(_root)
	model = _root
	if kind == "bird":
		_build_bird()
	else:
		_build_rat()
	anim = AnimationPlayer.new()
	add_child(anim)
	var lib: = AnimationLibrary.new()
	lib.add_animation("walk", _bob_clip())
	lib.add_animation("attack", _lunge_clip())
	lib.add_animation("hit", _hit_clip())
	lib.add_animation("death", _death_clip())
	lib.add_animation("standup", _hit_clip())
	anim.add_animation_library("", lib)
	anim.root_node = anim.get_path_to(self)


func _build_rat() -> void :
	var fur: = _mat(RAT_COLOR)
	_part(CapsuleMesh.new(), fur, Vector3(0, 0.12, 0), Vector3(0.8, 0.8, 1.0), Vector3(PI / 2, 0, 0), 0.32, 0.12)
	_part(SphereMesh.new(), fur, Vector3(0, 0.14, 0.2), Vector3(0.7, 0.7, 0.9), Vector3.ZERO, 0.0, 0.1)
	var tail: = _part(CylinderMesh.new(), _mat(Color("8a6a5a")), Vector3(0, 0.08, -0.3), Vector3.ONE, Vector3(PI / 2, 0, 0), 0.3, 0.02)
	tail.rotation.x = PI / 2 + 0.2
	for side in [-1, 1]:
		_part(SphereMesh.new(), _mat(Color("c0a0a0")), Vector3(side * 0.06, 0.2, 0.22), Vector3(0.6, 1.0, 0.3), Vector3.ZERO, 0.0, 0.05)


func _build_bird() -> void :
	var feather: = _mat(BIRD_COLOR)
	_root.position.y = BIRD_HOVER
	_part(SphereMesh.new(), feather, Vector3(0, 0, 0), Vector3(0.7, 0.6, 1.0), Vector3.ZERO, 0.0, 0.14)
	_part(SphereMesh.new(), feather, Vector3(0, 0.08, 0.14), Vector3.ONE, Vector3.ZERO, 0.0, 0.07)
	_part(CylinderMesh.new(), _mat(Color("d9a441")), Vector3(0, 0.07, 0.24), Vector3.ONE, Vector3(PI / 2, 0, 0), 0.08, 0.015)
	for side in [-1, 1]:
		var wing: = _part(BoxMesh.new(), feather, Vector3(side * 0.2, 0.02, -0.02), Vector3.ONE, Vector3(0, 0, side * 0.3), 0.0, 0.0)
		wing.mesh.size = Vector3(0.3, 0.02, 0.16)
		wing.name = "WingL" if side < 0 else "WingR"


func _part(mesh: Mesh, m: Material, at: Vector3, scl: Vector3, rot: Vector3, length: float, radius: float) -> MeshInstance3D:
	if mesh is CapsuleMesh:
		mesh.radius = radius
		mesh.height = length
	elif mesh is SphereMesh:
		mesh.radius = radius
		mesh.height = radius * 2
	elif mesh is CylinderMesh:
		mesh.top_radius = radius
		mesh.bottom_radius = radius
		mesh.height = length
	var mi: = MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = at
	mi.scale = scl
	mi.rotation = rot
	_root.add_child(mi)
	return mi


func _mat(c: Color) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	_mats.append(m)
	_colors.append(c)
	return m


func set_tint(c: Color) -> void :
	for i in _mats.size():
		_mats[i].albedo_color = c
		_colors[i] = c


func set_emission(c: Color) -> void :
	for i in _mats.size():
		_mats[i].albedo_color = _colors[i] if c == Color.BLACK else _colors[i].lerp(Color("ed624c"), 0.65)


func set_material(m: Material) -> void :
	for mi in _root.find_children("*", "MeshInstance3D", true, false):
		mi.material_override = m



func _bob_clip() -> Animation:
	var a: = Animation.new()
	a.length = 0.4
	a.loop_mode = Animation.LOOP_LINEAR
	var base_y: = BIRD_HOVER if kind == "bird" else 0.0
	var tr: = a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(tr, "Pest:position")
	a.track_insert_key(tr, 0.0, Vector3(0, base_y, 0))
	a.track_insert_key(tr, 0.2, Vector3(0, base_y + (0.12 if kind == "bird" else 0.05), 0))
	a.track_insert_key(tr, 0.4, Vector3(0, base_y, 0))
	if kind == "bird":
		for wing in ["WingL", "WingR"]:
			var side: = -1.0 if wing == "WingL" else 1.0
			var w: = a.add_track(Animation.TYPE_VALUE)
			a.track_set_path(w, "Pest/%s:rotation" % wing)
			a.track_insert_key(w, 0.0, Vector3(0, 0, side * 0.3))
			a.track_insert_key(w, 0.2, Vector3(0, 0, side * -0.7))
			a.track_insert_key(w, 0.4, Vector3(0, 0, side * 0.3))
	return a



func _lunge_clip() -> Animation:
	var a: = Animation.new()
	a.length = 1.2
	var base_y: = BIRD_HOVER if kind == "bird" else 0.0
	var tr: = a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(tr, "Pest:position")
	a.track_insert_key(tr, 0.0, Vector3(0, base_y, 0))
	a.track_insert_key(tr, 0.9, Vector3(0, base_y, 0))
	a.track_insert_key(tr, 1.05, Vector3(0, base_y, 0.35))
	a.track_insert_key(tr, 1.2, Vector3(0, base_y, 0))
	return a


func _hit_clip() -> Animation:
	var a: = Animation.new()
	a.length = 0.3
	var tr: = a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(tr, "Pest:rotation")
	a.track_insert_key(tr, 0.0, Vector3.ZERO)
	a.track_insert_key(tr, 0.15, Vector3(0, 0, 0.5))
	a.track_insert_key(tr, 0.3, Vector3.ZERO)
	return a



func _death_clip() -> Animation:
	var a: = Animation.new()
	a.length = 1.0
	var rot: = a.add_track(Animation.TYPE_VALUE)
	a.track_set_path(rot, "Pest:rotation")
	a.track_insert_key(rot, 0.0, Vector3.ZERO)
	a.track_insert_key(rot, 0.6, Vector3(0, 0, PI / 2))
	a.track_insert_key(rot, 1.0, Vector3(0, 0, PI / 2))
	if kind == "bird":
		var pos: = a.add_track(Animation.TYPE_VALUE)
		a.track_set_path(pos, "Pest:position")
		a.track_insert_key(pos, 0.0, Vector3(0, BIRD_HOVER, 0))
		a.track_insert_key(pos, 0.5, Vector3(0, 0.1, 0))
		a.track_insert_key(pos, 1.0, Vector3(0, 0.1, 0))
	return a
