class_name LevelUpScreen
extends Control




const C_PANEL: = Color(0.035, 0.065, 0.075, 0.96)
const C_LINE: = Color("435859")
const C_TEXT: = Color("f1eadc")
const C_MUTED: = Color("b1c0bc")
const C_ACCENT: = Color("e6ad62")
const C_DIM: = Color(0, 0, 0, 0.55)


const MOCK_LEVEL_UP: = {
	"_mock": true, 
	"level": 2, 
	"title": "Still standing", 
	"body": "MOCK. A placeholder for whatever a later progression lane awards.", 
	"rewards": [
		{"name": "MOCK +1 carry slot", "detail": "Not granted. Shell preview only."}, 
		{"name": "MOCK recipe hint", "detail": "Not granted. Shell preview only."}, 
	], 
}

signal closed

var _dim: ColorRect
var _panel: PanelContainer
var _kicker: Label
var _title: Label
var _body: Label
var _rewards: VBoxContainer
var _open: = false


func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dim = ColorRect.new()
	_dim.color = C_DIM
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_dim)
	_panel = PanelContainer.new()
	_panel.add_theme_stylebox_override("panel", _box(C_PANEL, C_LINE, 12, 18))
	add_child(_panel)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	_panel.add_child(v)
	_kicker = _label("LEVEL UP", 14, C_ACCENT)
	_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_kicker)
	_title = _label("Level 1", 28, C_TEXT)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_title)
	_body = _label("", 14, C_MUTED)
	_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_body)
	_rewards = VBoxContainer.new()
	_rewards.add_theme_constant_override("separation", 6)
	v.add_child(_rewards)
	var close: = Button.new()
	close.text = "Continue"
	close.custom_minimum_size = Vector2(160, 48)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(dismiss)
	v.add_child(close)
	dismiss()
	resized.connect(_fit)
	_fit()



func present(data: Dictionary) -> void :
	var level: = int(data.get("level", 0))
	var mock: = bool(data.get("_mock", false))
	_kicker.text = "LEVEL UP (MOCK)" if mock else "LEVEL UP"
	var heading: = str(data.get("title", ""))
	if heading == "":
		heading = "Level %d" % level
	elif level > 0:
		heading = "Level %d  ·  %s" % [level, heading]
	_title.text = heading
	_body.text = str(data.get("body", ""))
	for c in _rewards.get_children():
		c.queue_free()
	var rewards: Array = data.get("rewards", [])
	for r in rewards:
		if typeof(r) != TYPE_DICTIONARY:
			continue
		var row: = VBoxContainer.new()
		row.add_child(_label(str(r.get("name", "Reward")), 16, C_TEXT))
		var detail: = str(r.get("detail", ""))
		if detail != "":
			var d: = _label(detail, 12, C_MUTED)
			d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			row.add_child(d)
		_rewards.add_child(row)
	_open = true
	visible = true
	_dim.visible = true
	_panel.visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_fit()


func dismiss() -> void :
	_open = false
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	closed.emit()


func is_open() -> bool:
	return _open



func show_mock() -> void :
	present(MOCK_LEVEL_UP)


func _fit() -> void :
	if _panel == null:
		return
	var vp: = get_viewport_rect().size
	if vp.x <= 0.0:
		return
	var margin: = 16.0 if vp.x < 500.0 else 24.0
	var width: = minf(520.0, vp.x - margin * 2.0)
	var height: = minf(520.0, vp.y - margin * 2.0)
	_panel.anchor_left = 0.5
	_panel.anchor_right = 0.5
	_panel.anchor_top = 0.5
	_panel.anchor_bottom = 0.5
	_panel.offset_left = - width * 0.5
	_panel.offset_right = width * 0.5
	_panel.offset_top = - height * 0.5
	_panel.offset_bottom = height * 0.5


func _label(text: String, size: int, color: Color) -> Label:
	var l: = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _box(bg: Color, border: Color, radius: int, pad: int) -> StyleBoxFlat:
	var s: = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(radius)
	s.set_content_margin_all(pad)
	return s
