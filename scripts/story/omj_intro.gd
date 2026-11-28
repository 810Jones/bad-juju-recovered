class_name OmjIntro
extends Node







signal finished

const PAN_SECONDS: = 2.0
const WATCH_SECONDS: = 2.4
const C_BG: = Color(0.02, 0.035, 0.03, 0.9)
const C_EDGE: = Color(0.35, 1.0, 0.45, 0.75)
const C_GLOW: = Color(0.45, 1.0, 0.5)
const C_TEXT: = Color(0.93, 0.96, 0.9)
const FONT_PATH: = "res://assets/fonts/ProtestRevolution-Regular.ttf"
const PASTS: = [["A medic", "medic"], ["A mechanic", "mechanic"], ["A hunter", "hunter"], ["I don't remember", "forgot"]]

var main: Node
var skip_pan: = false
var t: = 0.0
var _phase: = "pan"
var _node: = ""
var _eye: = Vector3.ZERO
var _look0: = Vector3.ZERO
var _fov0: = 70.0
var _fwd: = Vector3(-1, 0, 0)
var _right: = Vector3(0, 0, -1)
var _omj_from: = Vector3.ZERO
var _omj_to: = Vector3.ZERO
var _layer: CanvasLayer
var _panel: PanelContainer
var _who: Label
var _line: Label
var _choices: GridContainer
var _name_row: HBoxContainer
var _name_edit: LineEdit
var _lamp: OmniLight3D
var _watch: Node3D
var _watch_glow: StandardMaterial3D
var _flash: ColorRect


var _speak_until: = 0.0
var _watch_on: = ""
var _watch_from: = Transform3D()
var _wrist_att: BoneAttachment3D
var _offer_shot: = false
var _phone: = false
var _done: = false


func _init() -> void :
	process_mode = Node.PROCESS_MODE_PAUSABLE



func set_hidden(on: bool) -> void :
	if _layer:
		_layer.visible = not on


func _ready() -> void :
	var player: Node3D = main.player
	player.visible = false
	var cam: Camera3D = main.camera
	_fov0 = 70.0
	var f: Vector3 = - player.global_basis.z
	f.y = 0.0
	if f.length() > 0.1:
		_fwd = f.normalized()
	_right = _fwd.cross(Vector3.UP).normalized()
	_eye = player.position + Vector3(0, 1.62, 0)
	_look0 = cam.global_position + - cam.global_basis.z * 3.0 if not skip_pan else player.position + _fwd * 3.0 + Vector3(0, 1.5, 0)
	var omj: = _omj()
	if omj:
		_omj_from = omj.position

		_omj_to = player.position + _fwd * 1.4 + _right * 0.45
		if skip_pan:
			omj.position = _omj_to
			_omj_from = _omj_to
		omj.visible = true
	_lamp = OmniLight3D.new()
	_lamp.light_color = Color(1.0, 0.68, 0.38)
	_lamp.light_energy = 2.0
	_lamp.omni_range = 5.0
	_lamp.position = player.position + _fwd * 0.7 - _right * 0.5 + Vector3(0, 1.4, 0)
	main.world.add_child(_lamp)
	_build_ui()
	if skip_pan:
		t = PAN_SECONDS
	_apply_camera(0.0)
	print("omj_intro: start skip_pan=%s" % skip_pan)


func _omj() -> Player:
	var story: = StoryDirector.of(main)
	return story.omj if story.omj and is_instance_valid(story.omj) else null


func _omj_head() -> Vector3:
	var omj: = _omj()
	return (omj.position if omj else main.player.position + _fwd * 1.2) + Vector3(0, 1.58, 0)


func _process(delta: float) -> void :
	if _done:
		return
	if main.get("mode") != "intro":
		_cleanup()
		return
	t += delta
	var omj: = _omj()
	if omj:
		var k: = smoothstep(0.0, 1.2, t)
		if _phase == "pan" and t < 1.3 and _omj_from.distance_to(_omj_to) > 0.05:
			omj.position = _omj_from.lerp(_omj_to, k)
			omj.face(_omj_to + (_omj_to - _omj_from))
			omj.play("walk", 0.5)
		else:
			omj.position = _omj_to
			omj.face(main.player.position)
			omj.play("idle")
		omj.set_talk(_talk_mode())
	if _watch_on == "omj":
		_place_watch_in_hand()
		if _phase == "talk" and t > _speak_until + 0.6 and not _offer_shot:
			_offer_shot = true
			_dev_shot("watch_offer")
	_apply_camera(delta)
	if _phase == "pan" and t >= PAN_SECONDS:
		_phase = "talk"
		_show("easy")
	elif _phase == "watch":
		_tick_watch(delta)



func _talk_mode() -> String:
	if _phase == "watch":
		return "give" if _watch_t < 0.5 else ""
	if _phase != "talk":
		return ""
	if t < _speak_until:
		return "talk"
	return "give" if _node == "watch" else ""


func _apply_camera(_delta: float) -> void :
	var cam: Camera3D = main.camera
	var k: = smoothstep(0.0, PAN_SECONDS, t)

	var target: = _omj_head() + Vector3(0, -0.32, 0)
	var look: = _look0.lerp(target, k)

	var b: = sin(t * 1.1) * 0.012
	var eye: = _eye + Vector3(0, b, 0) + _right * sin(t * 0.6) * 0.01
	if _phase == "watch":
		_frame_receive_camera(cam)
		return
	cam.look_at_from_position(eye, look, Vector3.UP)
	cam.fov = lerpf(_fov0, 55.0, k)


# The survivor mesh faces the opposite way from the node's forward. Frame that face and the raised wrist.
func _frame_receive_camera(cam: Camera3D) -> void:
	var player: Node3D = main.player
	var rise: = smoothstep(0.0, 0.4, _watch_t)
	var face: = -_fwd
	var eye: = player.global_position + face * 2.15 + _right * 0.85 + Vector3(0, 1.55, 0)
	var focus: = player.global_position + face * 0.55 + _right * 0.28 + Vector3(0, 1.25, 0)
	cam.look_at_from_position(eye, focus, Vector3.UP)
	cam.fov = lerpf(40.0, 32.0, rise)




func _say(id: String, args: = []) -> void :
	var text: = str(Omj.LINES.get(id, ""))
	if not args.is_empty():
		text = text % args
	_line.text = text
	_speak_until = t + clampf(text.length() * 0.06, 2.0, 6.0)
	StoryDirector.of(main)._play_voice(id)


func _dev_shot(tag: String) -> void :
	if str(main.get("debug_intro_auto")) == "" or str(main.get("shot_out")) == "":
		return
	main._take_shot("%s/intro_%s.png" % [main.shot_out, tag], false)


func _show(node: String) -> void :
	_node = node
	get_tree().create_timer(0.8).timeout.connect(_dev_shot.bind(node))
	_clear_choices()
	_name_row.visible = false
	_panel.visible = true
	match node:
		"easy":
			_say("omj_intro_easy")
			_choice("...Where am I?", func(): _show("name"))
		"name":
			_say("omj_intro_name")
			_name_row.visible = true
			_name_edit.text = _current_name()
			if not _phone:
				_name_edit.grab_focus()
		"named":
			_say("omj_intro_named", [_current_name()])
			_choice("Nice to meet you.", func(): _show("past"))
		"past":
			_say("omj_intro_past")
			for p in PASTS:
				_choice(str(p[0]), _pick_past.bind(str(p[1])))
		"past_reply":
			_say("omj_intro_past_" + StoryState.get_flag(_run(), "player_past"))
			_choice("Go on.", func(): _show("watch"))
		"watch":
			_say("omj_intro_watch")
			if _watch == null:
				_build_watch()
			_choice("Take the watch", _take_watch)
		"end":
			_say("omj_intro_end")
			_choice("Let's go.", _finish)


func _run() -> Dictionary:
	var r: Variant = main.get("run")
	return r if typeof(r) == TYPE_DICTIONARY else {}


func _current_name() -> String:
	var n: = str(main.profile.player_name).strip_edges()

	if n.begins_with("Player-") and n.length() == 11:
		return ""
	return n


func _submit_name(_t: = "") -> void :
	var n: = _name_edit.text.strip_edges().left(16)
	if n == "":
		n = "Stranger"
	main.profile.player_name = n
	main.profile.save()
	if main.ui and main.ui.name_edit:
		main.ui.name_edit.text = n
	_name_edit.release_focus()
	print("omj_intro: name set")
	_show("named")


func _pick_past(v: String) -> void :
	StoryState.set_flag(_run(), "player_past", v)
	_show("past_reply")




var _watch_t: = 0.0


func _take_watch() -> void :
	_phase = "watch"
	_watch_t = 0.0
	_panel.visible = false
	if _watch == null:
		_build_watch()
	_watch_from = _watch.global_transform
	_watch_on = "fly"
	_show_player_wrist()


func _build_watch() -> void :
	_watch = Node3D.new()
	var steel: = StandardMaterial3D.new()
	steel.albedo_color = Color(0.32, 0.33, 0.34)
	steel.metallic = 0.9
	steel.roughness = 0.38
	var strap: = StandardMaterial3D.new()
	strap.albedo_color = Color(0.13, 0.09, 0.06)
	strap.roughness = 0.85
	_watch_glow = StandardMaterial3D.new()
	_watch_glow.albedo_color = Color(0.05, 0.1, 0.06)
	_watch_glow.emission_enabled = true
	_watch_glow.emission = C_GLOW
	_watch_glow.emission_energy_multiplier = 0.0
	_watch_glow.roughness = 0.15
	var case: = MeshInstance3D.new()
	var cm: = CylinderMesh.new()
	cm.top_radius = 0.021
	cm.bottom_radius = 0.022
	cm.height = 0.011
	cm.radial_segments = 32
	case.mesh = cm
	case.material_override = steel
	_watch.add_child(case)
	var face: = MeshInstance3D.new()
	var fm: = CylinderMesh.new()
	fm.top_radius = 0.017
	fm.bottom_radius = 0.017
	fm.height = 0.002
	fm.radial_segments = 32
	face.mesh = fm
	face.position.y = 0.0062
	face.material_override = _watch_glow
	_watch.add_child(face)

	var ink: = StandardMaterial3D.new()
	ink.albedo_color = Color(0.02, 0.03, 0.02)
	ink.roughness = 0.6
	for spec in [[0.0, 0.011, 0.0016], [deg_to_rad(110.0), 0.0075, 0.002]]:
		var hand: = MeshInstance3D.new()
		var hm: = BoxMesh.new()
		hm.size = Vector3(spec[2], 0.0012, spec[1])
		hand.mesh = hm
		hand.material_override = ink
		var pivot: = Node3D.new()
		pivot.position.y = 0.0075
		pivot.rotation.y = spec[0]
		hand.position.z = - spec[1] * 0.5
		pivot.add_child(hand)
		_watch.add_child(pivot)
	for i in 12:
		var tick: = MeshInstance3D.new()
		var tm: = BoxMesh.new()
		tm.size = Vector3(0.0012, 0.001, 0.0035 if i % 3 == 0 else 0.002)
		tick.mesh = tm
		tick.material_override = ink
		var a: = TAU * i / 12.0
		tick.position = Vector3(sin(a) * 0.0145, 0.0074, - cos(a) * 0.0145)
		tick.rotation.y = - a
		_watch.add_child(tick)
	for s in [-1.0, 1.0]:

		var band: = MeshInstance3D.new()
		var bm: = BoxMesh.new()
		bm.size = Vector3(0.019, 0.004, 0.03)
		band.mesh = bm
		band.position = Vector3(0, -0.008, s * 0.034)
		band.rotation.x = s * deg_to_rad(35.0)
		band.material_override = strap
		_watch.add_child(band)

	for mi in _watch.find_children("*", "MeshInstance3D", true, false):
		mi.layers = 2
	if _lamp:
		_lamp.light_cull_mask = 1048575 & ~ 2

	main.world.add_child(_watch)
	_watch_on = "omj"
	_place_watch_in_hand()



func _place_watch_in_hand() -> void :
	var omj: = _omj()
	if _watch == null or omj == null:
		return
	var av: Variant = omj.get("avatar")
	var sk: Skeleton3D = av.body.skeleton if av and av.get("body") else null
	if sk == null:
		return
	var hb: = sk.find_bone("RightHand")
	var mb: = sk.find_bone("RightHandMiddle1")
	if hb < 0:
		return
	var hand: = sk.global_transform * sk.get_bone_global_pose(hb).origin
	var mid: = sk.global_transform * sk.get_bone_global_pose(mb).origin if mb >= 0 else hand
	var pos: = hand.lerp(mid, 0.75) + Vector3(0, 0.025, 0)
	var to_cam: Vector3 = (main.camera.global_position - pos).normalized()
	var along: = (mid - hand).normalized() if mid.distance_to(hand) > 0.001 else Vector3.RIGHT
	var x: = (along - to_cam * along.dot(to_cam)).normalized()
	if x.length() < 0.1:
		x = Vector3.RIGHT
	_watch.global_transform = Transform3D(Basis(x, to_cam, x.cross(to_cam)).orthonormalized(), pos)



# Watch case sits on the survivor's RightHand bone. Cylinder faces out from the wrist.
const WATCH_ON_WRIST: = Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.09, 0.02))


func _show_player_wrist() -> void:
	var player: Node3D = main.player
	player.visible = true
	var pose: CombatPose = player.avatar.pose if player.avatar else null
	if pose:
		pose.watch_w = 1.0
	_wrist_att = _ensure_wrist_attachment()


func _player_skeleton() -> Skeleton3D:
	var player: Node = main.player
	if player and player.avatar and player.avatar.body:
		return player.avatar.body.skeleton
	return null


func _ensure_wrist_attachment() -> BoneAttachment3D:
	var sk: = _player_skeleton()
	if sk == null:
		return null
	var existing: = sk.get_node_or_null("IntroWatch")
	if existing is BoneAttachment3D:
		return existing
	var bone: = "RightHand"
	if sk.find_bone(bone) < 0:
		for candidate in ["mixamorig:RightHand", "mixamorig_RightHand"]:
			if sk.find_bone(candidate) >= 0:
				bone = candidate
				break
	var att: = BoneAttachment3D.new()
	att.name = "IntroWatch"
	att.bone_name = bone
	sk.add_child(att)
	return att


func _drop_receive_pose() -> void:
	var player: Node3D = main.player
	if player and player.avatar and player.avatar.pose:
		player.avatar.pose.watch_w = 0.0
	if player and _phase != "watch":
		player.visible = false
	if _wrist_att and is_instance_valid(_wrist_att):
		_wrist_att.queue_free()
	_wrist_att = null


func _place_watch() -> void :
	if _watch == null or _watch_on != "fly":
		return
	if _wrist_att == null:
		return
	var k: = smoothstep(0.15, 0.7, _watch_t)
	var dst: Transform3D = _wrist_att.global_transform * WATCH_ON_WRIST
	_watch.global_transform = _watch_from.interpolate_with(dst, k)
	if _watch_t >= 0.7:
		_watch.reparent(_wrist_att)
		_watch.transform = WATCH_ON_WRIST
		_watch.scale = Vector3(1.7, 1.7, 1.7)
		_watch_on = "worn"


func _tick_watch(delta: float) -> void :
	var was: = _watch_t
	_watch_t += delta
	if was < 0.75 and _watch_t >= 0.75:
		_dev_shot("watch_in_hand")
	if was < 1.5 and _watch_t >= 1.5:
		_dev_shot("watch_hud_boot")
	_place_watch()

	if _watch_glow:
		_watch_glow.emission_energy_multiplier = 1.2 * smoothstep(0.7, 1.1, _watch_t) * (0.85 + 0.15 * sin(_watch_t * 20.0))
	if _watch_t >= 1.1 and not StoryState.has_watch(_run()):
		StoryState.give_watch(_run())
		_flash_hud()
		main.call("_on_watch_given")
	if _flash:
		_flash.color.a = 0.35 * (1.0 - smoothstep(1.1, 1.8, _watch_t)) * float(_watch_t >= 1.1)
	if _watch_t >= WATCH_SECONDS:
		_phase = "talk"
		if _watch and is_instance_valid(_watch):
			_watch.queue_free()
			_watch = null
		_watch_on = ""
		_drop_receive_pose()
		if main.has_method("_attach_wrist_watch"):
			main._attach_wrist_watch()
		_show("end")


func _flash_hud() -> void :
	_flash = ColorRect.new()
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash.color = Color(0.3, 1.0, 0.4, 0.0)
	_layer.add_child(_flash)
	_layer.move_child(_flash, 0)


func _finish() -> void :
	var run: = _run()

	if StoryState.step(run) == "go_to_camp":
		StoryState.ensure(run).omj_met = true
		var after: = StoryState.complete_step(run, "go_to_camp")
		if after != "":
			StoryDirector.of(main)._on_step_changed(after)
	_cleanup()
	finished.emit()


func _cleanup() -> void :
	if _done:
		return
	_done = true
	if _lamp and is_instance_valid(_lamp):
		_lamp.queue_free()
	if _watch and is_instance_valid(_watch):
		_watch.queue_free()
	_drop_receive_pose()
	var omj: = _omj()
	if omj:
		omj.set_talk("")
	if main.camera:
		main.camera.fov = _fov0
	print("omj_intro: done")
	queue_free()




func _font() -> Font:
	return load(FONT_PATH) if ResourceLoader.exists(FONT_PATH) else null


func _box(bg: Color, edge: Color, r: int, pad: int) -> StyleBoxFlat:
	var s: = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(2)
	s.set_corner_radius_all(r)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.7
	s.content_margin_bottom = pad * 0.7
	s.shadow_color = Color(C_GLOW, 0.25)
	s.shadow_size = 6
	return s


func _build_ui() -> void :
	var vp: Vector2 = main.get_viewport().get_visible_rect().size
	_phone = minf(vp.x, vp.y) < 500.0
	var fs: = 17 if _phone else 22
	_layer = CanvasLayer.new()
	_layer.layer = 41
	add_child(_layer)
	_panel = PanelContainer.new()
	_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var w: = minf(760.0, vp.x - 32.0)
	_panel.offset_left = - w * 0.5
	_panel.offset_right = w * 0.5
	_panel.offset_bottom = -12.0 if _phone else -28.0
	_panel.offset_top = _panel.offset_bottom
	_panel.add_theme_stylebox_override("panel", _box(C_BG, C_EDGE, 10, 12 if _phone else 18))
	_panel.visible = false
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 6 if _phone else 10)
	_panel.add_child(v)
	_who = Label.new()
	_who.text = Omj.NAME.to_upper()
	var f: = _font()
	if f:
		_who.add_theme_font_override("font", f)
	_who.add_theme_font_size_override("font_size", 15 if _phone else 19)
	_who.add_theme_color_override("font_color", C_GLOW)
	v.add_child(_who)
	_line = Label.new()
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size.x = w - 40.0
	_line.add_theme_font_size_override("font_size", fs)
	_line.add_theme_color_override("font_color", C_TEXT)
	v.add_child(_line)
	_name_row = HBoxContainer.new()
	_name_row.add_theme_constant_override("separation", 8)
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Your name"
	_name_edit.max_length = 16
	_name_edit.virtual_keyboard_enabled = true
	_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name_edit.custom_minimum_size.y = 44 if _phone else 52
	_name_edit.add_theme_font_size_override("font_size", fs)
	_name_edit.add_theme_stylebox_override("normal", _box(Color(0, 0, 0, 0.6), Color(C_EDGE, 0.5), 8, 10))
	_name_edit.add_theme_stylebox_override("focus", _box(Color(0, 0, 0, 0.6), C_EDGE, 8, 10))
	_name_edit.text_submitted.connect(_submit_name)
	_name_row.add_child(_name_edit)
	var ok: = _make_button("That's me")
	ok.pressed.connect(_submit_name)
	_name_row.add_child(ok)
	v.add_child(_name_row)
	_choices = GridContainer.new()
	_choices.columns = 2
	_choices.add_theme_constant_override("h_separation", 8)
	_choices.add_theme_constant_override("v_separation", 8)
	v.add_child(_choices)
	_layer.add_child(_panel)
	_fit_panel()
	if not get_viewport().size_changed.is_connected(_fit_panel):
		get_viewport().size_changed.connect(_fit_panel)


func _fit_panel() -> void:
	var vp: = get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(412, 915)
	if vp.x < 2.0 or _panel == null:
		return
	var w: = PortraitFit.story_width(vp)
	_panel.offset_left = -w * 0.5
	_panel.offset_right = w * 0.5
	if _line:
		PortraitFit.fit_wrapped(_line, vp, maxf(140.0, w - 40.0))
		_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _who:
		_who.add_theme_font_size_override("font_size", maxi(14, PortraitFit.story_px(vp) - 8))


func _make_button(text: String) -> Button:
	var b: = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(150 if _phone else 220, 44 if _phone else 52)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", 16 if _phone else 20)
	b.add_theme_color_override("font_color", C_TEXT)
	b.add_theme_color_override("font_hover_color", C_GLOW)
	b.add_theme_stylebox_override("normal", _box(Color(0.03, 0.07, 0.04, 0.95), Color(C_EDGE, 0.55), 8, 10))
	b.add_theme_stylebox_override("hover", _box(Color(0.05, 0.12, 0.06, 0.95), C_EDGE, 8, 10))
	b.add_theme_stylebox_override("pressed", _box(Color(0.08, 0.2, 0.1, 0.95), C_GLOW, 8, 10))
	b.add_theme_stylebox_override("focus", _box(Color(0.05, 0.12, 0.06, 0.95), C_EDGE, 8, 10))
	return b


func _choice(text: String, cb: Callable) -> void :
	var b: = _make_button(text)
	b.pressed.connect(func() -> void:
		_gesture_player()
		cb.call()
	)
	_choices.add_child(b)
	_choices.columns = 1 if _choices.get_child_count() == 1 else 2


func _gesture_player() -> void:
	if main == null or main.player == null:
		return
	main.player.set_talk("talk")
	var who: Node = main.player
	get_tree().create_timer(2.4).timeout.connect(func() -> void:
		if is_instance_valid(who):
			who.set_talk("")
	)


func _clear_choices() -> void :
	for c in _choices.get_children():
		_choices.remove_child(c)
		c.queue_free()



func dev_advance(name_text: = "") -> void :
	if _phase != "talk":
		return
	if _node == "name":
		_name_edit.text = name_text if name_text != "" else _name_edit.text
		_submit_name()
		return
	var kids: = _choices.get_children()
	if not kids.is_empty():
		(kids[0] as Button).pressed.emit()
