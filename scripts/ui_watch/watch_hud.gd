class_name WatchHud
extends Control
# Draws the life bars, the objective title, and the player-name line.








const C_GLOW: = Color(0.42, 1.0, 0.48)
const C_GLOW_DIM: = Color(0.42, 1.0, 0.48, 0.35)
const C_LIFE: = Color(0.78, 0.1, 0.08)
const C_SPIRIT: = Color(0.32, 0.92, 0.38)
const C_TEXT: = Color(0.9, 0.95, 0.88)
const C_MUTED: = Color(0.7, 0.78, 0.68, 0.9)
const C_BG: = Color(0.02, 0.04, 0.03, 0.82)
const FONT_PATH: = "res://assets/fonts/ProtestRevolution-Regular.ttf"
const HINT_SECONDS: = 8.0

var ui: Node
var main: Node
var font: Font
var _d: Dictionary = {}
var _obj_title: Label
var _obj_sub: Label
var _obj_hint: Label
var _hint_last: = ""
var _hint_t: = 0.0
var _weapon: Label
var _party: Label
var _clock: Label
var _eat: Button
var _heal: Button
var _bag: Button
var _row: HBoxContainer
var _styled: = {}
var _phone: = false
var _scale: = 1.0


func _init() -> void :
	name = "WatchHud"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


func setup(p_ui: Node, p_main: Node) -> void :
	ui = p_ui
	main = p_main
	font = load(FONT_PATH) if ResourceLoader.exists(FONT_PATH) else null
	_obj_title = _label(34, C_GLOW, true)
	_obj_sub = _label(16, C_TEXT, false)
	_obj_hint = _label(14, C_MUTED, false)
	_obj_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for l in [_obj_title, _obj_sub, _obj_hint]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.set_anchors_preset(Control.PRESET_CENTER_TOP)
		l.grow_horizontal = Control.GROW_DIRECTION_BOTH
		add_child(l)
	_weapon = _label(20, C_TEXT, true)
	_weapon.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_weapon.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_weapon.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_weapon.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_weapon)
	_clock = _label(18, C_GLOW, true)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clock.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	add_child(_clock)
	_party = _label(14, C_TEXT, false)
	_party.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_party.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_party.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(_party)
	_row = HBoxContainer.new()
	_row.add_theme_constant_override("separation", 6)
	_eat = _small_button("Eat", func(): ui.eat_pressed.emit())
	_heal = _small_button("Heal", func(): ui.medicine_pressed.emit())
	_bag = _small_button("Bag", func(): ui.bag_pressed.emit())
	for b in [_eat, _heal, _bag]:
		_row.add_child(b)
	add_child(_row)


func _label(fs: int, c: Color, glow: bool) -> Label:
	var l: = Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if font and glow:
		l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", 6 if glow else 4)
	if glow:
		l.add_theme_color_override("font_shadow_color", Color(C_GLOW, 0.45))
		l.add_theme_constant_override("shadow_outline_size", 12)
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", 0)
	return l


static func glow_box(bg: Color, edge: Color, radius: int, pad: int, glow: = 0.3) -> StyleBoxFlat:
	var s: = StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.5
	s.content_margin_bottom = pad * 0.5
	s.shadow_color = Color(C_GLOW, glow)
	s.shadow_size = 6 if glow > 0.0 else 0
	s.anti_aliasing = true
	return s


static func style_button(b: Button, radius: int) -> void :
	if b == null:
		return
	b.add_theme_stylebox_override("normal", glow_box(Color(0.02, 0.06, 0.03, 0.78), Color(C_GLOW, 0.7), radius, 8, 0.25))
	b.add_theme_stylebox_override("hover", glow_box(Color(0.04, 0.12, 0.06, 0.85), C_GLOW, radius, 8, 0.4))
	b.add_theme_stylebox_override("pressed", glow_box(Color(0.1, 0.3, 0.12, 0.9), C_GLOW, radius, 8, 0.6))
	b.add_theme_stylebox_override("hover_pressed", glow_box(Color(0.1, 0.3, 0.12, 0.9), C_GLOW, radius, 8, 0.6))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("disabled", glow_box(Color(0.02, 0.04, 0.03, 0.6), Color(C_GLOW, 0.25), radius, 8, 0.0))
	b.add_theme_color_override("font_color", C_TEXT)
	b.add_theme_color_override("font_hover_color", C_GLOW)
	if b.has_meta("title"):
		var t: Label = b.get_meta("title")
		t.add_theme_color_override("font_color", C_TEXT)


func _small_button(text: String, cb: Callable) -> Button:
	var b: = Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(64, 40)
	b.add_theme_font_size_override("font_size", 15)
	style_button(b, 20)
	b.pressed.connect(cb)
	return b


func set_data(d: Dictionary) -> void :
	_d = d
	queue_redraw()


func active() -> bool:
	return visible




func _process(delta: float) -> void :
	var on: bool = ui.current == "play" and _has_watch()
	if visible != on:
		visible = on
		_apply_takeover(on)
	if not on:
		return

	for key in ["hud", "goal_card", "roster_panel"]:
		var c = ui.get(key)
		if c and c.visible and not (key == "roster_panel" and _coop()):
			c.visible = false
	var story: = main.get_node_or_null("StoryDirector")
	if story and story.get("_tracker") and story._tracker.visible:
		story._tracker.visible = false
	_restyle_touch()
	_layout()
	_update_text(delta)
	queue_redraw()


func _has_watch() -> bool:
	var run: Variant = main.get("run")
	if typeof(run) != TYPE_DICTIONARY or run.is_empty():
		return false
	return StoryState.has_watch(run)


func _coop() -> bool:
	var c: Variant = main.get("coop")
	return c != null and c.is_networked()


func _apply_takeover(on: bool) -> void :
	if ui.minimap:
		ui.minimap.round_style = on
	if ui.get("joystick"):
		ui.joystick.set("glow", on)
		ui.joystick.queue_redraw()
	if not on:
		for key in ["hud", "goal_card"]:
			if ui.get(key):
				ui.get(key).visible = ui.current == "play"
		if ui.has_method("_sync_goal_card"):
			ui._sync_goal_card()


func _restyle_touch() -> void :

	var keys: = ["fire_btn", "jump_btn", "crouch_btn", "sprint_btn", "interact_btn", "more_btn", "chat_btn", "craft_btn", "ping_btn", "stakes_btn", "emote_btn", 
		"pistol_btn", "melee_btn", "reload_btn", "grenade_btn", "molotov_btn", "smoke_btn", "radio_button"]
	for key in keys:
		var b = ui.get(key)
		if b is Button and not _styled.has(key):
			_styled[key] = true
			var round_btn: bool = key in ["fire_btn", "jump_btn", "crouch_btn"]
			style_button(b, 60 if round_btn else 12)
	var tray = ui.get("field_tray")
	if tray and not _styled.has("field_tray"):
		_styled["field_tray"] = true
		for b in tray.get_children():
			if b is Button:
				style_button(b, 12)

	for key in ["fire_btn", "jump_btn"]:
		var b = ui.get(key)
		if b is Control and b.visible:
			var h: = clampf(maxf(b.custom_minimum_size.y, 64.0), 64.0, 92.0)
			if not is_equal_approx(b.custom_minimum_size.x, h) or not is_equal_approx(b.custom_minimum_size.y, h):
				b.custom_minimum_size = Vector2(h, h)
				b.size = Vector2(h, h)
	var fb = ui.get("fire_btn")
	if fb and fb.has_meta("title"):
		var t: Label = fb.get_meta("title")
		var want: = "SWING" if str(_d.get("weapon", "")) == "melee" else "FIRE"
		if t.text != want:
			t.text = want
		var sub = ui._sub(fb)
		if sub and sub.visible:
			sub.visible = false


func _safe() -> Rect2:
	var sz: Vector2 = get_viewport_rect().size
	var safe: Rect2 = ui._menu_layout_safe if ui.get("_menu_layout_safe") and ui._menu_layout_safe.size.x > 1.0 else Rect2(Vector2.ZERO, sz)
	return safe


func _layout() -> void :
	var sz: Vector2 = get_viewport_rect().size
	_phone = minf(sz.x, sz.y) < 500.0
	var portrait: = sz.y > sz.x
	_scale = 0.78 if _phone else 1.0
	var safe: = _safe()
	var top: = safe.position.y + 10.0

	var tfs: = 22 if _phone else 36
	_obj_title.add_theme_font_size_override("font_size", tfs)
	_obj_sub.add_theme_font_size_override("font_size", 13 if _phone else 16)
	_obj_hint.add_theme_font_size_override("font_size", 12 if _phone else 14)
	var half: = minf(260.0, sz.x * 0.5 - 150.0) if not portrait else sz.x * 0.5 - 12.0
	var otop: = top + (118.0 if portrait else 0.0)
	_obj_title.offset_left = - half
	_obj_title.offset_right = half
	_obj_title.offset_top = otop
	_obj_sub.offset_left = - half
	_obj_sub.offset_right = half
	_obj_sub.offset_top = otop + tfs * 1.25
	_obj_hint.offset_left = - half
	_obj_hint.offset_right = half
	_obj_hint.offset_top = _obj_sub.offset_top + (18.0 if _phone else 22.0)
	_obj_hint.custom_minimum_size.x = half * 2.0

	var bh: = 36.0 if _phone else 40.0
	for b in [_eat, _heal, _bag]:
		b.custom_minimum_size = Vector2(56.0 if _phone else 66.0, bh)
		b.add_theme_font_size_override("font_size", 13 if _phone else 15)
	_row.position = Vector2(safe.position.x + 14.0, top + _bars_height() + 6.0)
	_row.size = _row.get_combined_minimum_size()

	var tray: Control = ui.get("field_tray")
	if tray:
		tray.position = Vector2(safe.position.x + 12.0, _row.position.y + bh + 8.0)
		tray.custom_minimum_size.x = 0.0
		tray.size.x = 0.0
		var build: Node = tray.get_child(0) if tray.get_child_count() > 0 else null
		if build is Button and bool(ui.touch_controls) and build.visible:
			build.visible = false

	var mm: Control = ui.minimap
	if mm:
		place_name_under_map(sz)
	if _clock:
		_place_clock_near_map(sz, safe, portrait)
	if portrait:
		_weapon.visible = false
	else:
		_weapon.visible = true

	var anchor_y: = sz.y - safe.end.y
	var above: = 0.0
	for key in ["fire_btn", "weapon_bar"]:
		var c = ui.get(key)
		if c is Control and c.visible:
			above = maxf(above, sz.y - c.get_global_rect().position.y)
	_weapon.offset_right = - (sz.x - safe.end.x) - 16.0
	_weapon.offset_left = _weapon.offset_right - 260.0
	_weapon.offset_bottom = - maxf(above, anchor_y + 12.0) - 8.0
	_weapon.offset_top = _weapon.offset_bottom
	_weapon.add_theme_font_size_override("font_size", 16 if _phone else 21)


func _bars_height() -> float:

	var fs: = float(int(17 * _scale + 0.5))
	var one: = fs + 4.0 + 11.0 * _scale + 3.0
	return one * 2.0 + 4.0 + 22.0 * _scale


func _update_text(delta: float) -> void :
	var run: Dictionary = main.run
	var title: = ""
	var sub: = ""
	var tracker: = ""
	if main.player:
		tracker = StoryState.tracker_text(run, main.player.position)
	if tracker != "":
		var parts: = tracker.split(" · ")
		title = parts[0]
		sub = parts[1] if parts.size() > 1 else ""
	else:
		title = str(_d.get("stage", ""))
		sub = str(_d.get("clock", ""))
	_obj_title.text = title.to_upper()
	_obj_sub.text = sub
	if _clock:
		_clock.text = str(_d.get("clock", ""))
	var hint: = str(_d.get("hint", ""))
	if hint != _hint_last:
		_hint_last = hint
		_hint_t = HINT_SECONDS
	_hint_t = maxf(0.0, _hint_t - delta)
	_obj_hint.text = hint
	_obj_hint.modulate.a = clampf(_hint_t / 1.5, 0.0, 1.0) if float(_d.get("hp", 100.0)) >= 30.0 else 1.0
	var gun: = str(_d.get("gun_name", "Pistol"))
	if str(_d.get("weapon", "")) == "melee":
		_weapon.text = str(_d.get("melee_name", "Melee")).to_upper()
	elif bool(_d.get("pistol_owned", false)):
		var ammo: = "RELOADING" if int(_d.get("reloading_flag", 0)) > 0 else "%d / %d" % [int(_d.get("clip", 0)), int(_d.get("reserve", 0))]
		_weapon.text = "%s   %s" % [gun.to_upper(), ammo]
	else:
		_weapon.text = ""
	_eat.text = "Eat %d" % int(_d.get("food", 0))
	_eat.disabled = int(_d.get("food", 0)) <= 0
	_heal.text = "Heal %d" % int(_d.get("medicine", 0))
	_heal.disabled = int(_d.get("medicine", 0)) <= 0
	_party.text = _party_text()



# Park the time of day just beside the minimap, never on the disc.
# Portrait: left of the map (and the settings gear if it is there) so the
# title that sits under the map is left alone. Landscape: left of the map,
# top-aligned.
func _place_clock_near_map(sz: Vector2, safe: Rect2, portrait: bool) -> void:
	_clock.add_theme_font_size_override("font_size", 14 if _phone else 16)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clock.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_clock.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var mm: Control = ui.minimap
	var clock_w: = 148.0 if not _phone else 128.0
	if mm == null or not mm.visible:
		_clock.offset_right = - (sz.x - safe.end.x) - 16.0
		_clock.offset_left = _clock.offset_right - clock_w
		_clock.offset_top = safe.position.y + 8.0
		return
	var map_w: = maxf(mm.size.x, mm.custom_minimum_size.x)
	var right: = - mm.offset_right
	var top: = mm.offset_top
	var gap: = 8.0
	var from_right: = right + map_w + gap
	var gear = ui.get("settings_btn")
	if portrait and gear is Control and gear.visible:
		var gw: = maxf(gear.size.x, gear.custom_minimum_size.x)
		from_right = - gear.offset_right + gw + gap
	_clock.offset_right = - from_right
	_clock.offset_left = _clock.offset_right - clock_w
	_clock.offset_top = top + (6.0 if not portrait else 4.0)
	# If the clock would run into the left safe edge, drop it under the map
	# on the right instead. The watch title is already pushed below the map
	# in portrait, so keep the clock on the map's right half.
	var left_px: = sz.x + _clock.offset_left
	if left_px < safe.position.x + 8.0:
		_clock.offset_right = mm.offset_right
		_clock.offset_left = mm.offset_right - map_w
		_clock.offset_top = top + map_w + 4.0


func place_name_under_map(sz: Vector2) -> void:
	if _party == null:
		return
	var right: = 12.0
	var map_h: = 112.0
	_party.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_party.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_party.custom_minimum_size.x = minf(150.0, maxf(80.0, sz.x * 0.4))
	_party.offset_right = -right
	_party.offset_left = _party.offset_right - _party.custom_minimum_size.x
	_party.offset_top = right + map_h + 8.0
	_party.add_theme_font_size_override("font_size", 12 if _phone else 14)


func _party_text() -> String:
	var me: = str(main.profile.display_name()).to_upper()
	var lines: Array = ["%s  %d" % [me, maxi(0, roundi(float(_d.get("hp", 0.0))))]]
	var c: Variant = main.get("coop")
	if c != null and c.is_networked():
		var players: Variant = c.get("players")
		if typeof(players) == TYPE_DICTIONARY:
			for id in players:
				var p: Dictionary = players[id]
				var n: = str(p.get("name", ""))
				if n == "" or n.to_upper() == me or not bool(p.get("connected", true)):
					continue
				lines.append("%s  %d" % [n.to_upper(), maxi(0, roundi(float(p.get("hp", 0.0))))])
				if lines.size() >= 5:
					break
	return "\n".join(lines)




func _draw() -> void :
	if _d.is_empty():
		return
	var safe: = _safe()
	var x: = safe.position.x + 14.0
	var y: = safe.position.y + 10.0
	var w: = (170.0 if _phone else 230.0)
	var hp: = float(_d.get("hp", 0.0))
	var max_hp: = maxf(1.0, float(_d.get("max_hp", 100.0)))
	y = _bar(x, y, w, "LIFE", hp, max_hp, C_LIFE)
	y = _bar(x, y + 4.0, w, "SPIRIT", float(_d.get("hunger", 0.0)), 100.0, C_SPIRIT)
	var info: = "DAY %s   $%d" % [str(_d.get("day", "")), int(_d.get("money", 0))]
	if int(_d.get("weight", 0)) > int(_d.get("weight_limit", 30)):
		info += "   OVERLOADED"
	var fs: = int(13 * _scale + 0.5)
	draw_string_outline(get_theme_default_font(), Vector2(x + 2, y + 14.0 * _scale), info, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 4, Color(0, 0, 0, 0.85))
	draw_string(get_theme_default_font(), Vector2(x + 2, y + 14.0 * _scale), info, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, C_MUTED)


func _bar(x: float, y: float, w: float, label: String, v: float, vmax: float, c: Color) -> float:
	var f: Font = font if font else get_theme_default_font()
	var fs: = int(17 * _scale + 0.5)
	var base: = y + fs
	draw_string_outline(f, Vector2(x + 2, base), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.9))
	draw_string(f, Vector2(x + 2, base), label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.92, 0.93, 0.9))
	var val: = str(maxi(0, roundi(v)))
	var vw: = f.get_string_size(val, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var vc: = C_SPIRIT if c == C_SPIRIT else Color(0.45, 1.0, 0.5)
	draw_string_outline(f, Vector2(x + w - vw - 2, base), val, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.9))
	draw_string(f, Vector2(x + w - vw - 2, base), val, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, vc)
	var by: = base + 4.0
	var bh: = 11.0 * _scale
	var r: = Rect2(x, by, w, bh)
	var k: = clampf(v / vmax, 0.0, 1.0)
	_round_rect(r.grow(2.0), Color(0.46, 0.47, 0.44))
	_round_rect(r.grow(1.0), Color(0.02, 0.02, 0.02, 0.95))
	if k > 0.0:
		var fr: = Rect2(r.position, Vector2(maxf(bh, r.size.x * k), bh))
		_round_rect(fr.grow(2.5), Color(c, 0.25))
		_round_rect(fr, c)
		_round_rect(Rect2(fr.position + Vector2(2, 1), Vector2(fr.size.x - 4, bh * 0.35)), Color(1, 1, 1, 0.18))
	return by + bh + 3.0


func _round_rect(r: Rect2, c: Color) -> void :
	var sb: = StyleBoxFlat.new()
	sb.bg_color = c
	sb.set_corner_radius_all(int(ceilf(r.size.y * 0.5)))
	sb.anti_aliasing = true
	draw_style_box(sb, r)
