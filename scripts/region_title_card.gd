class_name RegionTitleCard
extends Control



const C_TEXT: = Color("f1eadc")
const C_ACCENT: = Color("e6ad62")

var _kicker: Label
var _title: Label
var _tween: Tween


func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kicker = _label("REGION UNLOCKED", 14, C_ACCENT)
	_kicker.set_anchors_preset(Control.PRESET_CENTER)
	_kicker.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_kicker.grow_vertical = Control.GROW_DIRECTION_BOTH
	_kicker.offset_top = -52
	_kicker.offset_bottom = -24
	_kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_kicker)
	_title = _label("", 44, C_TEXT)
	_title.set_anchors_preset(Control.PRESET_CENTER)
	_title.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_title.grow_vertical = Control.GROW_DIRECTION_BOTH
	_title.offset_top = -16
	_title.offset_bottom = 40
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_title)
	modulate.a = 0.0
	visible = false
	resized.connect(_fit)
	_fit()


func present(region: String, title: String) -> void :
	_kicker.text = "REGION UNLOCKED"
	_title.text = title if title != "" else region
	visible = true
	modulate.a = 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, 0.35)
	_tween.tween_interval(2.4)
	_tween.tween_property(self, "modulate:a", 0.0, 0.7)
	_tween.finished.connect( func(): visible = false, CONNECT_ONE_SHOT)
	_fit()


func _fit() -> void :
	var vp: = get_viewport_rect().size
	if _title == null or vp.x <= 0.0:
		return
	var w: = PortraitFit.story_width(vp)
	_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title.offset_left = -w * 0.5
	_title.offset_right = w * 0.5
	_title.add_theme_font_size_override("font_size", PortraitFit.story_px(vp))
	_kicker.add_theme_font_size_override("font_size", 14 if vp.x < 700.0 else 16)


func _label(text: String, size: int, color: Color) -> Label:
	var l: = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
