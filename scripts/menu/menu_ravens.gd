extends Node3D




const COUNT: = 7
const RAVEN: = Color(0.035, 0.035, 0.045)

var cam_from: = Vector3.ZERO
var fwd: = Vector3.FORWARD
var right: = Vector3.RIGHT
var _birds: Array[Dictionary] = []
var _mat: StandardMaterial3D
var _wing_mesh: ArrayMesh
var _body_mesh: ArrayMesh
var _rng: = RandomNumberGenerator.new()


func setup(from: Vector3, p_fwd: Vector3, p_right: Vector3) -> void :
	cam_from = from
	fwd = Vector3(p_fwd.x, 0, p_fwd.z).normalized()
	right = Vector3(p_right.x, 0, p_right.z).normalized()
	_rng.seed = 7071
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.albedo_color = RAVEN
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.disable_fog = true
	_wing_mesh = _make_wing()
	_body_mesh = _make_body()
	for i in COUNT:
		_birds.append(_spawn(i, true))


func _make_wing() -> ArrayMesh:

	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pts: = [Vector3(0, 0, 0.12), Vector3(0.55, 0, 0.05), Vector3(1.0, 0, -0.18), Vector3(0.8, 0, -0.3), 
		Vector3(0.6, 0, -0.22), Vector3(0.35, 0, -0.26), Vector3(0, 0, -0.16)]
	for k in range(1, pts.size() - 1):
		st.add_vertex(pts[0])
		st.add_vertex(pts[k])
		st.add_vertex(pts[k + 1])
	return st.commit()


func _make_body() -> ArrayMesh:
	var st: = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var b: = [Vector3(0, 0, 0.42), Vector3(0.09, 0, 0.1), Vector3(0, 0, -0.32), Vector3(-0.09, 0, 0.1)]
	st.add_vertex(b[0]);st.add_vertex(b[1]);st.add_vertex(b[2])
	st.add_vertex(b[0]);st.add_vertex(b[2]);st.add_vertex(b[3])
	var t: = [Vector3(0, 0, -0.25), Vector3(0.14, 0, -0.55), Vector3(-0.14, 0, -0.55)]
	st.add_vertex(t[0]);st.add_vertex(t[1]);st.add_vertex(t[2])
	return st.commit()


func _spawn(i: int, first: bool) -> Dictionary:
	var root: = Node3D.new()
	add_child(root)
	var body: = MeshInstance3D.new()
	body.mesh = _body_mesh
	body.material_override = _mat
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(body)
	var wings: Array[Node3D] = []
	for side in [-1.0, 1.0]:
		var pivot: = Node3D.new()
		root.add_child(pivot)
		var w: = MeshInstance3D.new()
		w.mesh = _wing_mesh
		w.material_override = _mat
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		w.scale = Vector3(side, 1, 1)
		pivot.add_child(w)
		wings.append(pivot)
	var bird: = {"root": root, "wings": wings}
	_place(bird, i, first)
	return bird


func _place(bird: Dictionary, i: int, first: bool) -> void :

	var dir: = -1.0 if _rng.randf() < 0.75 else 1.0
	var ahead: = _rng.randf_range(18.0, 45.0)
	var lateral: = _rng.randf_range(26.0, 40.0) * - dir
	if first:
		lateral = lerpf( - dir * 30.0, dir * 20.0, float(i) / float(COUNT)) + _rng.randf_range(-4.0, 4.0)
	var pos: = cam_from + fwd * ahead + right * lateral + Vector3.UP * _rng.randf_range(11.0, 20.0)
	var vel: = (right * dir + fwd * _rng.randf_range(-0.25, 0.25)).normalized() * _rng.randf_range(5.5, 8.0)
	var root: Node3D = bird.root
	root.position = pos
	root.scale = Vector3.ONE * _rng.randf_range(0.8, 1.1)
	root.look_at(pos + vel, Vector3.UP)
	root.rotate_object_local(Vector3.UP, PI)
	bird.vel = vel
	bird.phase = _rng.randf() * TAU
	bird.flap = _rng.randf_range(5.5, 7.5)
	bird.glide = 0.0
	bird.dir = dir


func _process(delta: float) -> void :
	if str(get_parent().get("mode")) != "menu":
		queue_free()
		return
	for i in _birds.size():
		var b: Dictionary = _birds[i]
		var root: Node3D = b.root
		root.position += (b.vel as Vector3) * delta
		root.position.y += sin(float(b.phase) * 0.3) * 0.15 * delta

		b.glide = float(b.glide) - delta
		var flapping: = float(b.glide) < 0.0
		if flapping and _rng.randf() < delta * 0.35:
			b.glide = _rng.randf_range(0.8, 1.6)
		b.phase = float(b.phase) + delta * float(b.flap) * (1.0 if flapping else 0.0)
		var ang: = sin(float(b.phase)) * 0.75 if flapping else 0.12
		(b.wings[0] as Node3D).rotation.z = - ang
		(b.wings[1] as Node3D).rotation.z = ang
		var lateral: = (root.position - cam_from).dot(right)
		if absf(lateral) > 48.0 and signf(lateral) == signf(float(b.dir)):
			_place(b, i, false)
