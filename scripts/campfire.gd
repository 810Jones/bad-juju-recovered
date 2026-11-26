class_name Campfire
extends Node3D





const WOOD_COST: = 2
const BURN_SECONDS: = 240.0
const WARM_RADIUS: = 5.0

var fuel: = BURN_SECONDS
var _light: OmniLight3D
var _flames: CPUParticles3D



static func take_wood(run: Dictionary) -> bool:
	if Carry.count(run, "wood") < WOOD_COST:
		return false
	run.items.wood -= WOOD_COST
	if run.items.wood <= 0:
		run.items.erase("wood")
	return true


static func burn_rate(rain_level: float, season: String) -> float:
	return 1.0 + rain_level * (6.0 if season == "fall" else 3.5)


func lit() -> bool:
	return fuel > 0.0


func warms(pos: Vector3) -> bool:
	return lit() and Vector2(pos.x - position.x, pos.z - position.z).length() <= WARM_RADIUS



func tick(delta: float, rain_level: float, season: String) -> bool:
	fuel = maxf(0.0, fuel - delta * burn_rate(rain_level, season))
	if _light:

		var strength: = clampf(fuel / 60.0, 0.25, 1.0)
		_light.light_energy = strength * (2.2 + randf() * 0.6)
		_flames.scale_amount_min = 0.5 * strength
		_flames.scale_amount_max = 1.1 * strength
	return lit()


func _ready() -> void :
	var wood: = StandardMaterial3D.new()
	wood.albedo_color = Color("3b2a1c")
	for i in 3:
		var stick: = MeshInstance3D.new()
		var cm: = CylinderMesh.new()
		cm.top_radius = 0.07
		cm.bottom_radius = 0.08
		cm.height = 0.8
		stick.mesh = cm
		stick.material_override = wood
		stick.rotation = Vector3(PI / 2, i * TAU / 3, 0)
		stick.position.y = 0.08
		add_child(stick)
	_flames = CPUParticles3D.new()
	_flames.amount = 36
	_flames.lifetime = 0.7
	_flames.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_flames.emission_sphere_radius = 0.18
	_flames.direction = Vector3.UP
	_flames.spread = 12
	_flames.initial_velocity_min = 0.6
	_flames.initial_velocity_max = 1.3
	_flames.gravity = Vector3(0, 0.6, 0)
	var flame: = QuadMesh.new()
	flame.size = Vector2(0.2, 0.28)
	_flames.mesh = flame
	var fm: = StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.albedo_color = Color(1.0, 0.55, 0.18, 0.85)
	_flames.material_override = fm
	var fade: = Gradient.new()
	fade.set_color(0, Color(1.0, 0.85, 0.4, 1.0))
	fade.set_color(1, Color(0.8, 0.2, 0.05, 0.0))
	_flames.color_ramp = fade
	_flames.position.y = 0.2
	add_child(_flames)
	_light = OmniLight3D.new()
	_light.light_color = Color("ff8a3a")
	_light.omni_range = 7.0
	_light.position.y = 0.9
	add_child(_light)
