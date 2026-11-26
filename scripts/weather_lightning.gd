class_name WeatherLightning
extends Node3D





const HIT_CHANCE: = 0.1
const DAMAGE: = 80.0
const STUN: = 3.5
const INTERVAL_MIN: = 10.0
const INTERVAL_MAX: = 40.0

const MISS_NEAR: = 6.0
const MISS_FAR: = 26.0
const BOLT_SECONDS: = 0.25

var rng: = RandomNumberGenerator.new()
var _wait: = -1.0
var _bolt: MeshInstance3D
var _glow: OmniLight3D
var _bolt_t: = 0.0
var _bolt_duration: = BOLT_SECONDS
var _glow_peak: = 12.0


static func strikes_in(weather: Dictionary) -> bool:
	return weather.get("stage", "") == "severe thunderstorm"


static func damage(run: Dictionary) -> float:
	return DAMAGE * Difficulty.hazard_mult(run)


static func roll_hit(r: RandomNumberGenerator) -> bool:
	return r.randf() < HIT_CHANCE


func _init() -> void :
	rng.randomize()



func step(delta: float, active: bool, player_pos: Vector3) -> Dictionary:
	if not active:
		_wait = -1.0
		return {}
	if _wait < 0.0:
		_wait = rng.randf_range(INTERVAL_MIN, INTERVAL_MAX)
	_wait -= delta
	if _wait > 0.0:
		return {}
	_wait = rng.randf_range(INTERVAL_MIN, INTERVAL_MAX)
	if roll_hit(rng):
		return {"point": player_pos, "hit": true}
	var a: = rng.randf() * TAU
	var d: = rng.randf_range(MISS_NEAR, MISS_FAR)
	return {"point": player_pos + Vector3(cos(a) * d, 0, sin(a) * d), "hit": false}



func show_strike(point: Vector3, reduced: = false) -> void :
	if _bolt == null:
		_bolt = MeshInstance3D.new()
		var m: = StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(0.9, 0.93, 1.0)
		_bolt.material_override = m
		_bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_bolt)
		_glow = OmniLight3D.new()
		_glow.light_color = Color(0.8, 0.86, 1.0)
		_glow.omni_range = 22.0
		add_child(_glow)
	var im: = ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	var top: = Vector3(rng.randf_range(-3, 3), 40, rng.randf_range(-3, 3))
	var prev: = top
	for i in range(1, 13):
		var f: = i / 12.0
		var next: = top.lerp(Vector3.ZERO, f) + (Vector3(rng.randf_range(-1.2, 1.2), 0, rng.randf_range(-1.2, 1.2)) if i < 12 else Vector3.ZERO)
		var w: = lerpf(0.35, 0.12, f)
		for v in [prev - Vector3(w, 0, 0), prev + Vector3(w, 0, 0), next + Vector3(w, 0, 0), prev - Vector3(w, 0, 0), next + Vector3(w, 0, 0), next - Vector3(w, 0, 0)]:
			im.surface_add_vertex(v)
		prev = next
	im.surface_end()
	_bolt.mesh = im
	_bolt.global_position = point
	_glow.global_position = point + Vector3(0, 2, 0)
	_bolt_duration = 0.12 if reduced else BOLT_SECONDS
	_glow_peak = 1.5 if reduced else 12.0
	(_bolt.material_override as StandardMaterial3D).albedo_color = Color(0.35, 0.42, 0.5) if reduced else Color(0.9, 0.93, 1.0)
	_bolt_t = _bolt_duration
	_bolt.visible = true
	_glow.visible = true
	_glow.light_energy = _glow_peak


func _process(delta: float) -> void :
	if _bolt == null or not _bolt.visible:
		return
	_bolt_t -= delta
	_glow.light_energy = _glow_peak * maxf(_bolt_t / _bolt_duration, 0.0)
	if _bolt_t <= 0.0:
		_bolt.visible = false
		_glow.visible = false
