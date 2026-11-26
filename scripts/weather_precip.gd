class_name WeatherPrecip
extends Node3D







const RAIN_MAX: = 9000
const SNOW_MAX: = 16000
const GALE_MAX: = 5000
const SPLASH_MAX: = 4000
const RIPPLE_MAX: = 1500


const RAIN_HEIGHT: = 6.0
const SNOW_HEIGHT: = 3.8


const LAYER: = 1 << 19

const MAX_ROOMS: = 16
const ROOM_RANGE: = 60.0

var rain: GPUParticles3D
var splash: GPUParticles3D
var ripples: GPUParticles3D
var snow: GPUParticles3D
var gale: GPUParticles3D
var collider: GPUParticlesCollisionHeightField3D
var curtain: Array[MeshInstance3D] = []
var wetness: = 0.0
var _rain_mat: ShaderMaterial
var _gale_mat: ShaderMaterial
var _ripple_mat: ShaderMaterial
var _curtain_mat: ShaderMaterial
var _curtain_alpha: = 0.0
var _wind: = 0.0

var _wet_surfaces: Array[Dictionary] = []
var _rects: Array[Rect2] = []
var _rooms_at: = Vector3(INF, 0, INF)




static func wetness_step(w: float, rain_level: float, delta: float) -> float:
	if rain_level > 0.02:
		return minf(1.0, w + delta * rain_level / 60.0)
	return maxf(0.0, w - delta / 300.0)



static func gust(base: float, t: float) -> float:
	var g: = 0.62 + 0.25 * sin(t * 0.21) + 0.13 * sin(t * 0.83 + 1.7) + 0.08 * sin(t * 2.3 + 0.4)
	return base * clampf(g, 0.15, 1.1)


func build() -> void :
	collider = GPUParticlesCollisionHeightField3D.new()
	collider.size = Vector3(72, 30, 64)
	collider.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_256
	collider.follow_camera_enabled = true
	collider.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED


	collider.heightfield_mask = 1
	add_child(collider)

	_rain_mat = _streak_material(Color(0.78, 0.84, 0.95, 0.22))
	rain = _emitter(RAIN_MAX, 0.4, RAIN_HEIGHT)
	rain.draw_pass_1 = QuadMesh.new()
	rain.material_override = _rain_mat
	var rp: ParticleProcessMaterial = rain.process_material
	rp.emission_box_extents = Vector3(34, 0.8, 26)
	rp.spread = 4
	rp.initial_velocity_min = 11
	rp.initial_velocity_max = 15
	rp.gravity = Vector3(0, -9, 0)
	rp.scale_min = 0.45
	rp.scale_max = 1.1
	rp.particle_flag_align_y = true
	rp.color_initial_ramp = _ramp(Color(0.62, 0.66, 0.72, 0.35), Color(1, 1, 1, 1))
	rp.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	rp.sub_emitter_mode = ParticleProcessMaterial.SUB_EMITTER_AT_COLLISION
	rp.sub_emitter_amount_at_collision = 1


	splash = _emitter(SPLASH_MAX, 0.22, 0.0)
	splash.emitting = true
	splash.amount_ratio = 1.0
	var splash_mesh: = PlaneMesh.new()
	splash_mesh.size = Vector2(0.3, 0.3)
	splash.draw_pass_1 = splash_mesh
	var sm: = _ring_material(Color(0.85, 0.88, 0.94, 0.4), 1.0)
	splash.material_override = sm
	var spm: ParticleProcessMaterial = splash.process_material
	spm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_POINT
	spm.direction = Vector3.UP
	spm.initial_velocity_min = 0.0
	spm.initial_velocity_max = 0.0
	spm.gravity = Vector3.ZERO
	spm.scale_min = 0.6
	spm.scale_max = 1.5
	rain.sub_emitter = rain.get_path_to(splash)

	ripples = _emitter(RIPPLE_MAX, 1.0, 0.0)
	var ripple_mesh: = PlaneMesh.new()
	ripple_mesh.size = Vector2(0.5, 0.5)
	ripples.draw_pass_1 = ripple_mesh
	_ripple_mat = _ring_material(Color(0.8, 0.85, 0.92, 0.22), 0.0)
	_ripple_mat.set_shader_parameter("puddle_mask", true)
	ripples.material_override = _ripple_mat
	var rip: ParticleProcessMaterial = ripples.process_material
	rip.emission_box_extents = Vector3(28, 0, 22)
	rip.initial_velocity_min = 0.0
	rip.initial_velocity_max = 0.0
	rip.gravity = Vector3.ZERO
	rip.scale_min = 0.4
	rip.scale_max = 1.0

	snow = _emitter(SNOW_MAX, 2.8, SNOW_HEIGHT)
	var flake: = QuadMesh.new()
	flake.size = Vector2(0.16, 0.16)
	snow.draw_pass_1 = flake
	snow.material_override = _flake_material()
	var sp: ParticleProcessMaterial = snow.process_material
	sp.emission_box_extents = Vector3(46, 0.8, 32)
	sp.spread = 25
	sp.gravity = Vector3(0, -0.6, 0)
	sp.scale_min = 0.35
	sp.scale_max = 1.7
	sp.angular_velocity_min = -90
	sp.angular_velocity_max = 90

	sp.turbulence_enabled = true
	sp.turbulence_noise_strength = 2.2
	sp.turbulence_noise_scale = 6.0
	sp.turbulence_influence_min = 0.08
	sp.turbulence_influence_max = 0.25



	_gale_mat = _streak_material(Color(0.6, 0.66, 0.76, 0.5))
	gale = _emitter(GALE_MAX, 1.2, 3.6)
	gale.draw_pass_1 = QuadMesh.new()
	gale.material_override = _gale_mat
	var gp: ParticleProcessMaterial = gale.process_material
	gp.emission_box_extents = Vector3(40, 1.6, 30)
	gp.direction = Vector3(1, -0.12, 0.3).normalized()
	gp.spread = 6
	gp.initial_velocity_min = 16
	gp.initial_velocity_max = 22
	gp.scale_min = 0.5
	gp.scale_max = 1.2
	gp.particle_flag_align_y = true

	_curtain_mat = ShaderMaterial.new()
	_curtain_mat.shader = load("res://assets/weather/curtain.gdshader")
	var streaks: = NoiseTexture2D.new()
	streaks.width = 256
	streaks.height = 256
	streaks.seamless = true
	streaks.generate_mipmaps = true
	var n: = FastNoiseLite.new()
	n.frequency = 0.05
	n.seed = 41
	streaks.noise = n
	_curtain_mat.set_shader_parameter("streaks", streaks)
	for i in 2:
		var q: = MeshInstance3D.new()
		var qm: = QuadMesh.new()
		qm.size = Vector2(90, 20)
		q.mesh = qm
		q.material_override = _curtain_mat
		q.layers = LAYER
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		q.visible = false
		curtain.append(q)
		add_child(q)




func _emitter(amount: int, lifetime: float, height: float) -> GPUParticles3D:
	var e: = GPUParticles3D.new()
	e.amount = amount / 2 if OS.has_feature("mobile") else amount
	e.amount_ratio = 0.0
	e.lifetime = lifetime
	e.local_coords = false
	e.fixed_fps = 0
	e.emitting = false
	e.layers = LAYER
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	e.visibility_aabb = AABB(Vector3(-45, - height - 2, -40), Vector3(90, height + 6, 80))
	e.set_meta("height", height)
	var pm: = ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.direction = Vector3(0, -1, 0)
	e.process_material = pm
	add_child(e)
	return e


func _streak_material(c: Color) -> ShaderMaterial:
	var m: = ShaderMaterial.new()
	m.shader = load("res://assets/weather/rain_streak.gdshader")
	m.set_shader_parameter("tint", c)
	return m


func _ring_material(c: Color, burst: float) -> ShaderMaterial:
	var m: = ShaderMaterial.new()
	m.shader = load("res://assets/weather/ripple.gdshader")
	m.set_shader_parameter("tint", c)
	m.set_shader_parameter("burst", burst)
	return m



func _flake_material() -> ShaderMaterial:
	var m: = ShaderMaterial.new()
	m.shader = load("res://assets/weather/flake.gdshader")
	var soft: = GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(1.0, 0.5)
	soft.width = 32
	soft.height = 32
	var g: = Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(0.7, 0.72, 0.78, 0))
	g.add_point(0.45, Color(0.95, 0.96, 1.0, 1))
	g.add_point(0.75, Color(0.72, 0.75, 0.82, 0.8))
	soft.gradient = g
	m.set_shader_parameter("flake_tex", soft)
	return m


func _ramp(a: Color, b: Color) -> GradientTexture1D:
	var t: = GradientTexture1D.new()
	var g: = Gradient.new()
	g.set_color(0, a)
	g.set_color(1, b)
	t.gradient = g
	return t



func set_cover(cover_mat: ShaderMaterial) -> void :
	for key in ["patches", "detail", "patch_scale", "detail_scale", "detail_mix"]:
		_ripple_mat.set_shader_parameter(key, cover_mat.get_shader_parameter(key))


func set_cover_amount(amount: float) -> void :
	_ripple_mat.set_shader_parameter("coverage", amount)




func bind_ground(world: Node) -> void :
	var seen: = {}
	for c in world.get_children():
		if not c is MeshInstance3D:
			continue
		var flat: bool = (c.mesh is PlaneMesh and c.mesh.size.x >= 8.0) or (c.mesh is CylinderMesh and c.mesh.height <= 0.05)
		var m = c.material_override
		if flat and m is StandardMaterial3D and not seen.has(m):
			seen[m] = true
			_wet_surfaces.append({"mat": m, "color": m.albedo_color, "rough": m.roughness})




func set_levels(rain_level: float, snow_level: float, wind: float, cover_kind: String) -> void :
	_wind = wind
	rain.emitting = rain_level > 0.01
	rain.amount_ratio = rain_level
	_rain_mat.set_shader_parameter("tint", Color(0.78, 0.84, 0.95, lerpf(0.16, 0.42, rain_level)))
	_rain_mat.set_shader_parameter("length_mult", lerpf(0.7, 1.4, rain_level))
	var ripple: = rain_level if cover_kind == "puddles" else 0.0
	ripples.emitting = ripple > 0.01
	ripples.amount_ratio = ripple
	snow.emitting = snow_level > 0.01
	snow.amount_ratio = snow_level
	var gust_level: = snow_level * clampf((wind - 0.4) / 0.6, 0.0, 1.0)
	gale.emitting = gust_level > 0.01
	gale.amount_ratio = gust_level

	var heavy: = maxf(clampf((rain_level - 0.4) / 0.6, 0.0, 1.0) * 0.4, clampf((snow_level - 0.3) / 0.7, 0.0, 1.0) * 0.55)
	_curtain_alpha = heavy
	var snowing: = snow_level > rain_level
	_curtain_mat.set_shader_parameter("tint", Color(0.86, 0.89, 0.93, heavy) if snowing else Color(0.66, 0.7, 0.76, heavy))
	_curtain_mat.set_shader_parameter("stretch", Vector2(6.0, 2.0) if snowing else Vector2(14.0, 0.9))
	_curtain_mat.set_shader_parameter("scroll", Vector2(-0.9 * wind, 0.25) if snowing else Vector2(-0.3 * wind, 1.4))
	for q in curtain:
		q.visible = heavy > 0.01



static func nearest_rooms(rects: Array[Rect2], pos: Vector3) -> PackedVector4Array:
	var p: = Vector2(pos.x, pos.z)
	var near: = rects.filter( func(r: Rect2): return r.grow(ROOM_RANGE).has_point(p))
	near.sort_custom( func(a: Rect2, b: Rect2): return a.get_center().distance_to(p) < b.get_center().distance_to(p))
	var out: = PackedVector4Array()
	for r in near.slice(0, MAX_ROOMS):
		out.append(Vector4(r.position.x, r.position.y, r.end.x, r.end.y))
	return out



static func sheltered(p: Vector2, rooms: PackedVector4Array) -> bool:
	for r in rooms:
		if p.x > r.x and p.x < r.z and p.y > r.y and p.y < r.w:
			return true
	return false


func set_rooms(rooms: PackedVector4Array) -> void :
	var padded: = rooms.duplicate()
	padded.resize(MAX_ROOMS)
	for m in [rain.material_override, splash.material_override, ripples.material_override, snow.material_override, gale.material_override]:
		m.set_shader_parameter("rooms", padded)
		m.set_shader_parameter("room_count", rooms.size())


func curtain_alpha() -> float:
	return _curtain_alpha


func update(delta: float, t: float, player_pos: Vector3, rain_level: float, snow_level: float, wind: float, cover_kind: String, wets: bool) -> void :
	var w: = gust(wind, t)

	if player_pos.distance_to(_rooms_at) > 8.0:
		_rooms_at = player_pos
		if _rects.is_empty():
			_rects = MapLayout.building_rects(false)
		set_rooms(nearest_rooms(_rects, player_pos))
	set_levels(rain_level, snow_level, w, cover_kind)
	var rp: ParticleProcessMaterial = rain.process_material
	rp.direction = Vector3(0.7 * w, -1, 0.25 * w).normalized()
	rain.position = player_pos + Vector3(-6 * w, RAIN_HEIGHT, -4)
	ripples.position = player_pos + Vector3(0, -0.02, -4)


	var sp: ParticleProcessMaterial = snow.process_material
	sp.direction = Vector3(w, -0.15 - 0.85 * (1.0 - w), 0.3 * w).normalized()
	sp.initial_velocity_min = 0.8 + 9 * w
	sp.initial_velocity_max = 1.8 + 12 * w
	snow.position = player_pos + Vector3(-16 * w, SNOW_HEIGHT, -4 - 4 * w)
	gale.position = player_pos + Vector3(-22, 3.6, -8)

	for i in curtain.size():
		curtain[i].position = player_pos + Vector3(0, 8.0, -20.0 - 12.0 * i)
	wetness = wetness_step(wetness, rain_level if wets else 0.0, delta)
	for s in _wet_surfaces:
		var m: StandardMaterial3D = s.mat
		m.albedo_color = (s.color as Color).darkened(0.4 * wetness)
		m.roughness = lerpf(s.rough, 0.2, wetness)
