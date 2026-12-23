extends Node3D
# Small planned-forest picture: camp, a winding trail, school at the far end.


const PATCH := Rect2(-40, -15, 80, 120)
const CAMP := Vector3(0, 0, 0)
const CAMP_R := 12.0
const SCHOOL := Vector3(6, 0, 96)

var labels: Array[Label3D] = []
var top_cam: Camera3D
var ground_cam: Camera3D
var tree_count := 0
var scale_min := 99.0
var scale_max := 0.0


func _ready() -> void:
	_sky()
	_ground()
	_trail()
	_school()
	_trees()
	_labels()
	_cameras()
	print("forest plan trees %d scale %.2f..%.2f" % [tree_count, scale_min, scale_max])


func _sky() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var pan := PanoramaSkyMaterial.new()
	pan.panorama = load("res://assets/cc0/hdri/phalzer_forest_01_1k.hdr")
	sky.sky_material = pan
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.7
	env.fog_enabled = true
	env.fog_density = 0.018
	env.fog_light_color = Color(0.55, 0.6, 0.52)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 20, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = false
	add_child(sun)


func _ground() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(PATCH.size.x, PATCH.size.y)
	mi.mesh = pm
	mi.position = Vector3(PATCH.get_center().x, 0, PATCH.get_center().y)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.22, 0.12)
	mat.roughness = 1.0
	mi.material_override = mat
	add_child(mi)
	var disc := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = CAMP_R
	cyl.bottom_radius = CAMP_R
	cyl.height = 0.08
	disc.mesh = cyl
	disc.position = CAMP + Vector3(0, 0.04, 0)
	var dirt := StandardMaterial3D.new()
	dirt.albedo_color = Color(0.45, 0.36, 0.2)
	dirt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc.material_override = dirt
	add_child(disc)


func _trail() -> void:
	var pts := _pts(40)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var dir := b - a
		dir.y = 0
		var side := Vector3(-dir.z, 0, dir.x).normalized() * 2.6
		var y := 0.08
		st.add_vertex(a + side + Vector3(0, y, 0))
		st.add_vertex(b + side + Vector3(0, y, 0))
		st.add_vertex(a - side + Vector3(0, y, 0))
		st.add_vertex(a - side + Vector3(0, y, 0))
		st.add_vertex(b + side + Vector3(0, y, 0))
		st.add_vertex(b - side + Vector3(0, y, 0))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.55, 0.28)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	add_child(mi)


func _school() -> void:
	_box(SCHOOL + Vector3(0, 2.2, 0), Vector3(14, 4.4, 10), Color(0.78, 0.76, 0.7))
	_box(SCHOOL + Vector3(0, 4.6, 0), Vector3(15, 0.4, 11), Color(0.35, 0.28, 0.22))


func _box(pos: Vector3, size: Vector3, color: Color) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.position = pos
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	add_child(mi)


func _trees() -> void:
	var mesh := EnvPBR.tree("fir_a", "fir")
	if mesh == null:
		push_error("fir mesh missing")
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var xforms: Array[Transform3D] = []
	var ab := mesh.get_aabb()
	var x := PATCH.position.x + 3.0
	while x < PATCH.end.x - 3.0:
		var z := PATCH.position.y + 3.0
		while z < PATCH.end.y - 3.0:
			var px := x + rng.randf_range(-1.4, 1.4)
			var pz := z + rng.randf_range(-1.4, 1.4)
			var camp_d := Vector2(px, pz).distance_to(Vector2(CAMP.x, CAMP.z))
			var trail_d := _trail_dist(px, pz)
			var school_d := Vector2(px, pz).distance_to(Vector2(SCHOOL.x, SCHOOL.z))
			if camp_d > CAMP_R and school_d > 10.0 and trail_d > 2.4 and not (trail_d < 7.0 and rng.randf() < 0.7):
				var h := rng.randf_range(15.0, 30.0)
				var s := h / maxf(ab.size.y, 0.2)
				scale_min = minf(scale_min, s)
				scale_max = maxf(scale_max, s)
				var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s)
				var bottom := (basis * ab.position).y
				bottom = minf(bottom, (basis * (ab.position + ab.size)).y)
				xforms.append(Transform3D(basis, Vector3(px, -bottom, pz)))
				tree_count += 1
			z += 5.0
		x += 5.0
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)


func _pts(n: int) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in n:
		var t := float(i) / float(n - 1)
		var p := Vector2(CAMP.x, CAMP.z).lerp(Vector2(SCHOOL.x, SCHOOL.z), t)
		p.x += sin(t * TAU * 1.4) * 10.0 * sin(t * PI)
		out.append(Vector3(p.x, 0, p.y))
	return out


func _trail_dist(x: float, z: float) -> float:
	if not has_meta("trail"):
		var raw := _pts(24)
		var pts := PackedVector2Array()
		for p in raw:
			pts.append(Vector2(p.x, p.z))
		set_meta("trail", pts)
	var pts: PackedVector2Array = get_meta("trail")
	var q := Vector2(x, z)
	var best := 9999.0
	for i in pts.size() - 1:
		best = minf(best, Geometry2D.get_closest_point_to_segment(q, pts[i], pts[i + 1]).distance_to(q))
	return best


func _labels() -> void:
	_label("CAMP", CAMP + Vector3(0, 4, -8))
	_label("TRAIL", _pts(8)[4] + Vector3(0, 4, 0))
	_label("SCHOOL", SCHOOL + Vector3(0, 8, -8))


func _label(text: String, pos: Vector3) -> void:
	var lab := Label3D.new()
	lab.text = text
	lab.font_size = 64
	lab.pixel_size = 0.12
	lab.outline_size = 16
	lab.position = pos
	lab.rotation_degrees = Vector3(-90, 0, 0)
	add_child(lab)
	labels.append(lab)


func _cameras() -> void:
	var c := PATCH.get_center()
	top_cam = Camera3D.new()
	top_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	top_cam.size = PATCH.size.y + 6.0
	top_cam.position = Vector3(c.x, 80, c.y)
	top_cam.rotation_degrees = Vector3(-90, 0, 0)
	top_cam.far = 200
	add_child(top_cam)
	ground_cam = Camera3D.new()
	ground_cam.fov = 60
	ground_cam.far = 200
	ground_cam.position = CAMP + Vector3(0, 1.7, 0)
	add_child(ground_cam)
	var look := _pts(10)[4]
	ground_cam.look_at(Vector3(look.x, 0.4, look.z))


func show_top() -> void:
	for lab in labels:
		lab.visible = true
	top_cam.current = true


func show_ground() -> void:
	for lab in labels:
		lab.visible = false
	ground_cam.current = true
