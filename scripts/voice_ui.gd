class_name VoiceUI
extends Control
# Mic controls. Hidden on the menu so they do not cover the join list.







const VOICE: = preload("res://scripts/voice.gd")

var voice: Node = null
var _badge: Label
var _mode_btn: Button
var _self_btn: Button
var _talk_btn: Button
var _note: Label
var _people: VBoxContainer
var _people_btn: Button
var _note_timer: = 0.0
var _refresh: = 0.0
var _people_sig: = ""


func _ready() -> void :
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge = Label.new()
	_badge.text = "MIC LIVE"
	_badge.add_theme_color_override("font_color", Color("ff3b30"))
	_badge.add_theme_font_size_override("font_size", 18)
	_badge.add_theme_constant_override("outline_size", 6)
	_badge.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))


	_badge.anchor_left = 0.0
	_badge.anchor_right = 1.0
	_badge.offset_left = 0
	_badge.offset_right = 0
	_badge.offset_top = 112
	_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge.visible = false
	add_child(_badge)
	var col: = VBoxContainer.new()
	col.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	col.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	col.offset_left = -12
	col.offset_right = -12
	col.custom_minimum_size = Vector2(220, 0)
	add_child(col)
	_mode_btn = Button.new()
	_mode_btn.pressed.connect(_cycle_mode)
	col.add_child(_mode_btn)
	_self_btn = Button.new()
	_self_btn.pressed.connect( func():
		if voice:
			voice.toggle_self_mute()
			_update_self_text()
	)
	col.add_child(_self_btn)
	_talk_btn = Button.new()
	_talk_btn.text = "Hold to talk"
	_talk_btn.custom_minimum_size = Vector2(0, 64)
	_talk_btn.button_down.connect( func(): if voice: voice.set_ptt(true))
	_talk_btn.button_up.connect( func(): if voice: voice.set_ptt(false))
	_talk_btn.visible = Platform.wants_touch()
	col.add_child(_talk_btn)
	_people_btn = Button.new()
	_people_btn.text = "Players: mute / volume"
	_people_btn.toggle_mode = true
	_people_btn.toggled.connect( func(on: bool): _people.visible = on)
	col.add_child(_people_btn)
	_people = VBoxContainer.new()
	_people.visible = false
	col.add_child(_people)
	_note = Label.new()
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size = Vector2(220, 0)
	_note.add_theme_constant_override("outline_size", 5)
	_note.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	col.add_child(_note)
	if voice != null:
		voice.mic_live_changed.connect( func(on: bool):
			_badge.visible = on and ( not voice.has_method("is_mic_live") or voice.is_mic_live())
		)
		voice.note_changed.connect(_show_note)
		voice.self_muted_changed.connect( func(_on: bool):
			_update_self_text()
			_people_sig = ""
			_refresh = 0.0
		)
	_update_mode_text()
	_update_self_text()


func _process(delta: float) -> void :
	var s: Node = voice.session if voice != null else null
	var parent_ui: Node = get_parent()
	var on_menu: = parent_ui != null and str(parent_ui.get("current")) == "menu"
	visible = s != null and s.has_method("is_networked") and s.is_networked() and not on_menu
	if visible:
		_fit_column()
	if _badge != null and voice != null and voice.has_method("is_mic_live"):
		_badge.visible = voice.is_mic_live()
	if _note_timer > 0.0:
		_note_timer -= delta
		if _note_timer <= 0.0:
			_note.text = ""
	_refresh -= delta
	if visible and _people.visible and _refresh <= 0.0:
		_refresh = 1.0
		_rebuild_people()


func _fit_column() -> void:
	var sz: = get_viewport_rect().size
	if sz.x >= 700.0:
		return
	for c in get_children():
		if c is VBoxContainer:
			var col: Control = c
			col.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
			col.offset_left = 12.0
			col.offset_right = -12.0
			col.offset_bottom = -12.0
			col.offset_top = -160.0
			col.custom_minimum_size.x = 0.0


func _cycle_mode() -> void :
	if voice == null:
		return

	var cur: = int(voice.mode)
	var nxt: = VOICE.Mode.PTT
	if cur == VOICE.Mode.OPEN:
		nxt = VOICE.Mode.PTT
	elif cur == VOICE.Mode.PTT:
		nxt = VOICE.Mode.OFF
	else:
		nxt = VOICE.Mode.OPEN
	voice.set_mode(nxt)
	_update_mode_text()


func _update_mode_text() -> void :
	if _mode_btn == null:
		return
	var m: = int(voice.mode) if voice != null else VOICE.Mode.OPEN
	_mode_btn.text = ["Voice: push to talk (V)", "Voice: open mic", "Voice: off"][m]
	_talk_btn.disabled = m != VOICE.Mode.PTT


func _update_self_text() -> void :
	if _self_btn == null:
		return
	var on: = bool(voice.self_muted) if voice != null else false
	_self_btn.text = "Unmute self (M)" if on else "Self-Mute (M)"


func _show_note(text: String) -> void :
	_note.text = text
	_note_timer = 6.0 if text != "" else 0.0


func _others() -> Array:
	var s: Node = voice.session
	var roster: = {}
	if s.is_authority():
		roster = s.players
	elif typeof(s.last_snapshot.get("roster", null)) == TYPE_DICTIONARY:
		roster = s.last_snapshot["roster"]
	var out: = []
	for slot in roster:
		var rec: Dictionary = roster[slot]

		var pid: = str(rec.get("public_id", ""))
		if pid == "" or not rec.get("connected", false) or int(slot) == int(s.local_id) or (s.is_authority() and int(slot) == 1):
			continue
		out.append([int(slot), rec, pid])
	return out


func _rebuild_people() -> void :
	var others: = _others()
	var sig: = ""
	for o in others:
		sig += "%d|%s|%s|%s;" % [o[0], str(o[1].get("name", "")), o[2], voice.is_muted(o[2])]
	sig += "self|%s;" % voice.self_muted

	if sig == _people_sig:
		return
	_people_sig = sig
	for c in _people.get_children():
		c.queue_free()
	var self_row: = HBoxContainer.new()
	var self_l: = Label.new()
	self_l.text = "You"
	self_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	self_row.add_child(self_l)
	var self_mute: = Button.new()
	self_mute.text = "Unmute self" if voice.self_muted else "Self-Mute"
	self_mute.pressed.connect( func():
		voice.toggle_self_mute()
		_update_self_text()
		_refresh = 0.3
	)
	self_row.add_child(self_mute)
	_people.add_child(self_row)
	for o in others:
		var slot: int = o[0]
		var rec: Dictionary = o[1]
		var pid: String = o[2]
		var row: = HBoxContainer.new()
		var name_l: = Label.new()
		name_l.text = str(rec.get("name", "Player"))
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_l)
		var mute: = Button.new()
		mute.text = "Unmute" if voice.is_muted(pid) else "Mute"
		mute.pressed.connect( func(): voice.toggle_mute(pid);_refresh = 0.3)
		row.add_child(mute)
		_people.add_child(row)
		var vol: = HSlider.new()
		vol.min_value = 0.0
		vol.max_value = 2.0
		vol.step = 0.1
		vol.value = voice.get_volume(pid)
		vol.custom_minimum_size = Vector2(200, 24)
		vol.value_changed.connect( func(v: float): voice.set_volume(pid, v))
		_people.add_child(vol)


func set_touch_controls(touch: bool) -> void :
	if _talk_btn:
		_talk_btn.visible = touch
