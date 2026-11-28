class_name SettingsTabs
extends RefCounted
# Splits the settings list into tabs and adds the options that actually change the game.



const TABS: = ["Controls", "Camera", "Graphics", "Audio", "Game", "Voice", "Credits"]


static func split(ui: Node, body: VBoxContainer) -> Control:
	return _split_move(ui, body)


static func _split_move(ui: Node, body: VBoxContainer) -> Control:
	var host: = VBoxContainer.new()
	host.name = "SettingsTabs"
	host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.add_theme_constant_override("separation", 8)
	var bar: = HFlowContainer.new()
	bar.add_theme_constant_override("h_separation", 6)
	bar.add_theme_constant_override("v_separation", 6)
	host.add_child(bar)
	var buckets: = {}
	var pages: Array = []
	var buttons: Array = []
	var sz: = Vector2(412, 915)
	if ui.is_inside_tree():
		sz = ui.get_viewport().get_visible_rect().size
	var page_h: = clampf(sz.y - 230.0, 280.0, 560.0)
	for name in TABS:
		var b: = Button.new()
		b.text = name
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(104, 40)
		bar.add_child(b)
		buttons.append(b)
		var scroll: = ScrollContainer.new()
		scroll.name = "Page" + name
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size = Vector2(0, page_h)
		scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var col: = VBoxContainer.new()
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_theme_constant_override("separation", 8)
		scroll.add_child(col)
		scroll.visible = false
		host.add_child(scroll)
		pages.append(scroll)
		buckets[name] = col
		b.pressed.connect(_select_tab.bind(name, buttons, pages))
	var title: Node = body.get_child(0) if body.get_child_count() > 0 else null
	var rest: Array = []
	for i in range(1, body.get_child_count()):
		rest.append(body.get_child(i))
	var current: = "Game"
	for c in rest:
		if c is Label and _is_header(c):
			current = _bucket_for(str(c.text))
		elif c is CheckButton:
			current = _bucket_for(str(c.text))
		body.remove_child(c)
		buckets[current].add_child(c)
	body.add_child(host)
	_add_game_options(ui, buckets)
	_add_layout_editor(ui, buckets["Controls"])
	_select_tab(TABS[0], buttons, pages)
	ui.settings_tabs = host
	ui.settings_show_tab = _select_tab.bind(buttons, pages)
	if title == null:
		pass
	return host


static func _add_game_options(ui: Node, buckets: Dictionary) -> void:
	ui.opt_sliders = {}
	ui.opt_checks = {}
	_slider_row(ui, buckets["Graphics"], "resolution_scale", "Render scale", 0.5, 1.0, 0.05)
	_slider_row(ui, buckets["Graphics"], "view_distance", "View distance", 400, 3000, 50)
	_slider_row(ui, buckets["Graphics"], "fps_cap", "FPS cap (0 = off)", 0, 120, 5)
	_check_row(ui, buckets["Graphics"], "shadows", "Shadows", true)
	_check_row(ui, buckets["Graphics"], "vsync", "VSync", true)
	_check_row(ui, buckets["Graphics"], "show_fps", "Show FPS", false)
	_slider_row(ui, buckets["Audio"], "master", "Master volume", 0, 1, 0.05)
	_slider_row(ui, buckets["Audio"], "voice", "Voice volume", 0, 1, 0.05)
	_slider_row(ui, buckets["Controls"], "touch_scale", "Touch button size", 0.8, 1.4, 0.05)
	_slider_row(ui, buckets["Controls"], "touch_opacity", "Touch button opacity", 0.35, 1.0, 0.05)
	_check_row(ui, buckets["Controls"], "aim_assist", "Aim assist", false)
	_slider_row(ui, buckets["Controls"], "stick_deadzone", "Joystick dead-zone", 0.0, 0.4, 0.01)
	_note(buckets["Controls"], "Desktop keys: Move W A S D. Look: right mouse or drag. Attack: left mouse. Interact E. Jump Space. Talk V. Mute mic M. Menu Esc.")
	var key_note: Node = buckets["Controls"].get_child(buckets["Controls"].get_child_count() - 1)
	buckets["Controls"].move_child(key_note, mini(3, buckets["Controls"].get_child_count() - 1))
	_check_row(ui, buckets["Audio"], "audio_mute", "Mute all", false)
	var game_at: int = int(buckets["Game"].get_child_count())
	_check_row(ui, buckets["Game"], "tips", "Show tips", true)
	_check_row(ui, buckets["Game"], "subtitles", "Subtitles", true)
	_check_row(ui, buckets["Game"], "camera_shake", "Camera shake", true)
	_difficulty_row(ui, buckets["Game"])
	_to_front(buckets["Game"], game_at)
	_check_row(ui, buckets["Voice"], "voice_ptt", "Push to talk", true)
	_slider_row(ui, buckets["Voice"], "mic_volume", "Mic volume", 0.0, 1.0, 0.05)
	_check_row(ui, buckets["Voice"], "mute_self", "Mute my mic", true)
	_check_row(ui, buckets["Voice"], "mute_others", "Mute other players", false)
	_note(buckets["Voice"], "Push to talk uses V. Mute my mic uses M. Other players stay silent while Mute other players is on.")


static func _slider_row(ui: Node, col: VBoxContainer, key: String, title: String, min_v: float, max_v: float, step: float) -> void:
	var lab: = Label.new()
	lab.text = title
	lab.add_theme_font_size_override("font_size", 16)
	col.add_child(lab)
	var readout: = Label.new()
	readout.text = format_value(key, min_v)
	readout.add_theme_font_size_override("font_size", 14)
	col.add_child(readout)
	if ui.get("opt_readouts") == null:
		ui.opt_readouts = {}
	ui.opt_readouts[key] = readout
	var s: = HSlider.new()
	s.min_value = min_v
	s.max_value = max_v
	s.step = step
	s.custom_minimum_size.y = 36
	s.value_changed.connect(func(v):
		readout.text = format_value(key, v)
		if ui.has_signal("setting_changed"):
			ui.emit_signal("setting_changed", key, v)
	)
	col.add_child(s)
	ui.opt_sliders[key] = s


static func _check_row(ui: Node, col: VBoxContainer, key: String, title: String, default_on: bool) -> void:
	var option: = CheckButton.new()
	option.text = title
	option.button_pressed = default_on
	option.custom_minimum_size.y = 46
	option.toggled.connect(func(on):
		if ui.has_signal("setting_changed"):
			ui.emit_signal("setting_changed", key, on)
	)
	col.add_child(option)
	ui.opt_checks[key] = option


static func _is_header(c: Label) -> bool:

	var t: = str(c.text)
	return t in [
		"Effects volume", "Music volume", "Controls", "Look sensitivity", "Field of view", 
		"Camera smoothing", "Camera distance", "Camera height", "Graphics quality", "Damage numbers", "Clip recording", 
		"Account", "Friends", "Progress", "Credits", "Legal", 
	]


static func _bucket_for(text: String) -> String:
	var t: = text
	if t in ["Effects volume", "Music volume"]:
		return "Audio"
	if t in ["Controls", "Fire with left hand"] or t.find("left hand") >= 0 or t.find("Input") >= 0:
		return "Controls"
	if t in ["Look sensitivity", "Field of view", "Camera smoothing", "Camera distance", "Camera height", "Invert look Y"] or t.find("Invert") >= 0:
		return "Camera"
	if t in ["Graphics quality", "Reduce flashes"] or t.find("flash") >= 0:
		return "Graphics"
	if t == "Damage numbers":
		return "Game"
	if t == "Credits":
		return "Credits"
	if t == "Legal":
		return "Game"
	if t.find("Voice") >= 0 or t.find("Push to talk") >= 0 or t.find("Mic") >= 0:
		return "Voice"
	return "Game"


static func _select_tab(name: String, buttons: Array, pages: Array) -> void:
	for i in buttons.size():
		var on: = str(buttons[i].text) == name
		buttons[i].set_pressed_no_signal(on)
		pages[i].visible = on


static func format_value(key: String, value: Variant) -> String:
	var n: = float(value)
	if key in ["master", "voice", "mic_volume", "touch_opacity", "resolution_scale"]:
		return "%d%%" % int(round(n * 100.0))
	if key in ["stick_deadzone", "touch_scale"]:
		return "%.2f" % n
	if key in ["fps_cap", "view_distance"]:
		return str(int(n))
	return str(value)


static func _to_front(col: VBoxContainer, from_index: int) -> void:
	var kids: Array = []
	for i in range(from_index, col.get_child_count()):
		kids.append(col.get_child(i))
	for i in kids.size():
		col.move_child(kids[i], i)


static func _note(col: VBoxContainer, text: String) -> void:
	var lab: = Label.new()
	lab.text = text
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.custom_minimum_size.x = 300
	lab.add_theme_font_size_override("font_size", 14)
	col.add_child(lab)


static func _difficulty_row(ui: Node, col: VBoxContainer) -> void:
	var lab: = Label.new()
	lab.text = "Difficulty"
	lab.add_theme_font_size_override("font_size", 16)
	col.add_child(lab)
	_note(col, "Changes this run now, and the next new game. Saved with the run and in settings.")
	var group: = ButtonGroup.new()
	ui.difficulty_setting_btns = {}
	for spec in [["normal", "Normal"], ["hard", "Hard"], ["nightmare", "Nightmare"]]:
		var b: = Button.new()
		b.text = spec[1]
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(0, 40)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var key: String = spec[0]
		b.pressed.connect(func():
			if ui.has_signal("setting_changed"):
				ui.emit_signal("setting_changed", "difficulty", key)
		)
		col.add_child(b)
		ui.difficulty_setting_btns[key] = b


static func _add_layout_editor(ui: Node, col: VBoxContainer) -> void :
	var head: = Label.new()
	head.text = "Mobile button layout"
	head.add_theme_font_size_override("font_size", 16)
	col.add_child(head)
	var note: = Label.new()
	note.text = "Drag the buttons where you want them. The layout is saved with your settings."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 12)
	col.add_child(note)
	var preview: = Control.new()
	preview.name = "TouchLayoutPreview"
	preview.custom_minimum_size = Vector2(280, 140)
	preview.clip_contents = true
	col.add_child(preview)
	ui.layout_preview = preview
	_fill_preview(ui, preview)
	var row: = HBoxContainer.new()
	var reset: = Button.new()
	reset.text = "Reset layout"
	reset.pressed.connect( func():
		ui.touch_layout = {}
		if ui.has_signal("setting_changed"):
			ui.emit_signal("setting_changed", "touch_layout", {})
		_fill_preview(ui, preview)
	)
	row.add_child(reset)
	col.add_child(row)


static func _fill_preview(ui: Node, preview: Control) -> void :
	for c in preview.get_children():
		c.queue_free()
	var layout: Dictionary = ui.touch_layout if ui.get("touch_layout") != null and ui.touch_layout is Dictionary else {}
	var source: Dictionary = TouchHud.DEFAULT_LAYOUT.duplicate(true)
	for k in layout:
		source[k] = layout[k]
	for key in source:
		var spec: Dictionary = source[key]
		var token: = Button.new()
		token.text = key
		token.custom_minimum_size = Vector2(64, 28)
		token.focus_mode = Control.FOCUS_NONE
		var psz: = preview.custom_minimum_size
		token.position = Vector2(float(spec.get("x", 0)) * (psz.x - 64.0), float(spec.get("y", 0)) * (psz.y - 28.0))
		token.gui_input.connect(_on_token_drag.bind(ui, preview, token, key))
		preview.add_child(token)


static func _on_token_drag(event: InputEvent, ui: Node, preview: Control, token: Button, key: String) -> void :
	if event is InputEventScreenDrag or (event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
		var p: Vector2 = event.position if event is InputEventScreenDrag else token.position + event.relative
		if event is InputEventMouseMotion:
			p = token.position + event.relative
		else:
			p = event.position - token.size * 0.5
		var maxp: = preview.size - token.size
		if maxp.x < 1.0:
			maxp = preview.custom_minimum_size - token.size
		p.x = clampf(p.x, 0.0, maxf(0.0, maxp.x))
		p.y = clampf(p.y, 0.0, maxf(0.0, maxp.y))
		token.position = p
		var nx: = p.x / maxf(1.0, maxp.x)
		var ny: = p.y / maxf(1.0, maxp.y)
		if ui.touch_layout == null or not (ui.touch_layout is Dictionary):
			ui.touch_layout = {}
		ui.touch_layout[key] = {"x": nx, "y": ny}
		if ui.has_signal("setting_changed"):
			ui.emit_signal("setting_changed", "touch_layout", ui.touch_layout.duplicate(true))
