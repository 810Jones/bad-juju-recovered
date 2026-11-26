extends VBoxContainer





signal request(msg: Dictionary)

const C_TEXT: = Color("f1eadc")
const C_MUTED: = Color("b1c0bc")
const ERROR_TEXT: = {
	"not_connected": "Connect to a server first (Host co-op or Join co-op).", 
	"no_open_session": "No open session right now. Create one!", 
	"not_friends": "Can only join a mutual friend's session.", 
	"friend_not_in_session": "Your friend isn't in a session.", 
	"session_full": "That session is full.", 
	"unknown_session": "That session no longer exists.", 
	"invalid_session_id": "Session IDs are 8 letters/numbers.", 
	"bad_password": "Wrong session password.", 
	"bad_name": "Session name must be 1-32 characters.", 
	"bad_max_players": "Max players must be 2-8.", 
	"rate_limited": "Slow down a moment and try again.", 
	"server_full": "Server has too many sessions.", 
}

var toggle_btn: Button
var body: VBoxContainer
var refresh_btn: Button
var quick_join_btn: Button
var create_btn: Button
var name_edit: LineEdit
var max_spin: SpinBox
var password_edit: LineEdit
var friend_edit: LineEdit
var join_friend_btn: Button
var join_session_btn: Button
var status_label: Label
var list_box: VBoxContainer
var _rows: Array = []


func _init() -> void :
	name = "SessionBrowser"
	add_theme_constant_override("separation", 6)
	toggle_btn = _button("Multiplayer sessions")
	toggle_btn.toggle_mode = true
	toggle_btn.toggled.connect( func(on): body.visible = on)
	add_child(toggle_btn)
	body = VBoxContainer.new()
	body.visible = false
	add_child(body)
	quick_join_btn = _button("Quick Join")
	quick_join_btn.pressed.connect( func(): request.emit({"t": "sess_quick"}))
	body.add_child(quick_join_btn)
	var head: = HBoxContainer.new()
	refresh_btn = _button("Refresh list")
	refresh_btn.pressed.connect( func(): request.emit({"t": "sess_list"}))
	head.add_child(refresh_btn)
	body.add_child(head)
	list_box = VBoxContainer.new()
	body.add_child(list_box)
	name_edit = _edit("Session name")
	body.add_child(name_edit)
	var mrow: = HBoxContainer.new()
	mrow.add_child(_label("Max players", 15, C_MUTED))
	max_spin = SpinBox.new()
	max_spin.min_value = 2
	max_spin.max_value = 8
	max_spin.step = 1
	max_spin.rounded = true
	max_spin.value = 4
	mrow.add_child(max_spin)
	body.add_child(mrow)
	password_edit = _edit("Password (optional, blank = open)")
	password_edit.secret = true
	body.add_child(password_edit)
	create_btn = _button("Create Session")
	create_btn.pressed.connect(_on_create)
	body.add_child(create_btn)
	friend_edit = _edit("Friend ID or session ID")
	body.add_child(friend_edit)
	var frow: = HBoxContainer.new()
	join_friend_btn = _button("Join Friend")
	join_friend_btn.pressed.connect( func(): _send_id("sess_friend", "public_id"))
	frow.add_child(join_friend_btn)
	join_session_btn = _button("Join by Session ID")
	join_session_btn.pressed.connect( func(): _send_id("sess_join", "session_id"))
	frow.add_child(join_session_btn)
	body.add_child(frow)
	status_label = _label("", 14, C_MUTED)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(status_label)


func apply_reply(reply: Dictionary) -> void :
	var kind: = str(reply.get("t", ""))
	if not bool(reply.get("ok", false)):
		var code: = str(reply.get("error", ""))
		status_label.text = ERROR_TEXT.get(code, "Request refused.")
		return
	match kind:
		"sess_list":
			var rows: Variant = reply.get("sessions", [])
			_render(rows if typeof(rows) == TYPE_ARRAY else [])
			status_label.text = "%d session(s)" % _rows.size() if not _rows.is_empty() else "No sessions yet. Quick Join or create one."
		"sess_leave":
			status_label.text = "Left session."
		_:
			status_label.text = "In session %s" % str(reply.get("session_id", ""))


func row_count() -> int:
	return _rows.size()


func row_text(i: int) -> String:
	return _rows[i].label.text


func row_join_button(i: int) -> Button:
	return _rows[i].join


func _render(rows: Array) -> void :
	for r in _rows:
		r.box.queue_free()
	_rows.clear()
	for row in rows:
		if typeof(row) != TYPE_DICTIONARY:
			continue
		var sid: = str(row.get("session_id", ""))
		var box: = HBoxContainer.new()
		var lbl: = _label("%s  %d/%d  %s" % [
			str(row.get("name", "")), int(row.get("player_count", 0)), int(row.get("max_players", 0)), 
			"Password" if bool(row.get("has_password", false)) else "Open"], 15, C_TEXT)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.clip_text = true
		box.add_child(lbl)
		var join: = _button("Join")
		var locked: = bool(row.get("has_password", false))
		join.pressed.connect( func(): _join_row(sid, locked))
		box.add_child(join)
		list_box.add_child(box)
		_rows.append({"session_id": sid, "label": lbl, "join": join, "box": box})


func _join_row(sid: String, locked: bool) -> void :
	var msg: = {"t": "sess_join", "session_id": sid}

	if locked and password_edit.text != "":
		msg["password"] = password_edit.text
	request.emit(msg)


func _on_create() -> void :
	var msg: = {"t": "sess_create", "name": name_edit.text.strip_edges(), "max_players": int(max_spin.value)}
	if password_edit.text != "":
		msg["password"] = password_edit.text
	request.emit(msg)


func _send_id(kind: String, key: String) -> void :
	var v: = friend_edit.text.strip_edges().to_upper()
	if v == "":
		status_label.text = "Enter a friend ID or session ID."
		return
	request.emit({"t": kind, key: v})


func _label(text: String, size: int, color: Color) -> Label:
	var l: = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _button(text: String) -> Button:
	var b: = Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 44)
	return b


func _edit(placeholder: String) -> LineEdit:
	var e: = LineEdit.new()
	e.placeholder_text = placeholder
	e.custom_minimum_size = Vector2(0, 40)
	e.add_theme_color_override("font_color", C_TEXT)
	return e
