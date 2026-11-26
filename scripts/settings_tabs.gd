class_name SettingsTabs
extends RefCounted



const TABS: = ["Controls", "Camera", "Graphics", "Audio", "Game"]


static func split(ui: Node, body: VBoxContainer) -> TabContainer:
	return _split_move(ui, body)


static func _split_move(ui: Node, body: VBoxContainer) -> TabContainer:
	var tabs: = TabContainer.new()
	tabs.name = "SettingsTabs"
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var buckets: = {}
	for name in TABS:
		var scroll: = ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var col: = VBoxContainer.new()
		col.add_theme_constant_override("separation", 10)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(col)
		tabs.add_child(scroll)
		tabs.set_tab_title(tabs.get_tab_count() - 1, name)
		buckets[name] = col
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

	if title:
		body.add_child(tabs)
	else:
		body.add_child(tabs)
	_add_layout_editor(ui, buckets["Controls"])
	ui.settings_tabs = tabs
	return tabs


static func _is_header(c: Label) -> bool:

	var t: = str(c.text)
	return t in [
		"Effects volume", "Music volume", "Controls", "Look sensitivity", "Field of view", 
		"Camera smoothing", "Camera distance", "Camera height", "Graphics quality", "Damage numbers", "Clip recording", 
		"Account", "Friends", "Progress", 
	]


static func _bucket_for(text: String) -> String:
	var t: = text
	if t in ["Effects volume", "Music volume"]:
		return "Audio"
	if t in ["Controls", "Fire with left hand"] or t.find("left hand") >= 0 or t.find("Input") >= 0:
		return "Controls"
	if t in ["Look sensitivity", "Field of view", "Camera smoothing", "Camera distance", "Camera height", "Invert look Y"] or t.find("Invert") >= 0:
		return "Camera"
	if t in ["Graphics quality", "Damage numbers", "Reduce flashes"] or t.find("flash") >= 0:
		return "Graphics"
	return "Game"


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
	preview.custom_minimum_size = Vector2(280, 200)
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
