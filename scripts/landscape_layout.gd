extends RefCounted
# Short landscape menus stay on screen. A top-anchored panel is left to PortraitFit.







const SHORT_H: = 520.0
const TAP_H: = 44.0
const GAP: = 6.0
const MENU_GAP_SHORT: = 4.0
const MENU_GAP: = 26.0
const MENU_SEP_SHORT: = 2
const MENU_SEP: = 4
const MENU_HEADING_SHORT: = 52
const MENU_TOP: = 8.0


static func is_short(sz: Vector2) -> bool:
	return sz.x > sz.y and sz.y < SHORT_H




static func fit_menu(ui: Node, sz: Vector2) -> void :
	var panel: Control = ui.get("menu_panel")
	if panel == null:
		return
	var short: = is_short(sz)
	panel.add_theme_constant_override("separation", MENU_SEP_SHORT if short else MENU_SEP)
	var hint: Control = ui.get("menu_hint")
	if hint and hint.get_parent() == panel:
		var i: = hint.get_index() + 1
		if i < panel.get_child_count():
			var gap: Control = panel.get_child(i)
			if not (gap is Label or gap is Button or gap is Container):
				gap.custom_minimum_size.y = MENU_GAP_SHORT if short else MENU_GAP
	var heading: Label = ui.get("menu_heading")
	if heading and short:
		heading.add_theme_font_size_override("font_size", MENU_HEADING_SHORT)
	if not short and panel.has_meta("lp2_off"):
		var off: Vector2 = panel.get_meta("lp2_off")
		panel.remove_meta("lp2_off")
		panel.offset_top = off.x
		panel.offset_bottom = off.y
	if not short and panel.has_meta("lp2_grow"):
		panel.grow_vertical = panel.get_meta("lp2_grow")
		panel.remove_meta("lp2_grow")
	if short:

		if not panel.has_meta("lp2_grow"):
			panel.set_meta("lp2_grow", panel.grow_vertical)
		panel.grow_vertical = Control.GROW_DIRECTION_END
		_clamp_menu(panel, sz)
		_clamp_if_current.bind(ui, panel, sz).call_deferred()
		if not panel.has_meta("lp2_watch"):
			panel.set_meta("lp2_watch", true)
			panel.minimum_size_changed.connect(_on_menu_changed.bind(ui, panel))


static func _on_menu_changed(ui: Node, panel: Control) -> void :
	if not is_instance_valid(ui) or not is_instance_valid(panel):
		return
	var sz = ui.get("_menu_layout_size")
	if sz is Vector2 and is_short(sz):
		_clamp_if_current.bind(ui, panel, sz).call_deferred()


static func _clamp_if_current(ui: Node, panel: Control, sz: Vector2) -> void :
	if is_instance_valid(ui) and ui.get("_menu_layout_size") == sz:
		_clamp_menu(panel, sz)



static func _clamp_menu(panel: Control, sz: Vector2) -> void :
	if not is_instance_valid(panel) or not is_short(sz):
		return
	if panel.anchor_top < 0.4:
		return
	if not panel.has_meta("lp2_off"):
		panel.set_meta("lp2_off", Vector2(panel.offset_top, panel.offset_bottom))
	var h: = panel.get_combined_minimum_size().y
	var top: = maxf( - h * 0.5, MENU_TOP - sz.y * 0.5)
	panel.offset_top = top
	panel.offset_bottom = top + h




static func _keep(c: Control, key: String, value) -> void :
	if not c.has_meta(key):
		c.set_meta(key, value)


static func _restore_size(c: Control) -> void :
	if c and c.has_meta("lp2_min"):
		c.custom_minimum_size = c.get_meta("lp2_min")
		c.remove_meta("lp2_min")


static func _place(c: Control, pos: Vector2, size: Vector2) -> void :
	_keep(c, "lp2_min", c.custom_minimum_size)
	c.custom_minimum_size = size
	c.set_anchors_preset(Control.PRESET_TOP_LEFT)
	c.position = pos
	c.offset_left = pos.x
	c.offset_top = pos.y
	c.offset_right = pos.x + size.x
	c.offset_bottom = pos.y + size.y
	c.size = size


static func _story_btn(ui: Node) -> Button:
	var host: = ui.get_parent()
	var sd = host.get_node_or_null("StoryDirector") if host else null
	if sd == null:
		return null
	var b = sd.get("_debug_btn")
	return b as Button


static func _tray_row(tray: Control) -> HBoxContainer:
	return tray.get_node_or_null("LP2Row") as HBoxContainer if tray else null



static func _row_right(ui: Node, sz: Vector2, left: float, y: float, h: float) -> float:
	var right: = sz.x - 12.0
	for key in ["sprint_btn", "crouch_btn", "jump_btn", "emote_btn", "fire_btn", "interact_btn", "weapon_bar", "melee_btn", "settings_btn"]:
		var c = ui.get(key)
		if not (c is Control) or not (c as Control).is_visible_in_tree():
			continue
		var r: Rect2 = (c as Control).get_global_rect()
		if r.position.x > left and r.position.y < y + h and r.end.y > y:
			right = minf(right, r.position.x - GAP)

	var root: Node = ui.get("root")
	if root:
		for c in root.get_children():
			if c.has_method("set_prompt") and c.get("prompt") is Button:
				var pr: Rect2 = (c.get("prompt") as Button).get_global_rect()
				if pr.size.x > 1.0 and pr.position.x > left and pr.position.y < y + h and pr.end.y > y:
					right = minf(right, pr.position.x - GAP)
	return right




static func _watch_card(ui: Node, hud: Control) -> void :
	if hud == null or hud.has_meta("lp2_watch"):
		return
	hud.set_meta("lp2_watch", true)
	hud.minimum_size_changed.connect(_on_card_changed.bind(ui))


static func _on_card_changed(ui: Node) -> void :
	if not is_instance_valid(ui) or ui.has_meta("lp2_queued"):
		return
	ui.set_meta("lp2_queued", true)
	_refit.bind(ui).call_deferred()


static func _refit(ui: Node) -> void :
	if not is_instance_valid(ui):
		return
	ui.remove_meta("lp2_queued")
	if not ui.is_inside_tree():
		return
	var sz: Vector2 = ui.get("_menu_layout_size")
	if sz.x <= 1.0 and ui.is_inside_tree():
		sz = ui.get_viewport().get_visible_rect().size
	if not is_short(sz) or str(ui.get("current")) != "play":
		return
	var safe: Rect2 = ui.get("_menu_layout_safe")
	if safe.size.x <= 1.0 or safe.end.x > sz.x + 1.0 or safe.end.y > sz.y + 1.0:
		safe = Rect2(Vector2.ZERO, sz)
	fit_hud(ui, sz, safe, false)


static func fit_hud(ui: Node, sz: Vector2, safe: Rect2, settle: = true) -> void :
	var tray: Control = ui.get("field_tray")
	var story: = _story_btn(ui)
	var row_btns: Array = [ui.get("eat_btn"), ui.get("medicine_btn"), ui.get("bag_btn")]
	var pads: Array = [ui.get("craft_btn"), ui.get("ping_btn"), ui.get("chat_btn"), ui.get("stakes_btn")]
	if not is_short(sz):

		var row: = _tray_row(tray)
		if row:
			var at: = row.get_index()
			for c in row.get_children():
				row.remove_child(c)
				tray.add_child(c)
				tray.move_child(c, at)
				at += 1
				_restore_size(c as Control)
			tray.remove_child(row)
			row.queue_free()
		if tray and tray.has_meta("lp2_pos"):
			tray.position = tray.get_meta("lp2_pos")
			tray.remove_meta("lp2_pos")
			tray.reset_size()


		for b in row_btns:
			if b and b.has_meta("lp2_min"):
				if b == ui.get("bag_btn"):
					b.custom_minimum_size.y = (b.get_meta("lp2_min") as Vector2).y
				b.remove_meta("lp2_min")
		for p in pads:
			if p and p.has_meta("lp2_min"):
				p.custom_minimum_size.x = (p.get_meta("lp2_min") as Vector2).x
				p.remove_meta("lp2_min")
		if story and story.has_meta("lp2_pos"):
			story.position = story.get_meta("lp2_pos")
			story.remove_meta("lp2_pos")
			_restore_size(story)
			story.reset_size()
		return
	var area: = SafeAreaLayout.inset_rect(sz, safe)
	var left: = area.position.x + 12.0
	var touch: = bool(ui.get("touch_controls"))


	for b in row_btns:
		if b:
			_keep(b, "lp2_min", b.custom_minimum_size)
			b.custom_minimum_size.y = TAP_H
	var fund: Control = ui.get("fund_label")
	if fund:
		fund.visible = false
	var hud: Control = ui.get("hud")
	_watch_card(ui, hud)
	var y: = area.position.y + 12.0
	if hud and hud.visible:
		y = hud.position.y + hud.get_combined_minimum_size().y

		var eat: Control = ui.get("eat_btn")
		var tray_row: Control = eat.get_parent() as Control if eat else null
		if tray_row and tray_row.is_visible_in_tree() and tray_row.size.y > 1.0:
			var sb: StyleBox = hud.get_theme_stylebox("panel")
			y = maxf(y, tray_row.get_global_rect().end.y + (sb.get_margin(SIDE_BOTTOM) if sb else 0.0))
	y += GAP
	if settle:
		_on_card_changed(ui)
	if touch:

		var vis: Array = pads.filter( func(p): return p != null and p.visible)
		if not vis.is_empty():
			var right: = _row_right(ui, sz, left, y, TAP_H)
			var w: = floorf(minf(110.0, (right - left - float(vis.size() - 1) * GAP) / float(vis.size())))
			var x: = left
			for p in vis:
				_place(p, Vector2(x, y), Vector2(w, TAP_H))
				x += w + GAP
			y += TAP_H + GAP

	var items: Array = []
	if tray:
		var row: = _tray_row(tray)
		if row == null:
			row = HBoxContainer.new()
			row.name = "LP2Row"
			row.add_theme_constant_override("separation", int(GAP))
			var kids: Array = tray.get_children()
			tray.add_child(row)
			tray.move_child(row, 0)
			for c in kids:
				if c is Button:
					tray.remove_child(c)
					row.add_child(c)
		for c in row.get_children():
			if (c as Control).visible:
				items.append(c)
	var n: = items.size() + (1 if story and story.visible else 0)
	if n == 0:
		return
	var right2: = _row_right(ui, sz, left, y, TAP_H)
	var w2: = floorf(minf(150.0, (right2 - left - float(n - 1) * GAP) / float(n)))
	if tray and tray.visible:
		if not tray.has_meta("lp2_pos"):
			tray.set_meta("lp2_pos", tray.position)
		for c in items:
			_keep(c, "lp2_min", (c as Control).custom_minimum_size)
			(c as Control).custom_minimum_size = Vector2(w2, TAP_H)
		tray.custom_minimum_size.x = 0.0
		tray.position = Vector2(left, y)
		tray.reset_size()
	if story and story.visible:
		if not story.has_meta("lp2_pos"):
			story.set_meta("lp2_pos", story.position)
		_place(story, Vector2(left + float(items.size()) * (w2 + GAP), y), Vector2(w2, TAP_H))
