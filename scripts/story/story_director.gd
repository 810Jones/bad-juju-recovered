class_name StoryDirector
extends Node








signal omj_wake_requested
signal intro_hud_requested
signal tutorial_requested
signal generator_mission_requested
signal step_changed(step: String)
signal flag_set(flag: String, value: String)

var main: Node
var omj: Player
var _route_i: = 0
var _rest: = 0.0
var _path: PackedVector3Array = PackedVector3Array()
var _path_i: = 0
var _rng: = RandomNumberGenerator.new()
var _dlg: Dictionary = {}
var _layer: CanvasLayer
var _sub_panel: PanelContainer
var _sub_label: Label
var _choices_box: VBoxContainer
var _tracker: Label
var _debug_panel: PanelContainer
var _debug_btn: Button
var _voice: AudioStreamPlayer

var wake_pending: = false
var _say: Label


static func of(m: Node) -> StoryDirector:
	var d: = m.get_node_or_null("StoryDirector") as StoryDirector
	if d == null:
		d = StoryDirector.new()
		d.name = "StoryDirector"
		d.main = m
		m.add_child(d)
	return d


func _run() -> Dictionary:
	var r: Variant = main.get("run")
	return r if typeof(r) == TYPE_DICTIONARY else {}


func _is_dedicated() -> bool:
	var c: Variant = main.get("coop")
	return c != null and c.role == CoopSession.Role.DEDICATED


func _active() -> bool:
	return main.get("mode") == "play" and not _run().is_empty() and not _is_dedicated()




func hook_omj_wake() -> void :
	wake_pending = true
	omj_wake_requested.emit()


func hook_intro_hud() -> void :
	intro_hud_requested.emit()


func hook_tutorial() -> void :
	tutorial_requested.emit()


func hook_generator_mission() -> void :
	generator_mission_requested.emit()




func on_run_ready() -> void :
	if _is_dedicated():
		return
	var run: = _run()
	var st: = StoryState.ensure(run)
	_build_ui()
	_spawn_omj()


	var c: Variant = main.get("coop")
	if c != null and c.is_networked():
		st.watch = true
	if not bool(st.woke):
		st.woke = true
		hook_omj_wake()
		hook_intro_hud()
		hook_tutorial()
	if StoryState.step(run) == "build_generator":
		hook_generator_mission()
	if StoryDebug.enabled():
		for a in main.dev_args():
			if a.begins_with("--story-jump="):
				jump(a.substr(13))


func _spawn_omj() -> void :
	if omj == null or not is_instance_valid(omj):
		omj = Player.new()
		omj.name = "OldManJones"
		omj.collision_layer = 0
		omj.set_meta("omj", true)
		omj.add_to_group("npc_immune")
		main.add_child(omj)
		omj.setup()
		omj.apply_look(Omj.LOOK)
		Omj.age(omj)
		if omj.avatar:
			omj.avatar.use_old_man_gait()
	_path = PackedVector3Array()
	_rest = 0.0
	omj.position = _snap(Omj.CAMP + Vector3(0, 0, 1.5))
	omj.visible = true


func _snap(p: Vector3) -> Vector3:
	var w: World3D = main.get_world_3d()
	if w == null:
		return p
	var q: = NavigationServer3D.map_get_closest_point(w.navigation_map, p)
	return Vector3(q.x, 0, q.z) if q != Vector3.ZERO else p


func _process(delta: float) -> void :
	if main == null:
		return


	if main.get("mode") == "intro" and not _run().is_empty():
		if omj and is_instance_valid(omj):
			omj.visible = true
		if _layer:
			_layer.visible = true
		if _tracker:
			_tracker.visible = false
		if _debug_btn:
			_debug_btn.visible = false
		return
	if _debug_btn:
		_debug_btn.visible = _dlg.is_empty()
	var active: = _active()
	if omj and is_instance_valid(omj):
		omj.visible = active
	if _layer:
		_layer.visible = active
	if not active or _layer == null:
		return
	var run: = _run()
	var pp: Vector3 = main.player.position
	_walk_omj(delta, run)
	_tracker.text = StoryState.tracker_text(run, pp)
	_tracker.visible = _tracker.text != ""
	if _dlg.is_empty() and StoryState.at_camp(run, pp) and pp.distance_to(omj.position) < Omj.CAMP_RADIUS + 2.0:
		_open_dialogue("camp_arrival")
	if not _dlg.is_empty() and pp.distance_to(omj.position) > 10.0:
		_close_dialogue()


func _walk_omj(delta: float, run: Dictionary) -> void :
	if omj == null:
		return

	if StoryState.step(run) == "go_to_camp" or not _dlg.is_empty():
		if not _dlg.is_empty():
			omj.face(main.player.position)
		omj.play("idle")
		return
	if _rest > 0.0:
		_rest -= delta
		omj.play("idle")
		return
	if _path_i >= _path.size():
		_route_i = Omj.next_route_point(_rng, _route_i)
		var w: World3D = main.get_world_3d()
		_path = NavigationServer3D.map_get_path(w.navigation_map, omj.position, _snap(Omj.ROUTE[_route_i]), true)
		_path_i = 0
		if _path.is_empty():
			_rest = Omj.REST_MIN
			return
	var to: = _path[_path_i]
	to.y = 0
	var d: = to - omj.position
	d.y = 0
	if d.length() < 0.4:
		_path_i += 1
		if _path_i >= _path.size():
			_rest = _rng.randf_range(Omj.REST_MIN, Omj.REST_MAX)
		return
	var stepv: = d.normalized() * minf(Omj.SPEED * delta, d.length())
	var np: = omj.position + stepv
	if Omj.in_region(np):
		omj.position = np
	else:
		_path_i = _path.size()
	omj.face(to)
	omj.play("walk", 0.55)




func interact_text() -> String:
	if not _active() or omj == null or not _dlg.is_empty() or bool(_run().get("downed", false)):
		return ""
	if main.player.position.distance_to(omj.position) < Omj.TALK_RANGE:
		return "Talk to " + Omj.NAME
	return ""


func interact() -> bool:
	if interact_text() == "":
		return false
	_open_dialogue("camp_arrival" if StoryState.step(_run()) == "go_to_camp" else "wander_chat")
	return true


func _open_dialogue(tree: String) -> void :
	_dlg = StoryDialogue.start(tree)
	StoryState.ensure(_run()).omj_met = true
	_show_node()


func _show_node() -> void :
	var id: = StoryDialogue.line_id(_dlg)
	_sub_label.text = "%s: %s" % [Omj.NAME, str(Omj.LINES.get(id, ""))]
	_sub_panel.visible = true
	_play_voice(id)
	for c in _choices_box.get_children():
		c.queue_free()
	var ch: = StoryDialogue.choices(_dlg)
	if ch.is_empty():
		_add_choice_button("Continue", -1)
	else:
		for i in ch.size():
			_add_choice_button(str(ch[i].text), i)


func _add_choice_button(text: String, i: int) -> void :
	var b: = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(420, 64)
	b.add_theme_font_size_override("font_size", 26)
	b.pressed.connect(_on_choice.bind(i))
	_choices_box.add_child(b)


func _on_choice(i: int) -> void :
	if _dlg.is_empty():
		return
	var run: = _run()
	var before: = StoryState.step(run)
	var ch: = StoryDialogue.choices(_dlg)
	if i >= 0 and i < ch.size():
		flag_set.emit(str(ch[i].flag), str(ch[i].value))
	if StoryDialogue.advance(run, _dlg, i):
		_show_node()
		return
	_close_dialogue()
	var after: = StoryState.step(run)
	if after != before:
		_on_step_changed(after)


func _on_step_changed(s: String) -> void :
	step_changed.emit(s)
	if main.has_method("_save_run"):
		main._save_run()
	if s == "build_generator":
		if main.get("ui") and main.ui.has_method("flash_banner"):
			main.ui.flash_banner("Camp reached")
		hook_generator_mission()



func say(id: String) -> void :
	_build_ui()
	if _say == null:
		_say = Label.new()
		_say.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		_say.offset_left = 40
		_say.offset_right = -40
		_say.offset_top = -150
		_say.offset_bottom = -48
		_fit_say()
		_say.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_say.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		_say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_say.add_theme_font_size_override("font_size", 28)
		_say.add_theme_color_override("font_color", Color(1.0, 0.93, 0.8))
		_say.add_theme_color_override("font_outline_color", Color.BLACK)
		_say.add_theme_constant_override("outline_size", 8)
		_say.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_layer.add_child(_say)
	_say.text = "%s: %s" % [Omj.NAME, str(Omj.LINES.get(id, ""))]
	_say.visible = true
	_fit_say()
	_play_voice(id)


func _fit_say() -> void:
	if _say == null or main == null:
		return
	var sz: Vector2 = main.get_viewport().get_visible_rect().size
	if sz.y > sz.x:
		_say.offset_left = 16
		_say.offset_right = -16
		_say.offset_top = -220
		_say.offset_bottom = -150
		_say.add_theme_font_size_override("font_size", 18)
	else:
		_say.offset_left = 40
		_say.offset_right = -40
		_say.offset_top = -150
		_say.offset_bottom = -48
		_say.add_theme_font_size_override("font_size", 28)


func dialogue_open() -> bool:
	return not _dlg.is_empty()


func hide_say() -> void :
	if _say:
		_say.visible = false


func _close_dialogue() -> void :
	_dlg = {}
	if _sub_panel:
		_sub_panel.visible = false
	if _voice:
		_voice.stop()


func _play_voice(id: String) -> void :
	if not Omj.has_voice(id):
		return
	_voice.stream = load(Omj.voice_path(id))
	_voice.play()




func toggle_debug_menu() -> bool:
	if not StoryDebug.enabled() or not _active():
		return false
	_debug_panel.visible = not _debug_panel.visible
	return true


func jump(id: String) -> void :
	_close_dialogue()
	var to: Variant = StoryDebug.apply(_run(), id)
	if to is Vector3 and main.get("player"):
		main.player.position = _snap(to)
	if omj and StoryState.step(_run()) == "go_to_camp":
		omj.position = _snap(Omj.CAMP + Vector3(0, 0, 1.5))
	_path = PackedVector3Array()
	if StoryState.step(_run()) == "build_generator":
		hook_generator_mission()
	print("STORY_JUMP %s step=%s flags=%s" % [id, StoryState.step(_run()), JSON.stringify(StoryState.ensure(_run()).flags)])
	if _debug_panel:
		_debug_panel.visible = false




func _build_ui() -> void :
	if _layer:
		return
	_layer = CanvasLayer.new()
	_layer.layer = 40
	add_child(_layer)
	_voice = AudioStreamPlayer.new()
	add_child(_voice)
	_tracker = Label.new()
	_tracker.add_theme_font_size_override("font_size", 24)
	_tracker.add_theme_color_override("font_outline_color", Color.BLACK)
	_tracker.add_theme_constant_override("outline_size", 6)
	_tracker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tracker.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_tracker.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_tracker.offset_left = -200
	_tracker.offset_right = 200
	_tracker.offset_top = 96
	_tracker.offset_bottom = 96
	_tracker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(_tracker)
	var game_ui = main.get("ui") if main else null
	if game_ui:
		var sz: Vector2 = game_ui._menu_layout_size
		if sz.x > 1.0:
			var safe: Rect2 = game_ui._menu_layout_safe if game_ui._menu_layout_safe.size.x > 1.0 else Rect2(Vector2.ZERO, sz)

			var below: float = game_ui.portrait_stack_below() if game_ui.has_method("portrait_stack_below") else 96.0
			layout_tracker(sz, safe, below)
	_sub_panel = PanelContainer.new()
	_sub_panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_sub_panel.offset_left = -360
	_sub_panel.offset_right = 360
	_sub_panel.offset_top = -330
	_sub_panel.offset_bottom = -40
	_sub_panel.visible = false
	var v: = VBoxContainer.new()
	_sub_panel.add_child(v)
	_sub_label = Label.new()
	_sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_label.custom_minimum_size = Vector2(700, 0)
	_sub_label.add_theme_font_size_override("font_size", 26)
	v.add_child(_sub_label)
	_choices_box = VBoxContainer.new()
	v.add_child(_choices_box)
	_layer.add_child(_sub_panel)
	if StoryDebug.enabled():
		_debug_btn = Button.new()
		_debug_btn.text = "Story QA"
		_debug_btn.position = Vector2(12, 300)
		_debug_btn.pressed.connect(toggle_debug_menu)
		_layer.add_child(_debug_btn)
		_debug_panel = PanelContainer.new()
		_debug_panel.position = Vector2(12, 350)
		_debug_panel.visible = false
		var dv: = VBoxContainer.new()
		_debug_panel.add_child(dv)
		for id in StoryDebug.JUMPS:
			var b: = Button.new()
			b.text = StoryDebug.JUMPS[id]
			b.custom_minimum_size = Vector2(380, 48)
			b.pressed.connect(jump.bind(id))
			dv.add_child(b)
		_layer.add_child(_debug_panel)

		if game_ui and game_ui._menu_layout_size.x > 1.0:
			var lsz: Vector2 = game_ui._menu_layout_size
			preload("res://scripts/landscape_layout.gd").fit_hud(game_ui, lsz, game_ui._menu_layout_safe if game_ui._menu_layout_safe.size.x > 1.0 else Rect2(Vector2.ZERO, lsz))

func layout_tracker(sz: Vector2, safe: Rect2, below: float) -> void :
	if _tracker == null:
		return
	var portrait: = sz.y > sz.x or sz.x < 500.0
	var fs: = 14 if portrait else 24
	_tracker.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tracker.add_theme_font_size_override("font_size", fs)
	_tracker.add_theme_constant_override("outline_size", 4 if portrait else 6)
	_tracker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tracker.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_tracker.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_tracker.position = Vector2.ZERO
	if portrait:



		var top: = clampf(below, 8.0, sz.y * 0.45)
		_tracker.offset_left = -180
		_tracker.offset_right = 180
		_tracker.offset_top = top
		_tracker.offset_bottom = top
	else:
		_tracker.offset_left = -200
		_tracker.offset_right = 200
		_tracker.offset_top = 96
		_tracker.offset_bottom = 96
	_fit_story_card(sz)


func _fit_story_card(sz: Vector2) -> void:
	var w: = PortraitFit.story_width(sz)
	var fs: = PortraitFit.story_px(sz)
	if _say:
		_say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_say.offset_left = 24.0
		_say.offset_right = -24.0
		_say.add_theme_font_size_override("font_size", fs)
	if _sub_panel:
		_sub_panel.offset_left = -w * 0.5
		_sub_panel.offset_right = w * 0.5
		_sub_panel.offset_bottom = -16.0
		_sub_panel.offset_top = -16.0 - minf(280.0, sz.y * 0.42)
	if _sub_label:
		PortraitFit.fit_wrapped(_sub_label, sz, maxf(140.0, w - 36.0))
		_sub_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if _choices_box:
		for b in _choices_box.get_children():
			if b is Button:
				(b as Button).custom_minimum_size = Vector2(maxf(120.0, w - 36.0), 48.0)
				(b as Button).add_theme_font_size_override("font_size", mini(fs, 22))
