class_name EmoteWheel
extends Control


signal picked(id: int)

const RADIUS: = 120.0
var _buttons: Array[Button] = []


func _ready() -> void :
	set_anchors_preset(Control.PRESET_CENTER)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	for i in AnimRoles.EMOTES.size():
		var b: = Button.new()
		b.text = "%d %s" % [i + 1, AnimRoles.EMOTES[i].capitalize()]
		b.custom_minimum_size = Vector2(96, 40)
		var ang: = - PI / 2.0 + TAU * i / AnimRoles.EMOTES.size()
		b.position = Vector2(cos(ang), sin(ang)) * RADIUS - b.custom_minimum_size * 0.5
		b.pressed.connect( func(): picked.emit(i))
		add_child(b)
		_buttons.append(b)


func set_open(on: bool) -> void :
	visible = on
