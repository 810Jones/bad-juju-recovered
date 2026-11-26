class_name ObjectivePanel
extends Control




const C_PANEL: = Color(0.035, 0.065, 0.075, 0.96)
const C_LINE: = Color("435859")
const C_TEXT: = Color("f1eadc")
const C_MUTED: = Color("b1c0bc")
const C_ACCENT: = Color("e6ad62")


const MOCK_OBJECTIVES: = [
	{"id": "mock_radio", "title": "Hold the west suburbs", "detail": "MOCK. Stand the circle until the timer ends.", "progress": "0:42 left", "done": false}, 
	{"id": "mock_key", "title": "Find the hospital keycard", "detail": "MOCK. Search the village shacks.", "progress": "Not found", "done": false}, 
	{"id": "mock_clear", "title": "Clear the camp", "detail": "MOCK. Already finished this morning.", "progress": "Done", "done": true}, 
]

signal closed

var _heading: Label
var _list: VBoxContainer
var _panel: PanelContainer
var _scroll: ScrollContainer
var _open: = false
var _note: Label


func _ready() -> void :
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", _box(C_PANEL, C_LINE, 10, 14))
	add_child(_panel)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_panel.add_child(v)
	var top: = HBoxContainer.new()
	_heading = _label("Objectives", 20, C_ACCENT)
	_heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_heading)
	var close: = Button.new()
	close.text = "Close"
	close.custom_minimum_size = Vector2(88, 40)
	close.pressed.connect(hide_panel)
	top.add_child(close)
	v.add_child(top)
	_note = _label("Shell only. Data comes from set_objectives(); mock rows are labelled MOCK.", 12, C_MUTED)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.visible = false
	v.add_child(_note)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 8)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_list)
	hide_panel()
	resized.connect(_fit)
	_fit()


func set_heading(text: String) -> void :
	if _heading:
		_heading.text = text



func set_objectives(items: Array) -> void :
	if _note:
		_note.visible = false
	for c in _list.get_children():
		c.queue_free()
	for it in items:
		if typeof(it) != TYPE_DICTIONARY:
			continue
		_list.add_child(_row(it))
	if items.is_empty():
		hide_panel()
	else:
		show_panel()
	_fit()


func show_panel() -> void :
	_open = true
	_panel.visible = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fit()


func hide_panel() -> void :
	_open = false
	_panel.visible = false
	closed.emit()


func is_open() -> bool:
	return _open



func show_mock() -> void :
	set_heading("Objectives (mock)")
	set_objectives(MOCK_OBJECTIVES)
	if _note:
		_note.visible = true


func _fit() -> void :
	if _panel == null:
		return
	var vp: = get_viewport_rect().size
	if vp.x <= 0.0:
		return
	var narrow: = vp.x < 500.0
	var margin: = 12.0 if narrow else 20.0
	var width: = minf(560.0, vp.x - margin * 2.0)
	var top: = 86.0 if narrow else 96.0
	var height: = minf(420.0 if not narrow else 360.0, vp.y - top - margin)
	_panel.anchor_left = 0
	_panel.anchor_right = 0
	_panel.anchor_top = 0
	_panel.anchor_bottom = 0
	_panel.offset_left = margin
	_panel.offset_top = top
	_panel.offset_right = margin + width
	_panel.offset_bottom = top + height
	_scroll.custom_minimum_size = Vector2(0, maxf(120.0, height - 130.0))


func _row(it: Dictionary) -> Control:
	var card: = PanelContainer.new()
	card.add_theme_stylebox_override("panel", _box(Color(0.125, 0.2, 0.22, 0.95), C_LINE, 8, 10))
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	card.add_child(v)
	var done: = bool(it.get("done", false))
	var title: = str(it.get("title", "Objective"))
	v.add_child(_label(title, 16, C_MUTED if done else C_TEXT))
	var detail: = str(it.get("detail", ""))
	if detail != "":
		var d: = _label(detail, 12, C_MUTED)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(d)
	var progress: = str(it.get("progress", ""))
	if progress != "":
		v.add_child(_label(progress, 13, C_ACCENT if not done else C_MUTED))
	return card


func _label(text: String, size: int, color: Color) -> Label:
	var l: = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l


func _box(bg: Color, border: Color, radius: int, pad: int) -> StyleBoxFlat:
	var s: = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	return s
