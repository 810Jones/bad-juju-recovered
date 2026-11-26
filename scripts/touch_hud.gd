class_name TouchHud
extends RefCounted



const ACTIONS: = ["interact", "chat", "craft", "ping", "stakes", "jump", "crouch", "emote", "sprint", "fire"]


const DEFAULT_LAYOUT: = {
	"fire": {"x": 0.98, "y": 0.9}, 
	"jump": {"x": 0.7, "y": 0.9}, 
	"emote": {"x": 0.7, "y": 0.78}, 
	"interact": {"x": 0.98, "y": 0.66}, 
	"sprint": {"x": 0.02, "y": 0.78}, 
	"crouch": {"x": 0.28, "y": 0.78}, 
	"craft": {"x": 0.02, "y": 0.54}, 
	"ping": {"x": 0.02, "y": 0.66}, 
	"chat": {"x": 0.28, "y": 0.54}, 
	"stakes": {"x": 0.28, "y": 0.66}, 
}





const LANDSCAPE_BR: = {
	"fire": Vector2(12, 92), 
	"interact": Vector2(12, 200), 
	"jump": Vector2(172, 100), 
	"emote": Vector2(172, 184), 
	"crouch": Vector2(272, 100), 
	"sprint": Vector2(372, 108), 
}
const LANDSCAPE_TL: = {
	"craft": Vector2(12, 0.5), 
	"ping": Vector2(124, 0.5), 
	"chat": Vector2(12, 0.62), 
	"stakes": Vector2(124, 0.62), 
}


static func landscape_layout(map: Dictionary, area: Rect2) -> Dictionary:
	var out: = {}
	for key in LANDSCAPE_BR:
		var c: Control = map.get(key)
		if c == null:
			continue
		var sz: = _size_of(c)
		var gap: Vector2 = LANDSCAPE_BR[key]
		var px: = area.size.x - gap.x - sz.x
		var py: = area.size.y - gap.y - sz.y
		out[key] = {"x": px / maxf(1.0, area.size.x - sz.x), "y": py / maxf(1.0, area.size.y - sz.y)}
	for key in LANDSCAPE_TL:
		var c2: Control = map.get(key)
		if c2 == null:
			continue
		var sz2: = _size_of(c2)
		var spec: Vector2 = LANDSCAPE_TL[key]
		out[key] = {"x": spec.x / maxf(1.0, area.size.x - sz2.x), "y": spec.y}
	return out



static func portrait_layout(map: Dictionary, area: Rect2) -> Dictionary:


	var out: = {}
	var gap: = 8.0
	var fire: Control = map.get("fire")
	var jump: Control = map.get("jump")
	var melee: Control = map.get("melee")
	var more: Control = map.get("more")
	var fire_sz: = _size_of(fire) if fire else Vector2(160, 72)
	var jump_sz: = _size_of(jump) if jump else Vector2(88, 72)
	var melee_sz: = _size_of(melee) if melee else Vector2(72, 72)
	var more_sz: = _size_of(more) if more else Vector2(100, 56)
	var fire_pos: = Vector2(area.end.x - gap - fire_sz.x, area.end.y - gap - fire_sz.y)
	var jump_pos: = Vector2(area.end.x - gap - jump_sz.x, fire_pos.y - gap - jump_sz.y)

	var melee_pos: = Vector2(jump_pos.x - gap - melee_sz.x, jump_pos.y + jump_sz.y - melee_sz.y)

	var more_pos: = Vector2(area.position.x + gap, jump_pos.y - 22.0)
	var placed: = {
		"fire": [fire, fire_pos, fire_sz], 
		"jump": [jump, jump_pos, jump_sz], 
		"melee": [melee, melee_pos, melee_sz], 
		"more": [more, more_pos, more_sz], 
	}
	for key in placed:
		var rec: Array = placed[key]
		var ctrl: Control = rec[0]
		if ctrl == null:
			continue
		var pos: Vector2 = rec[1]
		var sz: Vector2 = rec[2]
		pos.x = clampf(pos.x, area.position.x, area.end.x - sz.x)
		pos.y = clampf(pos.y, area.position.y, area.end.y - sz.y)
		out[key] = {
			"x": (pos.x - area.position.x) / maxf(1.0, area.size.x - sz.x), 
			"y": (pos.y - area.position.y) / maxf(1.0, area.size.y - sz.y), 
		}
	return out


static func _size_of(c: Control) -> Vector2:
	var sz: Vector2 = c.custom_minimum_size
	if sz == Vector2.ZERO:
		sz = c.size
	if sz == Vector2.ZERO:
		sz = Vector2(88, 64)
	return sz


static func attach(ui: Node) -> void :
	_make_btn(ui, "interact_btn", "Interact", "interact_pressed", Vector2(120, 64))
	_make_btn(ui, "chat_btn", "Chat", "chat_pressed", Vector2(110, 64))
	_make_btn(ui, "craft_btn", "Craft", "craft_pressed", Vector2(110, 64))
	_make_btn(ui, "ping_btn", "Ping", "ping_pressed", Vector2(110, 64))
	_make_btn(ui, "stakes_btn", "Stakes", "defense_pressed", Vector2(110, 64))
	_make_btn(ui, "jump_btn", "Jump", "jump_pressed", Vector2(88, 72))
	_make_btn(ui, "crouch_btn", "Crouch", "crouch_pressed", Vector2(88, 72))
	_make_btn(ui, "emote_btn", "Emote", "emote_pressed", Vector2(88, 72))
	_make_btn(ui, "sprint_btn", "Sprint", "sprint_pressed", Vector2(100, 64))
	if ui.get("more_btn") == null:
		_make_btn(ui, "more_btn", "More", "", Vector2(100, 56))
		ui.more_btn.pressed.connect( func(): toggle_more(ui))
	ui.interact_btn.visible = false
	_icon_button(ui.jump_btn, "jump")
	_icon_button(ui.crouch_btn, "crouch")
	_icon_button(ui.emote_btn, "smiley")
	_ensure_fire_icon(ui)
	ui.outlook_panel = _make_outlook(ui)
	if ui.get("fund_label") == null:
		var fund: = Label.new()
		fund.name = "TownFundLabel"
		fund.add_theme_font_size_override("font_size", 13)
		fund.add_theme_color_override("font_color", Color("e6ad62"))
		fund.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ui.fund_label = fund
		if ui.get("hud"):


			var col: Node = ui.hud.get_child(0) if ui.hud.get_child_count() > 0 else ui.hud
			col.add_child(fund)
			var cash = ui.get("money_label")
			if cash is Node and cash.get_parent() == col:
				col.move_child(fund, cash.get_index() + 1)
	ui.on_screen_pad = OnScreenPad.new()
	ui.on_screen_pad.name = "OnScreenPad"
	ui.root.add_child(ui.on_screen_pad)
	for edit in typable_fields(ui):
		ui.on_screen_pad.attach(edit)
		edit.virtual_keyboard_enabled = true
	if ui.has_method("_build_emote_wheel"):
		ui._build_emote_wheel()
	else:
		_build_emote_wheel(ui)



static func extra_pads() -> Array:
	return ["craft", "ping", "chat", "stakes", "emote", "sprint", "crouch"]


static func toggle_more(ui: Node) -> void :
	ui.set("more_open", not bool(ui.get("more_open")))
	var sz: Vector2 = ui.get("_menu_layout_size") if ui.get("_menu_layout_size") != null else Vector2(390, 844)
	if sz.x <= 1.0:
		sz = Vector2(390, 844)
	var safe: Rect2 = ui.get("_menu_layout_safe") if ui.get("_menu_layout_safe") != null else Rect2(Vector2.ZERO, sz)
	if safe.size.x <= 1.0:
		safe = Rect2(Vector2.ZERO, sz)
	apply_portrait_extras(ui, sz, safe)


static func apply_portrait_extras(ui: Node, view_size: Vector2, safe: Rect2) -> void :
	var portrait: = view_size.y > view_size.x or view_size.x < 500.0
	var on: = str(ui.get("current")) == "play" and bool(ui.get("touch_controls"))
	var more: Control = ui.get("more_btn")
	var open: = portrait and on and bool(ui.get("more_open"))
	if more:
		more.visible = portrait and on
	var melee: Control = ui.get("melee_btn")
	if melee and melee.get_parent() == ui.root:
		melee.visible = on
	var map: = control_map(ui)
	var area: = SafeAreaLayout.inset_rect(view_size, safe)
	var gap: = 8.0

	var col_w: = 110.0
	var row_h: = 56.0
	var left_x: = area.position.x + gap
	var keys: Array = extra_pads()

	var more_c: Control = more
	var base_y: = area.end.y - 160.0
	if more_c:
		base_y = more_c.position.y - gap
	var i: = 0
	for key in keys:
		var b: Control = map.get(key)
		if b == null:
			continue
		if not portrait:

			continue
		b.visible = open
		if not open:
			continue
		var sz: = _size_of(b)
		col_w = maxf(col_w, sz.x)
		row_h = maxf(row_h, sz.y)
		var col: = i % 2
		var row: = int(i / 2)
		var pos: = Vector2(left_x + col * (col_w + gap), base_y - (row + 1) * (row_h + gap) + gap)
		pos.x = clampf(pos.x, area.position.x, area.end.x - sz.x)
		pos.y = clampf(pos.y, area.position.y, area.end.y - sz.y)
		b.set_anchors_preset(Control.PRESET_TOP_LEFT)
		b.position = pos
		b.offset_left = pos.x
		b.offset_top = pos.y
		b.offset_right = pos.x + sz.x
		b.offset_bottom = pos.y + sz.y
		i += 1
	var bar: Control = ui.get("weapon_bar")
	if bar and portrait:

		bar.visible = open and on
	var tray: Control = ui.get("field_tray")
	if tray and portrait:
		tray.visible = open and on
		if open:
			tray.position = Vector2(left_x, maxf(area.position.y + 8.0, base_y - (int((i + 1) / 2) + 1) * (row_h + gap) - 8.0 - 120.0))
	var eat: Control = ui.get("eat_btn")
	if portrait and eat and eat.get_parent() is Control:
		(eat.get_parent() as Control).visible = open
	var fund: Control = ui.get("fund_label")
	if portrait and fund:
		fund.visible = open
	var hud: Control = ui.get("hud")
	if portrait and hud:
		hud.reset_size()


static func typable_fields(ui: Node) -> Array:
	var out: Array = []
	for key in ["name_edit", "chat_edit", "room_code_edit", "friend_code_input"]:
		var e = ui.get(key)
		if e is LineEdit:
			out.append(e)
	return out


static func control_map(ui: Node) -> Dictionary:
	return {
		"interact": ui.get("interact_btn"), 
		"chat": ui.get("chat_btn"), 
		"craft": ui.get("craft_btn"), 
		"ping": ui.get("ping_btn"), 
		"stakes": ui.get("stakes_btn"), 
		"jump": ui.get("jump_btn"), 
		"crouch": ui.get("crouch_btn"), 
		"emote": ui.get("emote_btn"), 
		"sprint": ui.get("sprint_btn"), 
		"fire": ui.get("fire_btn"), 
		"melee": ui.get("melee_btn"), 
		"more": ui.get("more_btn"), 
		"smoke": ui.get("smoke_btn"), 
		"grenade": ui.get("grenade_btn"), 
		"molotov": ui.get("molotov_btn"), 
		"joystick": ui.get("joystick"), 
	}


static func _short_interact(text: String) -> String:
	var short: = {
		"Save progress": "Save", 
		"Enter store": "Store", 
		"Pick up the radio": "Radio", 
		"Upgrade at the workbench": "Upgrade", 
		"Revive teammate": "Revive", 
	}
	if text in short:
		return str(short[text])

	if text.begins_with("Enter ") and text.length() > 10:
		return "Enter"
	if text.length() > 12:
		return "Use"
	return text


static func set_interact(ui: Node, text: String) -> void :
	var b = ui.get("interact_btn")
	if b == null:
		return
	var show: = text != "" and bool(ui.touch_controls) and str(ui.current) == "play"
	b.visible = show
	if show:
		var label: = _short_interact(text)
		(b.get_meta("title") as Label).text = label
		var sub = ui._sub(b)
		sub.text = "Tap"
		sub.visible = true

		var tl: Label = b.get_meta("title")
		tl.autowrap_mode = TextServer.AUTOWRAP_OFF
		tl.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		tl.clip_text = false
		b.clip_contents = false
		b.clip_text = false
		var metrics: Dictionary = ui.button_metrics(ui._menu_layout_size) if ui._menu_layout_size.x > 1.0 else {"h": 64.0, "fs": 20}
		var fs: = int(metrics.get("fs", 20))
		tl.add_theme_font_size_override("font_size", fs)
		var need_w: = 16.0 + float(fs) * 0.62 * float(label.length())
		b.custom_minimum_size.x = clampf(need_w, 88.0, 168.0)
		b.custom_minimum_size.y = float(metrics.get("h", 64.0))


static func set_weapon_icon(ui: Node, weapon: String, gun_name: String) -> void :
	_ensure_fire_icon(ui)
	if ui.fire_icon:
		ui.fire_icon.texture = TouchIcons.for_weapon(weapon, gun_name)
	var title: Label = ui.fire_btn.get_meta("title") if ui.fire_btn else null
	if title:
		title.text = "Swing" if weapon == "melee" else "Attack"


static func _reparent_melee(melee: Control, new_parent: Node) -> void :
	if melee == null or new_parent == null:
		return
	if melee.get_parent() != new_parent:
		if melee.get_parent():
			melee.get_parent().remove_child(melee)
		new_parent.add_child(melee)

	melee.set_anchors_preset(Control.PRESET_TOP_LEFT)
	melee.anchor_right = 0.0
	melee.anchor_bottom = 0.0
	melee.position = Vector2.ZERO
	melee.offset_left = 0.0
	melee.offset_top = 0.0
	melee.offset_right = 0.0
	melee.offset_bottom = 0.0


static func compact_weapon_bar(ui: Node, view_size: Vector2) -> void :

	var bar: Control = ui.get("weapon_bar")
	if bar == null:
		return
	var portrait: = view_size.y > view_size.x or view_size.x < 500.0
	var narrow: = view_size.x < 700.0
	var melee: Control = ui.get("melee_btn")
	if melee:
		if portrait:
			_reparent_melee(melee, ui.root)
		elif ui.get("weapon_wrap"):
			_reparent_melee(melee, ui.weapon_wrap)
		elif ui.get("weapon_bar"):
			_reparent_melee(melee, ui.weapon_bar)
	var w: = 56.0 if narrow else 112.0
	var h: = 56.0 if narrow else 62.0
	var gap: = 4 if narrow else 8
	if bar is HBoxContainer:
		bar.add_theme_constant_override("separation", gap)
	for b in [ui.get("grenade_btn"), ui.get("molotov_btn"), ui.get("smoke_btn"), ui.get("pistol_btn"), ui.get("melee_btn"), ui.get("reload_btn")]:
		if b == null:
			continue
		if narrow and b == ui.get("melee_btn"):

			b.custom_minimum_size = Vector2(72.0, 72.0)
		else:
			b.custom_minimum_size = Vector2(w, h)
		if b.has_meta("title"):
			var tl: Label = b.get_meta("title")
			if narrow:
				var short: = {
					"Grenade": "Nade", 
					"Molotov": "Molly", 
					"Reload": "Reload", 
				}
				if tl.text in short:
					tl.text = short[tl.text]
				tl.add_theme_font_size_override("font_size", 13)
				tl.autowrap_mode = TextServer.AUTOWRAP_OFF
				tl.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
			else:
				var longn: = {"Nade": "Grenade", "Molly": "Molotov"}
				if tl.text in longn:
					tl.text = longn[tl.text]
	if narrow and bar is HBoxContainer:


		bar.custom_minimum_size = Vector2(0, 0)
		var cols: = 2 if view_size.x < 500.0 else 3
		var wrap: Control = ui.get("weapon_wrap") as Control
		if wrap == null:
			wrap = GridContainer.new()
			wrap.name = "WeaponWrap"
			wrap.columns = cols
			wrap.add_theme_constant_override("h_separation", gap)
			wrap.add_theme_constant_override("v_separation", gap)
			var kids: Array = bar.get_children()
			for c in kids:
				bar.remove_child(c)
				wrap.add_child(c)
			bar.add_child(wrap)
			ui.weapon_wrap = wrap
		else:
			(wrap as GridContainer).columns = cols
			wrap.add_theme_constant_override("h_separation", gap)
			wrap.add_theme_constant_override("v_separation", gap)
	elif ( not narrow) and ui.get("weapon_wrap"):
		var grid: Control = ui.weapon_wrap
		for c in grid.get_children():
			grid.remove_child(c)
			bar.add_child(c)
		grid.queue_free()
		ui.weapon_wrap = null



static func place_weapon_bar(ui: Node, view_size: Vector2, safe: Rect2) -> void :
	compact_weapon_bar(ui, view_size)
	var bar: Control = ui.get("weapon_bar")
	if bar == null:
		return
	var m: Dictionary = SafeAreaLayout.margins(view_size, safe)
	var clear: = 12.0
	var portrait: = view_size.y > view_size.x or view_size.x < 700.0
	if portrait:
		var fire: Control = ui.get("fire_btn")
		var jump: Control = ui.get("jump_btn")
		if fire:
			clear += maxf(fire.custom_minimum_size.y, fire.size.y) + 8.0
		if jump:
			clear += maxf(jump.custom_minimum_size.y, jump.size.y) + 8.0
	_pad_br(bar, float(m.right) + 12.0, float(m.bottom) + clear)


static func apply_safe_area(ui: Node, view_size: Vector2, safe: Rect2) -> void :
	var m: Dictionary = SafeAreaLayout.margins(view_size, safe)
	compact_weapon_bar(ui, view_size)
	_pad_tr(ui.get("minimap"), m.right + 12.0, m.top + 12.0)
	_pad_br(ui.get("weapon_bar"), m.right + 12.0, m.bottom + 12.0)
	var hud: Control = ui.get("hud")
	if hud:
		hud.position = Vector2(m.left + 12.0, m.top + 12.0)
	var tray: Control = ui.get("field_tray")
	if tray:
		tray.position = Vector2(m.left + 12.0, m.top + 250.0)
	var goal: Control = ui.get("goal_card")
	if goal:
		goal.offset_top = m.top + 12.0
	apply_layout(ui, ui.get("touch_layout") if ui.get("touch_layout") != null else {}, view_size, safe)


static func apply_layout(ui: Node, layout: Dictionary, view_size: Vector2, safe: Rect2) -> void :
	var area: = SafeAreaLayout.inset_rect(view_size, safe)
	var map: = control_map(ui)
	var source: Dictionary = DEFAULT_LAYOUT.duplicate(true)
	if view_size.x > view_size.y:
		var land: = landscape_layout(map, area)
		for k in land:
			source[k] = land[k]
	else:
		var port: = portrait_layout(map, area)
		for k in port:
			source[k] = port[k]
	for k in layout:
		source[k] = layout[k]
	for key in source:
		var ctrl: Control = map.get(key)
		if ctrl == null or key == "joystick":
			continue

		if key == "melee" and ctrl.get_parent() != ui.root:
			continue
		var spec: Dictionary = source[key]
		var nx: = clampf(float(spec.get("x", 0.0)), 0.0, 1.0)
		var ny: = clampf(float(spec.get("y", 0.0)), 0.0, 1.0)

		ctrl.set_anchors_preset(Control.PRESET_TOP_LEFT)
		ctrl.grow_horizontal = Control.GROW_DIRECTION_END
		ctrl.grow_vertical = Control.GROW_DIRECTION_END
		var sz: Vector2 = ctrl.custom_minimum_size
		if sz == Vector2.ZERO:
			sz = ctrl.size
		if sz == Vector2.ZERO:
			sz = Vector2(88, 64)
		var pos: = Vector2(area.position.x + nx * maxf(1.0, area.size.x - sz.x), area.position.y + ny * maxf(1.0, area.size.y - sz.y))
		ctrl.position = pos
		ctrl.offset_left = pos.x
		ctrl.offset_top = pos.y
		ctrl.offset_right = pos.x + sz.x
		ctrl.offset_bottom = pos.y + sz.y


static func live_rects(ui: Node) -> Array:
	var out: Array = []
	var map: = control_map(ui)
	for key in map:
		var c: Control = map[key]
		if c and c.visible:
			out.append({"name": key, "rect": c.get_global_rect() if c.is_inside_tree() else Rect2(c.position, c.custom_minimum_size)})
	return out


static func _make_btn(ui: Node, prop: String, title: String, sig: String, min_size: Vector2) -> Button:
	var existing = ui.get(prop)
	if existing:
		return existing
	var b: Button = ui._button(title, "")
	b.name = title
	b.custom_minimum_size = min_size
	b.focus_mode = Control.FOCUS_NONE
	b.visible = false
	if ui.has_signal(sig):
		b.pressed.connect( func(): ui.emit_signal(sig))
	ui.root.add_child(b)
	ui.set(prop, b)
	return b


static func _icon_button(b: Button, kind: String) -> void :
	if b == null:
		return

	b.icon = TouchIcons.texture(kind, 64)
	b.expand_icon = false
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.add_theme_constant_override("icon_max_width", 30)
	if b.has_meta("title"):
		var title: = b.get_meta("title") as Label
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if title.get_parent() is BoxContainer:
			(title.get_parent() as BoxContainer).alignment = BoxContainer.ALIGNMENT_END


static func _ensure_fire_icon(ui: Node) -> void :
	if ui.get("fire_btn") == null:
		return
	if ui.get("fire_icon"):
		return
	var icon: = TextureRect.new()
	icon.name = "WeaponIcon"
	icon.custom_minimum_size = Vector2(48, 48)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.texture = TouchIcons.texture("pistol", 64)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box: Node = ui.fire_btn.get_child(0) if ui.fire_btn.get_child_count() > 0 else ui.fire_btn
	if box is Container:
		box.add_child(icon)
		box.move_child(icon, 0)
	else:
		ui.fire_btn.add_child(icon)
	ui.fire_icon = icon


static func _pad_tr(ctrl: Control, right: float, top: float) -> void :
	if ctrl == null:
		return
	ctrl.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	ctrl.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ctrl.offset_left = - right
	ctrl.offset_right = - right
	ctrl.offset_top = top


static func _pad_br(ctrl: Control, right: float, bottom: float) -> void :
	if ctrl == null:
		return
	ctrl.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ctrl.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ctrl.grow_vertical = Control.GROW_DIRECTION_BEGIN
	ctrl.offset_left = - right
	ctrl.offset_right = - right
	ctrl.offset_top = - bottom
	ctrl.offset_bottom = - bottom


static func _make_outlook(ui: Node) -> PanelContainer:
	var existing = ui.get("outlook_panel")
	if existing:
		return existing
	var panel: = PanelContainer.new()
	panel.name = "DuskOutlook"
	panel.visible = false
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.offset_left = -200
	panel.offset_right = 200
	panel.offset_top = 58
	var style: = StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.07, 0.08, 0.92)
	style.border_color = Color("e6ad62")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(8)
	panel.add_theme_stylebox_override("panel", style)
	var lab: = Label.new()
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.add_theme_font_size_override("font_size", 14)
	lab.add_theme_color_override("font_color", Color("f1eadc"))
	panel.add_child(lab)
	ui.outlook_label = lab
	ui.root.add_child(panel)
	return panel


static func _build_emote_wheel(ui: Node) -> void :
	if ui.get("emote_wheel"):
		return
	var wheel: = Control.new()
	wheel.name = "EmoteWheelHud"
	wheel.visible = false
	wheel.mouse_filter = Control.MOUSE_FILTER_STOP
	wheel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim: = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect( func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			wheel.visible = false
	)
	wheel.add_child(dim)
	var names: = ["Wave", "Point", "Thumbs up", "Help", "Cheer", "Salute"]
	var radius: = 130.0
	for i in names.size():
		var b: = Button.new()
		b.text = names[i]
		b.custom_minimum_size = Vector2(110, 48)
		var ang: = - PI / 2.0 + TAU * i / names.size()
		b.set_anchors_preset(Control.PRESET_CENTER)
		b.offset_left = cos(ang) * radius - 55
		b.offset_right = b.offset_left + 110
		b.offset_top = sin(ang) * radius - 24
		b.offset_bottom = b.offset_top + 48
		var idx: = i
		b.pressed.connect( func():
			wheel.visible = false
			if ui.has_signal("emote_chosen"):
				ui.emit_signal("emote_chosen", idx)
		)
		wheel.add_child(b)
	ui.root.add_child(wheel)
	ui.emote_wheel = wheel
