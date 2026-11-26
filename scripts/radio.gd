class_name Radio
extends Node3D






const SPOTS: = [
	Vector3(-34, 0, -152), 
	Vector3(-246, 0, -186), 
	Vector3(-186, 0, -150), 
	Vector3(-56, 0, 46), 
	Vector3(-240, 0, -100), 
	Vector3(-100, 0, -45), 
]
const PICKUP_RANGE: = 2.5
const HEAR_RANGE: = 25.0

var _led: MeshInstance3D
var _led_mat: StandardMaterial3D
var _t: = 0.0


static func pick_spot(rng: RandomNumberGenerator) -> Vector3:
	return SPOTS[rng.randi() % SPOTS.size()]


func build() -> void :
	var body: = StandardMaterial3D.new()
	body.albedo_color = Color("3a3226")
	body.roughness = 0.7
	var grille: = StandardMaterial3D.new()
	grille.albedo_color = Color("141414")
	var chrome: = StandardMaterial3D.new()
	chrome.albedo_color = Color("b8b8b8")
	chrome.metallic = 0.9
	chrome.roughness = 0.25

	_add_box(Vector3(0.9, 0.7, 0.9), Vector3(0, 0.35, 0), _mat(Color("5a4630")))
	_add_box(Vector3(0.7, 0.4, 0.28), Vector3(0, 0.9, 0), body)
	_add_box(Vector3(0.3, 0.28, 0.02), Vector3(-0.15, 0.9, 0.15), grille)
	_add_box(Vector3(0.22, 0.08, 0.02), Vector3(0.18, 0.98, 0.15), _mat(Color("d8c27a")))
	var antenna: = _add_box(Vector3(0.02, 0.8, 0.02), Vector3(0.25, 1.45, 0), chrome)
	antenna.rotation.z = -0.35
	_led_mat = StandardMaterial3D.new()
	_led_mat.albedo_color = Color("ff2a1a")
	_led_mat.emission_enabled = true
	_led_mat.emission = Color("ff2a1a")
	_led = _add_box(Vector3(0.05, 0.05, 0.02), Vector3(0.28, 0.84, 0.15), _led_mat)
	var glow: = OmniLight3D.new()
	glow.light_color = Color("ff6a3a")
	glow.light_energy = 0.8
	glow.omni_range = 3.0
	glow.position = Vector3(0, 1.2, 0.4)
	add_child(glow)
	var hiss: = AudioStreamPlayer3D.new()
	var stream: AudioStream = load("res://assets/audio/rain_loop.ogg").duplicate()
	if stream is AudioStreamOggVorbis:
		stream.loop = true
	hiss.stream = stream
	hiss.pitch_scale = 2.4
	hiss.volume_db = -6.0
	hiss.max_distance = HEAR_RANGE
	hiss.unit_size = 3.0
	hiss.autoplay = true
	hiss.position.y = 1.0
	add_child(hiss)


func _process(delta: float) -> void :
	_t += delta
	_led_mat.emission_energy_multiplier = 3.0 if fmod(_t, 1.2) < 0.25 else 0.2


func _add_box(size: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi: = MeshInstance3D.new()
	var b: = BoxMesh.new()
	b.size = size
	mi.mesh = b
	mi.position = pos
	mi.material_override = m
	add_child(mi)
	return mi


func _mat(c: Color) -> StandardMaterial3D:
	var m: = StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	return m
