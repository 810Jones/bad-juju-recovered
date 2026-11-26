class_name OnScreenPad
extends PanelContainer



signal typed(text: String)
signal closed

const KEYS: = [
	["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"], 
	["Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P"], 
	["A", "S", "D", "F", "G", "H", "J", "K", "L"], 
	["Z", "X", "C", "V", "B", "N", "M"], 
]

var _target: LineEdit
var _row: VBoxContainer


func _ready() -> void :
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	offset_top = -220
	offset_bottom = 0
	offset_left = 0
	offset_right = 0
	var style: = StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.07, 0.08, 0.96)
	style.set_content_margin_all(6)
	add_theme_stylebox_override("panel", style)
	_row = VBoxContainer.new()
	_row.add_theme_constant_override("separation", 4)
	add_child(_row)
	for line in KEYS:
		var h: = HBoxContainer.new()
		h.add_theme_constant_override("separation", 3)
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		for ch in line:
			h.add_child(_key(ch, func(): _type(ch)))
		_row.add_child(h)
	var tools: = HBoxContainer.new()
	tools.add_theme_constant_override("separation", 6)
	tools.alignment = BoxContainer.ALIGNMENT_CENTER
	tools.add_child(_key("space", func(): _type(" "), Vector2(120, 40)))
	tools.add_child(_key("bksp", _backspace, Vector2(80, 40)))
	tools.add_child(_key("done", _hide, Vector2(80, 40)))
	_row.add_child(tools)


func attach(edit: LineEdit) -> void :
	if edit == null:
		return
	edit.virtual_keyboard_enabled = true
	if not edit.focus_entered.is_connected(_on_focus):
		edit.focus_entered.connect(_on_focus.bind(edit))
	if not edit.focus_exited.is_connected(_on_blur):
		edit.focus_exited.connect(_on_blur.bind(edit))


func is_for(edit: LineEdit) -> bool:
	return _target == edit and visible


func _on_focus(edit: LineEdit) -> void :
	_target = edit
	visible = true


func _on_blur(edit: LineEdit) -> void :

	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_inside_tree():
		return
	if _target == edit and not _key_has_focus():
		_hide()


func _key_has_focus() -> bool:
	var f: = get_viewport().gui_get_focus_owner()
	return f != null and is_ancestor_of(f)


func _type(ch: String) -> void :
	if _target == null:
		return
	var insert: = ch
	var ph: = _target.placeholder_text.to_lower()
	if ph.find("room") >= 0 or ph.find("name") >= 0 or ph.find("friend") >= 0:
		insert = ch.to_lower()
	if ch == " ":
		insert = " "
	_target.insert_text_at_caret(insert)
	typed.emit(_target.text)
	_target.grab_focus()


func _backspace() -> void :
	if _target == null:
		return
	var col: = _target.caret_column
	if col > 0:
		var t: = _target.text
		_target.text = t.substr(0, col - 1) + t.substr(col)
		_target.caret_column = col - 1
	typed.emit(_target.text)
	_target.grab_focus()


func _hide() -> void :
	visible = false
	if _target:
		_target.release_focus()
	closed.emit()


func _key(label: String, action: Callable, min_size: = Vector2(28, 40)) -> Button:
	var b: = Button.new()
	b.text = label
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(action)
	return b
