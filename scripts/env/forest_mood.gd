extends Node3D

const _Forest = preload("res://scripts/env/forest_world.gd")
# Gray or green fog from the forest zone. No blue.


var _sky: Sky
var _day: PanoramaSkyMaterial


func _ready() -> void:
	var tex := load("res://assets/cc0/hdri/phalzer_forest_01_1k.hdr") as Texture2D
	_day = PanoramaSkyMaterial.new()
	_day.panorama = tex
	_sky = Sky.new()
	_sky.sky_material = _day


func apply(env: Environment, sun: DirectionalLight3D, x: float, z: float, night: float) -> void:
	if env == null:
		return
	env.sky = _sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	var fog: Dictionary = _Forest.fog_for(x, z)
	var night_k := clampf(night, 0.0, 1.0)
	var gray := Color(0.16, 0.17, 0.16)
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = (fog.color as Color).lerp(gray, night_k)
	env.fog_density = float(fog.density) * lerpf(1.0, 1.35, night_k)
	env.ambient_light_energy = lerpf(0.85, 0.22, night_k)
	_day.energy_multiplier = lerpf(1.05, 0.08, night_k)
	if sun:
		sun.light_energy = lerpf(1.15, 0.08, night_k)
		sun.light_color = Color(1.0, 0.95, 0.82).lerp(Color(0.62, 0.64, 0.6), night_k)
