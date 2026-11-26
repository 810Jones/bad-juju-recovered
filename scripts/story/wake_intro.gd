class_name WakeIntro
extends Node





signal finished

const SECONDS: = 8.2

const LIDS: = [[0.0, 1.0], [0.9, 1.0], [1.35, 0.5], [1.8, 0.58], [2.1, 1.0], [2.6, 1.0], [3.1, 0.22], 
	[3.55, 0.32], [3.8, 1.0], [4.05, 1.0], [4.7, 0.0], [SECONDS, 0.0]]
const LINES: = [[0.25, "omj_wake"], [2.3, "omj_wake_2"], [4.9, "omj_wake_3"]]
const SHADER: = "\nshader_type canvas_item;\nuniform sampler2D screen_tex : hint_screen_texture, filter_linear;\nuniform float blur = 0.0;\nuniform float dark = 0.0;\nuniform float lids = 1.0;\nvoid fragment() {\n\tvec2 px = SCREEN_PIXEL_SIZE * blur;\n\tvec3 c = vec3(0.0);\n\tfloat w = 0.0;\n\tfor (int i = -2; i <= 2; i++) {\n\t\tfor (int j = -2; j <= 2; j++) {\n\t\t\tfloat k = exp(-float(i * i + j * j) / 4.0);\n\t\t\tc += texture(screen_tex, SCREEN_UV + vec2(float(i), float(j)) * px).rgb * k;\n\t\t\tw += k;\n\t\t}\n\t}\n\tc /= w;\n\tfloat y = abs(UV.y - 0.5) * 2.0;\n\tfloat x = abs(UV.x - 0.5) * 2.0;\n\tfloat open_h = (1.0 - lids) * (1.0 - x * x * 0.45);\n\tfloat lid = smoothstep(open_h, open_h + 0.12, y);\n\tfloat vig = smoothstep(0.45, 1.25, length((UV - 0.5) * vec2(1.25, 1.0)) * 1.45);\n\tc *= (1.0 - dark) * (1.0 - vig * 0.65);\n\tCOLOR = vec4(mix(c, vec3(0.0), lid), 1.0);\n}\n"



























var main: Node
var t: = 0.0
var _layer: CanvasLayer
var _mat: ShaderMaterial
var _fwd: = Vector3(-1, 0, 0)
var _right: = Vector3(0, 0, -1)
var _said: = {}
var _done: = false
var _fov0: = 70.0
var _lamp: OmniLight3D


func _ready() -> void :
	var player: Node3D = main.player
	player.visible = false
	var f: Vector3 = - player.global_basis.z
	f.y = 0.0
	if f.length() > 0.1:
		_fwd = f.normalized()
	_right = _fwd.cross(Vector3.UP).normalized()
	var story: = StoryDirector.of(main)
	if story.omj and is_instance_valid(story.omj):
		story.omj.position = player.position + _fwd * 1.35 + _right * 0.2
		story.omj.face(player.position)
		story.omj.play("idle")
		story.omj.visible = true
	_layer = CanvasLayer.new()
	_layer.layer = 39
	add_child(_layer)
	var rect: = ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var sh: = Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	rect.material = _mat
	_layer.add_child(rect)
	_fov0 = main.camera.fov

	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.68, 0.38)
	_lamp.light_energy = 2.2
	_lamp.omni_range = 5.0
	_lamp.position = player.position + _fwd * 0.9 - _right * 0.6 + Vector3(0, 1.3, 0)
	main.world.add_child(_lamp)
	_apply(0.0)
	print("wake_intro: start at %s" % player.position)


func _lids(at: float) -> float:
	for i in range(1, LIDS.size()):
		if at <= float(LIDS[i][0]):
			var a: Array = LIDS[i - 1]
			var b: Array = LIDS[i]
			var k: = (at - float(a[0])) / maxf(0.001, float(b[0]) - float(a[0]))
			return lerpf(float(a[1]), float(b[1]), smoothstep(0.0, 1.0, k))
	return 0.0


func _apply(at: float) -> void :
	var story: = StoryDirector.of(main)
	var player: Node3D = main.player
	var cam: Camera3D = main.camera
	var k: = clampf(at / SECONDS, 0.0, 1.0)
	_mat.set_shader_parameter("lids", _lids(at))
	_mat.set_shader_parameter("blur", lerpf(9.0, 0.0, smoothstep(2.8, 7.2, at)))
	_mat.set_shader_parameter("dark", lerpf(0.4, 0.0, smoothstep(1.0, 6.0, at)))

	var h: = lerpf(0.55, 1.1, smoothstep(3.6, 5.2, at))
	h = lerpf(h, 1.62, smoothstep(5.4, 7.0, at))
	var sway: = lerpf(1.0, 0.15, k)
	var eye: Vector3 = player.position + Vector3(0, h, 0) - _fwd * lerpf(0.25, 0.0, k)
	eye += _right * sin(at * 1.1) * 0.05 * sway + Vector3(0, sin(at * 1.7) * 0.025 * sway, 0)
	var look: = player.position + _fwd * 3.0 + Vector3(0, 1.5, 0)
	if story.omj and is_instance_valid(story.omj):
		look = story.omj.position + Vector3(0, 1.55, 0)

	var up: = eye + _fwd * 0.4 + Vector3(0, 3.0, 0)
	look = up.lerp(look, smoothstep(1.0, 4.4, at))
	look += _right * sin(at * 0.8) * 0.35 * sway
	cam.look_at_from_position(eye, look, Vector3.UP)
	cam.rotate_object_local(Vector3(0, 0, 1), sin(at * 1.3) * 0.09 * sway)
	cam.fov = _fov0 + sin(at * 0.9) * 2.5 * sway
	for l in LINES:
		if at >= float(l[0]) and not _said.has(l[1]):
			_said[l[1]] = true
			story.say(str(l[1]))


var _yell_shot: = false


func _process(delta: float) -> void :
	if _done:
		return
	if main.get("mode") != "intro":
		_finish()
		return
	t += delta
	_apply(t)
	var story: = StoryDirector.of(main)
	if story.omj and is_instance_valid(story.omj):
		story.omj.face(main.player.position)

		story.omj.set_talk("yell" if t >= 0.25 and t < 4.7 else ("talk" if t < 7.0 else ""))
		if t >= 3.0 and not _yell_shot and str(main.get("debug_intro_auto")) != "" and str(main.get("shot_out")) != "":
			_yell_shot = true
			main._take_shot("%s/intro_wake_yell.png" % main.shot_out, false)
	if t >= SECONDS:
		_finish()


func _finish() -> void :
	if _done:
		return
	_done = true
	main.camera.fov = _fov0
	if _lamp and is_instance_valid(_lamp):
		_lamp.queue_free()
	StoryDirector.of(main).hide_say()
	var st: = StoryDirector.of(main)
	if st.omj and is_instance_valid(st.omj):
		st.omj.set_talk("")
	print("wake_intro: done")
	finished.emit()
	queue_free()
