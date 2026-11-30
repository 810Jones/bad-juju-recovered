class_name EnvFx
extends Node









const SKY_SHADER: = preload("res://scripts/env/env_sky.gdshader")
const RIPPLE_SHADER: = preload("res://scripts/env/env_ripple.gdshader")
const UNDER_SHADER: = preload("res://scripts/env/env_underwater.gdshader")
const RIPPLES: = 8
const RIPPLE_LIFE: = 1.4
const RIPPLE_EVERY: = 0.35
const RIPPLE_SIZE: = 2.6

const SUN_DAY: = 0.9
const SUN_NIGHT: = 0.2
const FOG_SKY: = 0.35
const PANO_FOG_SKY: = 0.5

var world: Node
var game: Node
var sky_mat: ShaderMaterial
# Poly Haven panorama sky (when the EXR is present); dimmed by the weather tint and night.
var pano_mat: PanoramaSkyMaterial
var night: = 0.0
var splash: CPUParticles3D
var ripples: Array[MeshInstance3D] = []
var ripple_age: Array[float] = []
var overlay: CanvasLayer
var overlay_rect: ColorRect
var under_mat: ShaderMaterial
var _under: = 0.0
var _ripple_t: = 0.0
var _next_ripple: = 0
var _last_pos: = Vector3.ZERO
var _time: = 0.0
var _flicker: = 0.0
var _prev_state: = "dry"
var splashes: = 0



static func night_from_sun(energy: float) -> float:
	return clampf((SUN_DAY - energy) / (SUN_DAY - SUN_NIGHT), 0.0, 1.0)


func setup(w: Node) -> void :
	world = w
	game = w.game
	name = "EnvFx"
	_build_sky()
	_build_splash()
	_build_ripples()
	_build_overlay()
	if world.has_signal("water_state_changed"):
		world.water_state_changed.connect(_on_water)


func _build_sky() -> void :
	var env: Environment = game.get("env")
	if env == null:
		return
	var pano: = EnvPolyhaven.sky_texture()
	if pano:
		pano_mat = PanoramaSkyMaterial.new()
		pano_mat.panorama = pano
		pano_mat.filter = true
		var psky: = Sky.new()
		psky.sky_material = pano_mat
		psky.radiance_size = Sky.RADIANCE_SIZE_32
		psky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
		env.sky = psky
		env.background_mode = Environment.BG_SKY
		env.fog_sky_affect = PANO_FOG_SKY
		_sync_sky(env)
		return
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = SKY_SHADER
	var tex: = EnvAssets.texture("sky_clouds")
	if tex:
		sky_mat.set_shader_parameter("clouds", tex)
	var sky: = Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.fog_sky_affect = FOG_SKY
	_sync_sky(env)


func _sync_sky(env: Environment) -> void :
	if pano_mat:
		# Follow the weather sky colour's brightness, and drop hard at night so the mood stays dark.
		var c: Color = env.background_color
		var lum: = c.r * 0.299 + c.g * 0.587 + c.b * 0.114
		pano_mat.energy_multiplier = clampf(lum / 0.55, 0.04, 1.4) * lerpf(1.0, 0.18, night)
		return
	if sky_mat == null:
		return
	sky_mat.set_shader_parameter("tint", env.background_color)
	sky_mat.set_shader_parameter("horizon", env.fog_light_color if env.fog_enabled else env.background_color)
	sky_mat.set_shader_parameter("night", night)


func _build_splash() -> void :
	splash = CPUParticles3D.new()
	splash.name = "Splash"
	splash.emitting = false
	splash.one_shot = true
	splash.amount = 28
	splash.lifetime = 0.9
	splash.explosiveness = 0.95
	splash.direction = Vector3.UP
	splash.spread = 35.0
	splash.initial_velocity_min = 2.5
	splash.initial_velocity_max = 5.0
	splash.gravity = Vector3(0, -12, 0)
	splash.scale_amount_min = 0.6
	splash.scale_amount_max = 1.4
	var drop: = SphereMesh.new()
	drop.radius = 0.06
	drop.height = 0.12
	drop.radial_segments = 6
	drop.rings = 3
	splash.mesh = drop
	var m: = StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.78, 0.86, 0.8, 0.8)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	splash.material_override = m
	splash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world_root().add_child(splash)


func _build_ripples() -> void :
	var q: = QuadMesh.new()
	q.size = Vector2(RIPPLE_SIZE, RIPPLE_SIZE)
	q.orientation = PlaneMesh.FACE_Y
	for i in RIPPLES:
		var mi: = MeshInstance3D.new()
		mi.name = "Ripple%d" % i
		mi.mesh = q
		var m: = ShaderMaterial.new()
		m.shader = RIPPLE_SHADER
		m.set_shader_parameter("age", 1.0)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visible = false
		_world_root().add_child(mi)
		ripples.append(mi)
		ripple_age.append(1.0)


func _build_overlay() -> void :
	overlay = CanvasLayer.new()
	overlay.name = "UnderwaterLayer"
	overlay.layer = 1
	overlay.visible = false
	overlay_rect = ColorRect.new()
	overlay_rect.name = "Underwater"
	overlay_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under_mat = ShaderMaterial.new()
	under_mat.shader = UNDER_SHADER
	under_mat.set_shader_parameter("strength", 0.0)
	overlay_rect.material = under_mat
	overlay.add_child(overlay_rect)
	add_child(overlay)


func _world_root() -> Node:
	var w: Node = game.get("world")
	return w if w else self


func _player_pos() -> Variant:
	var pl: Node3D = game.get("player")
	return pl.global_position if pl and pl.is_inside_tree() else null



func _on_water(state: String, in_water: bool, _underwater: bool, _depth: float) -> void :
	var was: = _prev_state
	_prev_state = state
	if not in_water:
		return
	if was == "dry" or (was == "under" and state != "under"):
		var p: Variant = _player_pos()
		if p != null:
			splash_at(_surface(p))
		splashes += 1



static func _surface(p: Vector3) -> Vector3:
	return Vector3(p.x, EnvWater.SURFACE_Y + 0.02, p.z)


func splash_at(p: Vector3) -> void :
	splash.global_position = p
	splash.restart()
	splash.emitting = true
	ripple_at(p)


func ripple_at(p: Vector3) -> void :
	var mi: = ripples[_next_ripple]
	mi.global_position = p
	mi.visible = true
	ripple_age[_next_ripple] = 0.0
	_next_ripple = (_next_ripple + 1) % RIPPLES


func _process(delta: float) -> void :
	if game == null:
		return
	_time += delta
	var sun: DirectionalLight3D = game.get("sun")
	var inside: bool = world.has_method("inside") and world.inside()
	if sun and not inside:
		night = lerpf(night, night_from_sun(sun.light_energy), minf(1.0, delta * 0.8))
	var env: Environment = game.get("env")
	if env:
		_sync_sky(env)
	_sync_night(delta, inside)
	_bob()
	_water(delta, inside)


func _sync_night(delta: float, inside: bool) -> void :
	var on: = smoothstep(0.35, 0.75, night)
	EnvDressing.window_material().set_shader_parameter("night", on)
	for i in range(EnvDressing.night_mats.size() - 1, -1, -1):
		var e: Array = EnvDressing.night_mats[i]
		if not is_instance_valid(e[0]):
			EnvDressing.night_mats.remove_at(i)
			continue
		var m: Material = e[0]
		if m is ShaderMaterial:
			(m as ShaderMaterial).set_shader_parameter("night", on)
		elif m is StandardMaterial3D:
			(m as StandardMaterial3D).emission_energy_multiplier = float(e[1]) * on
	for i in range(EnvDressing.lamps.size() - 1, -1, -1):
		var e: Array = EnvDressing.lamps[i]
		if not is_instance_valid(e[0]):
			EnvDressing.lamps.remove_at(i)
			continue
		var l: Light3D = e[0]
		l.visible = on > 0.05 and not inside
		l.light_energy = float(e[1]) * on

	_flicker -= delta
	if _flicker <= 0.0:
		_flicker = randf_range(0.05, 0.4)
		for l in get_tree().get_nodes_in_group("env_flicker"):
			var base: = float(l.get_meta("energy", 1.0))
			(l as Light3D).light_energy = base * (0.15 if randf() < 0.35 else 1.0)


func _bob() -> void :
	for i in range(EnvDressing.floaters.size() - 1, -1, -1):
		var f: Array = EnvDressing.floaters[i]
		if not is_instance_valid(f[0]):
			EnvDressing.floaters.remove_at(i)
			continue
		var n: Node3D = f[0]
		var t: = _time * 1.1 + float(f[2])
		n.position.y = float(f[1]) + sin(t) * float(f[3])
		n.rotation.z = sin(t * 0.7) * 0.06
		n.rotation.x = cos(t * 0.9) * 0.05


func _water(delta: float, inside: bool) -> void :
	var st: String = "dry" if inside else String(world.get("water_state"))
	var p: Variant = _player_pos()
	_ripple_t -= delta
	if st == "wade" or st == "swim":
		if p != null and _ripple_t <= 0.0 and (p as Vector3).distance_to(_last_pos) > 0.4:
			_ripple_t = RIPPLE_EVERY
			_last_pos = p
			ripple_at(_surface(p))
	if p != null and (st == "dry" or st == "under"):
		_last_pos = p
	for i in RIPPLES:
		if not ripples[i].visible:
			continue
		ripple_age[i] = minf(1.0, ripple_age[i] + delta / RIPPLE_LIFE)
		(ripples[i].material_override as ShaderMaterial).set_shader_parameter("age", ripple_age[i])
		if ripple_age[i] >= 1.0:
			ripples[i].visible = false
	var target: = 1.0 if st == "under" else 0.0
	_under = move_toward(_under, target, delta * 3.0)
	overlay.visible = _under > 0.01
	under_mat.set_shader_parameter("strength", _under)
