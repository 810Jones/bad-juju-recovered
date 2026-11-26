class_name Grenade
extends Node3D





signal burst(pos: Vector3, radius: float, dmg: int)

const FLIGHT: = 0.7

var kind: = "grenade"
var from: = Vector3.ZERO
var to: = Vector3.ZERO
var t: = 0.0
var burning: = 0.0
var tick: = 0.0
var done: = false
var cloudy: = false
var _body: Node3D
var _fire: CPUParticles3D
var _light: OmniLight3D


func throw(k: String, start: Vector3, target: Vector3) -> void :
	kind = k
	from = start
	to = target
	position = start
	_body = ShopInterior._throwable_model(kind)
	_body.scale = Vector3.ONE * 1.6
	add_child(_body)


func _process(delta: float) -> void :
	if done:
		return
	t += delta
	var spec: Dictionary = ShopStock.THROWABLES[kind]
	if t < FLIGHT:
		var f: = t / FLIGHT
		position = from.lerp(to, f) + Vector3(0, sin(f * PI) * 2.5, 0)
		_body.rotation.x += delta * 12.0
		return
	if burning > 0:
		burning -= delta
		tick -= delta
		if tick <= 0:
			tick = 0.5
			burst.emit(to, spec.radius, spec.dmg)
		if cloudy:
			if burning <= 0:
				done = true
				get_tree().create_timer(1.0).timeout.connect(queue_free)
			return
		_light.light_energy = 3.0 + randf() * 1.5
		if burning <= 0:
			_fire.emitting = false
			done = true
			get_tree().create_timer(1.2).timeout.connect(queue_free)
		return
	position = to
	if kind == "molotov":
		_body.visible = false
		_ignite(spec)
	elif t >= spec.fuse:
		if float(spec.get("cloud", 0.0)) > 0.0:
			_cloud(spec)
		else:
			_explode(spec)


func _cloud(spec: Dictionary) -> void :
	cloudy = true
	_body.visible = false
	burning = float(spec.cloud)
	tick = 0.0
	burst.emit(to, spec.radius, spec.dmg)
	var smoke: = MeshInstance3D.new()
	var ss: = SphereMesh.new()
	ss.radius = spec.radius * 0.45
	ss.height = spec.radius * 0.7
	smoke.mesh = ss
	var sm: = StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(0.55, 0.55, 0.52, 0.0)
	smoke.material_override = sm
	smoke.position.y = 1.0
	add_child(smoke)
	var tw: = create_tween()
	tw.tween_property(sm, "albedo_color:a", 0.55, 0.3)
	tw.tween_property(smoke, "scale", Vector3.ONE * 1.4, burning)
	tw.parallel().tween_property(sm, "albedo_color:a", 0.0, 1.2).set_delay(maxf(0.0, burning - 1.2))


func _ignite(spec: Dictionary) -> void :
	burning = spec.burn
	_fire = CPUParticles3D.new()
	_fire.amount = 90
	_fire.lifetime = 0.8
	_fire.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_fire.emission_sphere_radius = spec.radius * 0.8
	_fire.scale_amount_min = 0.3
	_fire.scale_amount_max = 0.7
	_fire.direction = Vector3.UP
	_fire.initial_velocity_min = 1.0
	_fire.initial_velocity_max = 2.5
	_fire.gravity = Vector3(0, 1.5, 0)
	var q: = QuadMesh.new()
	q.size = Vector2(0.6, 0.6)
	_fire.mesh = q
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	var soft: = GradientTexture2D.new()
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	var fade: = Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	soft.gradient = fade
	m.albedo_texture = soft
	q.material = m
	var g: = Gradient.new()
	g.set_color(0, Color(1.0, 0.75, 0.2, 0.9))
	g.set_color(1, Color(0.8, 0.15, 0.05, 0.0))
	_fire.color_ramp = g
	_fire.scale.y = 1.0
	add_child(_fire)
	_light = OmniLight3D.new()
	_light.position = Vector3(0, 1, 0)
	_light.light_color = Color("ff8a3a")
	_light.omni_range = spec.radius * 2.5
	add_child(_light)


func _explode(spec: Dictionary) -> void :
	done = true
	_body.visible = false
	burst.emit(to, spec.radius, spec.dmg)
	var flash: = OmniLight3D.new()
	flash.position = Vector3(0, 1.2, 0)
	flash.light_color = Color("ffd08a")
	flash.light_energy = 16.0
	flash.omni_range = spec.radius * 3.0
	add_child(flash)
	var ball: = MeshInstance3D.new()
	var s: = SphereMesh.new()
	s.radius = spec.radius * 0.4
	s.height = spec.radius * 0.8
	ball.mesh = s
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(1.0, 0.55, 0.15, 0.7)
	ball.material_override = m
	ball.position.y = 0.8
	ball.scale = Vector3.ONE * 0.3
	add_child(ball)
	var smoke: = MeshInstance3D.new()
	var ss: = SphereMesh.new()
	ss.radius = spec.radius * 0.35
	ss.height = spec.radius * 0.5
	smoke.mesh = ss
	var sm: = StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.albedo_color = Color(0.12, 0.11, 0.1, 0.0)
	smoke.material_override = sm
	smoke.position.y = 1.0
	add_child(smoke)
	var tw: = create_tween().set_parallel()
	tw.tween_property(ball, "scale", Vector3.ONE * 1.2, 0.25)
	tw.tween_property(m, "albedo_color:a", 0.0, 0.3)
	tw.tween_property(sm, "albedo_color:a", 0.55, 0.2)
	tw.tween_property(smoke, "scale", Vector3.ONE * 1.6, 1.4)
	tw.tween_property(smoke, "position:y", 2.5, 1.4)
	tw.tween_property(sm, "albedo_color:a", 0.0, 1.0).set_delay(0.4)
	tw.tween_property(flash, "light_energy", 0.0, 0.5)
	tw.chain().tween_callback(queue_free)
