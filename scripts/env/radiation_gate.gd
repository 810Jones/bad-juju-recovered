class_name RadiationGate
extends Node3D









const WALL_H: = 14.0
const BACK_H: = 9.0
const BACK_OUT: = 6.0
const BAND_W: = 26.0
const BARREL_STEP: = 80.0
const MAP_RIM: = 10.0



const SCORCH_W: = 12.0
const MOTE_STEP: = 2.5
const MOTES_MAX: = 120

var signs: = 0
var motes: Array[MultiMeshInstance3D] = []
var scorch: Array[MeshInstance3D] = []
var _sign_spots: Array = []
var _motes_mat: ShaderMaterial
var _mote_mesh: QuadMesh

var walls: Array[MeshInstance3D] = []

var layers: Array[MeshInstance3D] = []
var barrels: = 0
var built_revision: = -1
var _haze: ShaderMaterial
var _back: ShaderMaterial
var _band: ShaderMaterial
var _ground: StandardMaterial3D
var _world: Node3D


func setup(world: Node3D) -> void :
	_world = world
	var noise: = NoiseTexture2D.new()
	noise.width = 256
	noise.height = 256
	noise.seamless = true
	noise.generate_mipmaps = true
	var fn: = FastNoiseLite.new()
	fn.frequency = 0.012
	fn.fractal_octaves = 4
	noise.noise = fn
	var shader: Shader = load("res://scripts/env/env_rad_front.gdshader")
	_haze = ShaderMaterial.new()
	_haze.shader = shader
	_haze.set_shader_parameter("noise_tex", noise)
	_haze.set_shader_parameter("strength", 0.92)
	_haze.set_shader_parameter("wall", 1.0)
	_back = _haze.duplicate()
	_back.set_shader_parameter("strength", 0.6)
	_band = _haze.duplicate()
	_band.set_shader_parameter("wall", 0.0)
	_band.set_shader_parameter("strength", 0.8)
	_ground = StandardMaterial3D.new()
	_ground.albedo_color = Color("23331d")
	_ground.emission_enabled = true
	_ground.emission = Color("3fa542")
	_ground.emission_energy_multiplier = 0.55
	_motes_mat = ShaderMaterial.new()
	_motes_mat.shader = load("res://scripts/env/env_motes.gdshader")
	_mote_mesh = QuadMesh.new()
	_mote_mesh.size = Vector2(0.22, 0.22)
	_mote_mesh.material = _motes_mat


func needs_rebuild() -> bool:
	return built_revision != Expansions.revision


func rebuild() -> void :
	for c in get_children():
		remove_child(c)
		c.queue_free()
	if _world and _world.get("haze_walls") is Array:
		for w in walls:
			_world.haze_walls.erase(w)
	walls.clear()
	layers.clear()
	barrels = 0
	signs = 0
	motes.clear()
	scorch.clear()
	_sign_spots.clear()
	for region in Expansions.ORDER:
		if not Expansions.is_unlocked(region):
			_patch(Expansions.REGIONS[region])

	var w: Rect2 = Expansions.WORLD
	var g: = MapLayout.GROUND_SIZE / 2
	for r in [Rect2( - g, - g, g * 2, w.position.y + g), Rect2( - g, w.end.y, g * 2, g - w.end.y), 
			Rect2( - g, w.position.y, w.position.x + g, w.size.y), Rect2(w.end.x, w.position.y, g - w.end.x, w.size.y)]:
		if r.size.x > 0.5 and r.size.y > 0.5:
			_patch(r)
	for run in runs():
		_wall(run[0], run[1])
	_build_signs()
	built_revision = Expansions.revision



static func runs() -> Array:
	var out: = []
	for s in Expansions.boundary_segments():
		if not out.is_empty():
			var last: Array = out[out.size() - 1]
			var d0: Vector2 = (last[1] - last[0]).normalized()
			var d1: Vector2 = (s[1] - s[0]).normalized()
			if last[1].distance_to(s[0]) < 0.01 and d0.dot(d1) > 0.999:
				last[1] = s[1]
				continue
		out.append([s[0], s[1]])
	return out


func _patch(r: Rect2) -> void :
	var mi: = MeshInstance3D.new()
	var pm: = PlaneMesh.new()
	pm.size = r.size
	mi.mesh = pm
	mi.material_override = _ground
	mi.position = Vector3(r.get_center().x, 0.004, r.get_center().y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _wall(a: Vector2, b: Vector2) -> void :
	var mid: = (a + b) * 0.5
	var length: = a.distance_to(b)
	var along_z: = absf(a.x - b.x) < 0.01
	var dir: = (b - a).normalized()
	var inward: = Vector2( - dir.y, dir.x)
	if not Expansions.is_safe_2d(mid + inward * 3.0):
		inward = - inward
	var wall: = _quad(Vector2(length, WALL_H), Vector3(mid.x, WALL_H / 2, mid.y), along_z, _haze)
	wall.name = "Haze%d" % walls.size()
	walls.append(wall)
	if _world and _world.get("haze_walls") is Array:
		_world.haze_walls.append(wall)


	var back_at: = mid - inward * BACK_OUT
	layers.append(_quad(Vector2(length + BACK_OUT * 2.0, BACK_H), Vector3(back_at.x, BACK_H / 2, back_at.y), along_z, _back))
	var band_at: = mid - inward * (BAND_W / 2)
	var band: = _quad(Vector2(length + BAND_W, BAND_W), Vector3(band_at.x, 0.06, band_at.y), along_z, _band)
	band.rotation = Vector3( - PI / 2, PI / 2 if along_z else 0.0, 0)

	var out3: = Vector3( - inward.x, 0, - inward.y)
	if (band.global_transform.basis.y if band.is_inside_tree() else band.transform.basis.y).dot(out3) > 0:
		band.rotation.y += PI
	layers.append(band)

	var t: = BARREL_STEP * 0.5
	while t < length:
		var p: = a + dir * t + inward * 3.0
		_barrel(Vector3(p.x, 0, p.y), barrels % 2 == 0)
		barrels += 1
		t += BARREL_STEP

	t = BARREL_STEP
	while t < length - 5.0:
		var p: = a + dir * t + inward * 2.2
		_sign_spots.append([Vector3(p.x, 0, p.y), atan2(inward.x, inward.y)])
		t += BARREL_STEP
	_scorch(mid, length, along_z, inward)
	_motes(a, dir, length, inward)


func _scorch(mid: Vector2, length: float, along_z: bool, inward: Vector2) -> void :
	var at: = mid - inward * (SCORCH_W / 2 + 0.5)
	var size: = Vector2(length + SCORCH_W, SCORCH_W)
	var mi: = MeshInstance3D.new()
	var pm: = PlaneMesh.new()
	pm.size = size
	pm.material = EnvAssets.ground("scorched", size, 6.0, Color("5b9865")) if EnvAssets.texture("scorched") else _ground
	mi.mesh = pm
	mi.position = Vector3(at.x, 0.045, at.y)
	if along_z:
		mi.rotation.y = PI / 2
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	scorch.append(mi)


func _motes(a: Vector2, dir: Vector2, length: float, inward: Vector2) -> void :
	var rng: = RandomNumberGenerator.new()
	rng.seed = int(a.x * 13.0 + a.y * 7.0) + motes.size()
	var n: = clampi(int(length / MOTE_STEP), 4, MOTES_MAX)
	var mm: = MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _mote_mesh
	mm.instance_count = n
	for i in n:
		var p: = a + dir * rng.randf_range(0.0, length) - inward * rng.randf_range(0.5, 10.0)
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(p.x, rng.randf_range(0.0, 2.0), p.y)))
		mm.set_instance_color(i, Color(1, 1, 1, rng.randf()))
	var mmi: = MultiMeshInstance3D.new()
	mmi.name = "Motes%d" % motes.size()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	var lo: = Vector3(minf(a.x, (a + dir * length).x) - 12, -1, minf(a.y, (a + dir * length).y) - 12)
	var hi: = Vector3(maxf(a.x, (a + dir * length).x) + 12, 12, maxf(a.y, (a + dir * length).y) + 12)
	mmi.custom_aabb = AABB(lo, hi - lo)
	mmi.visibility_range_end = 140.0 + length * 0.5
	add_child(mmi)
	motes.append(mmi)


func _build_signs() -> void :
	signs = _sign_spots.size()
	if signs == 0:
		return
	var root: = Node3D.new()
	root.name = "WarningSigns"
	add_child(root)
	EnvDressing.scatter(root, "roads/road-sign-warning", _sign_spots, 2.6, EnvAssets.box(Vector3(0.7, 2.6, 0.1), Color("c9a227")), 
		"Signs", Color.WHITE, false, EnvAssets.MID)
	for s in _sign_spots:
		var at: Vector3 = s[0]
		var l: = Label3D.new()
		l.text = "DANGER\nRADIATION\nKEEP OUT"
		l.font_size = 56
		l.pixel_size = 0.01
		l.outline_size = 10
		l.modulate = Color("f2d23c")
		l.outline_modulate = Color("141414")
		l.position = at + Vector3(0, 1.3, 0) + Vector3(sin(s[1]), 0, cos(s[1])) * 0.25
		l.rotation.y = s[1]
		l.visibility_range_end = 120.0
		root.add_child(l)


func _quad(size: Vector2, at: Vector3, along_z: bool, mat: Material) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	var qm: = QuadMesh.new()
	qm.size = size
	mi.mesh = qm
	mi.material_override = mat
	mi.position = at

	if along_z:
		mi.rotation.y = PI / 2
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _barrel(at: Vector3, lit: bool) -> void :
	var root: = Node3D.new()
	root.position = at
	var mi: = MeshInstance3D.new()
	var cm: = CylinderMesh.new()
	cm.top_radius = 0.45
	cm.bottom_radius = 0.45
	cm.height = 1.3
	cm.radial_segments = 10
	var m: = StandardMaterial3D.new()
	m.albedo_color = Color("c9a227")
	m.emission_enabled = true
	m.emission = Color("39ff5a")
	m.emission_energy_multiplier = 0.35
	cm.material = m
	mi.mesh = cm
	mi.position = Vector3(0, 0.65, 0)
	root.add_child(mi)
	if lit:
		var glow: = OmniLight3D.new()
		glow.light_color = Color("39ff5a")
		glow.light_energy = 1.2
		glow.omni_range = 9
		glow.position = Vector3(0, 1.4, 0)
		root.add_child(glow)
	add_child(root)
