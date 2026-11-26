extends Control


var recorder: Node
var _badge: Label
var _note: Label
var _note_left: = 0.0


func _ready() -> void :
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge = Label.new()
	_badge.add_theme_color_override("font_color", Color(1, 0.25, 0.2))
	_badge.add_theme_font_size_override("font_size", 20)
	_badge.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_badge.position = Vector2(-150, 12)
	_badge.visible = false
	add_child(_badge)
	_note = Label.new()
	_note.add_theme_font_size_override("font_size", 16)
	_note.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_note.position = Vector2(-220, -96)
	_note.visible = false
	add_child(_note)
	if recorder != null:
		recorder.note_changed.connect(_on_note)


func _on_note(text: String) -> void :
	_note.text = text
	_note.visible = true
	_note_left = 4.0


func _process(delta: float) -> void :
	if recorder == null:
		return
	_badge.visible = recorder.recording
	if recorder.recording:
		var s: = int(recorder.elapsed)
		_badge.text = "● REC %d:%02d" % [s / 60, s % 60]
	if _note_left > 0.0:
		_note_left -= delta
		if _note_left <= 0.0:
			_note.visible = false
