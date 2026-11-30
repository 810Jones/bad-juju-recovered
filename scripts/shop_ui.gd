class_name ShopUI
extends Control
# Gun store panel. fit_safe keeps it inside the phone's safe area.




signal enter_pressed
signal leave_pressed
signal buy_pressed(id: String)
signal item_selected(id: String)
signal job_answered(accepted: bool)
signal craft_pressed(id: String)

var ui: GameUI
var profile: Profile
var run: Dictionary
var category: = "Handguns"
var selected: = ""
var locked_category: = ""
var show_craft: = false
var title_label: Label
var leave_btn: Button
var craft_box: VBoxContainer

var prompt: Button
var panel: PanelContainer
var cash_label: Label
var cat_box: VBoxContainer
var list_box: VBoxContainer
var name_label: Label
var desc_label: Label
var stats_label: Label
var price_label: Label
var buy_btn: Button
var job_panel: PanelContainer
var job_row: HBoxContainer


func setup(game_ui: GameUI) -> void :
	ui = game_ui
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_prompt()
	_build_panel()
	_build_job_panel()
	panel.visible = false
	job_panel.visible = false


func set_prompt(on: bool, text: = "Enter store") -> void :
	prompt.visible = on and not panel.visible
	if on:
		(prompt.get_meta("title") as Label).text = text


func open(p: Profile, r: Dictionary) -> void :
	profile = p
	run = r
	prompt.visible = false
	panel.visible = true
	_apply_tab_lock()
	if locked_category != "":
		category = locked_category
	_select_category(category)


func close() -> void :
	panel.visible = false
	job_panel.visible = false



func show_job(on: bool) -> void :
	job_panel.visible = on


func _build_job_panel() -> void :
	job_panel = PanelContainer.new()
	job_panel.add_theme_stylebox_override("panel", ui._box(Color(0.08, 0.07, 0.06, 0.9), GameUI.C_LINE, 8, 12))
	job_panel.anchor_left = 1
	job_panel.anchor_right = 1
	job_panel.anchor_top = 1
	job_panel.anchor_bottom = 1
	job_panel.offset_left = -340
	job_panel.offset_right = -16
	job_panel.offset_top = -80
	job_panel.offset_bottom = -16
	job_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(job_panel)
	var v: = VBoxContainer.new()
	job_panel.add_child(v)
	job_row = HBoxContainer.new()
	job_row.add_theme_constant_override("separation", 8)
	var take: = ui._primary("Take the job")
	take.custom_minimum_size = Vector2(170, 42)
	take.pressed.connect( func(): job_answered.emit(true))
	job_row.add_child(take)
	var later: = ui._button("Not now")
	later.custom_minimum_size = Vector2(130, 42)
	later.pressed.connect( func(): job_answered.emit(false))
	job_row.add_child(later)
	v.add_child(job_row)


func refresh() -> void :
	cash_label.text = GameUI.Progression.money(profile.coins)
	for c in list_box.get_children():
		c.queue_free()
	var ids: = ShopStock.ids_in(category, run)
	if ids.is_empty():
		var empty_text: String = {"Upgrades": "Buy a gun to unlock upgrades.", "Sell": "Nothing to sell. Bring back valuables you find."}.get(category, "Nothing here.")
		list_box.add_child(ui._label(empty_text, 13, GameUI.C_MUTED))
	for id in ids:
		var reason: = ShopStock.why_not(profile, run, id)
		var b: = ui._button(ShopStock.item(id).name, _row_sub(id, reason))
		b.custom_minimum_size.y = 50
		b.toggle_mode = true
		b.button_pressed = id == selected
		if reason == "Not enough cash":
			ui._sub(b).add_theme_color_override("font_color", Color("d9534a"))
		b.pressed.connect(_select_item.bind(id))
		list_box.add_child(b)
	if selected == "" or not ids.has(selected):
		selected = ids[0] if not ids.is_empty() else ""
		if selected != "":
			item_selected.emit(selected)
	_render_detail()


func _row_sub(id: String, reason: String) -> String:
	if reason in ["Owned", "Maxed", "Armor is full"]:
		return reason
	var it: = ShopStock.item(id)
	var extra: = ""
	match it.kind:
		"sell":
			extra = " · have %d" % int(run.items.get(it.item, 0))
		"ammo":
			extra = " · have %d" % _ammo_have(it.ammo)
		"throwable":
			extra = " · have %d" % int(run.get(id + "s", 0))
		"upgrade":
			extra = " · tier %d/%d" % [ShopStock.upgrade_tier(run, it.gun, it.stat), ShopStock.UPGRADES[it.stat].max]
	return "$%d%s" % [ShopStock.price(run, id), extra]


func _ammo_have(ammo_type: String) -> int:

	if ammo_type == "pistol":
		return int(run.get("ammo_reserve", 0))
	return int(run.ammo.get(ammo_type, 0))


func _render_detail() -> void :
	var has: = selected != ""
	buy_btn.visible = has
	if not has:
		name_label.text = ""
		desc_label.text = ""
		stats_label.text = ""
		price_label.text = ""
		return
	var it: = ShopStock.item(selected)
	name_label.text = it.name
	desc_label.text = it.desc
	stats_label.text = _stats_text(it)
	var reason: = ShopStock.why_not(profile, run, selected)
	price_label.text = "$%d" % ShopStock.price(run, selected)
	price_label.add_theme_color_override("font_color", Color("d9534a") if reason == "Not enough cash" else GameUI.C_TEXT)
	(buy_btn.get_meta("title") as Label).text = reason if reason != "" else {"upgrade": "Upgrade", "sell": "Sell"}.get(it.kind, "Buy")

	ui._set_primary(buy_btn, reason == "")
	ui._enable(buy_btn, reason == "")
	buy_btn.modulate.a = 1.0 if reason == "" else 0.85


func _stats_text(it: Dictionary) -> String:
	var gun: = ""
	if it.kind == "gun":
		gun = selected
	elif it.kind == "upgrade":
		gun = it.gun
	if gun == "":
		return ""
	var g: Dictionary = ShopStock.GUNS[gun]
	var dmg: = ShopStock.gun_stat(run, gun, "dmg")
	var dmg_text: = ("%.1f × %d" % [dmg, g.pellets]) if g.pellets > 1 else "%.1f" % dmg
	return "Damage %s   Fire rate %.1f/s   Mag %d   Reload %.1fs" % [
		dmg_text, 1.0 / g.cd, int(ShopStock.gun_stat(run, gun, "clip")), ShopStock.gun_stat(run, gun, "reload")]


static func allows_tab(locked: String, requested: String) -> bool:
	return locked == "" or requested == locked


func _select_category(c: String) -> void :
	if not allows_tab(locked_category, c):
		_apply_tab_lock()
		return
	category = c
	selected = ""
	for b in cat_box.get_children():
		(b as Button).button_pressed = b.get_meta("category") == c
	refresh()


func _apply_tab_lock() -> void :
	if title_label:
		title_label.text = "Workbench" if locked_category == WorkbenchStation.OPEN_CATEGORY else "Gun store"
	if leave_btn:
		var leave_text: = "Leave bench" if locked_category != "" else "Leave store"
		if leave_btn.has_meta("title") and leave_btn.get_meta("title") is Label:
			(leave_btn.get_meta("title") as Label).text = leave_text
		else:
			leave_btn.text = leave_text
	if cat_box:
		for b in cat_box.get_children():
			var cat: = str(b.get_meta("category", ""))
			b.visible = allows_tab(locked_category, cat)
			(b as Button).disabled = not allows_tab(locked_category, cat)
	if craft_box:
		craft_box.visible = show_craft and locked_category == WorkbenchStation.OPEN_CATEGORY
		_refresh_craft()


func _select_item(id: String) -> void :
	selected = id
	item_selected.emit(id)
	refresh()


func fit_safe(sz: Vector2, safe: Rect2) -> void:
	if panel == null:
		return
	var left: = maxf(12.0, safe.position.x + 8.0)
	var top: = maxf(12.0, safe.position.y + 8.0)
	var bottom: = maxf(12.0, sz.y - safe.end.y + 8.0)
	var right: = maxf(12.0, sz.x - safe.end.x + 8.0)
	panel.offset_left = left
	panel.offset_top = top
	panel.offset_bottom = -bottom
	panel.offset_right = left + minf(600.0, maxf(240.0, sz.x - left - right))
	if prompt:
		prompt.offset_bottom = -maxf(72.0, bottom + 48.0)
		prompt.offset_top = prompt.offset_bottom


func _build_prompt() -> void :
	prompt = ui._primary("Enter store")
	ui._sub(prompt).text = "E"
	ui._sub(prompt).visible = true
	ui._sub(prompt).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	prompt.grow_vertical = Control.GROW_DIRECTION_BEGIN
	prompt.offset_top = -170
	prompt.offset_bottom = -170
	prompt.custom_minimum_size = Vector2(200, 54)
	prompt.visible = false
	prompt.pressed.connect( func(): enter_pressed.emit())
	add_child(prompt)


func _build_panel() -> void :
	panel = PanelContainer.new()
	panel.anchor_top = 0
	panel.anchor_bottom = 1
	panel.offset_left = 16
	panel.offset_top = 16
	panel.offset_bottom = -16
	panel.offset_right = 16 + 600
	add_child(panel)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)

	var top: = HBoxContainer.new()
	var title: = ui._label("Gun store", 26)
	title_label = title
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	cash_label = ui._label("Cash: 0", 18, GameUI.C_ACCENT)
	top.add_child(cash_label)
	v.add_child(top)

	var body: = HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	v.add_child(body)

	cat_box = VBoxContainer.new()
	cat_box.custom_minimum_size.x = 132
	cat_box.add_theme_constant_override("separation", 4)
	for c in ShopStock.categories():
		var b: = ui._button(c)
		b.custom_minimum_size.y = 44
		b.toggle_mode = true
		b.set_meta("category", c)
		b.pressed.connect(_select_category.bind(c))
		cat_box.add_child(b)
	body.add_child(cat_box)

	var right: = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	body.add_child(right)
	var scroll: = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_box = VBoxContainer.new()
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_box.add_theme_constant_override("separation", 6)
	scroll.add_child(list_box)
	right.add_child(scroll)

	var detail: = PanelContainer.new()
	detail.add_theme_stylebox_override("panel", ui._box(GameUI.C_BTN, GameUI.C_LINE, 6, 12))
	var dv: = VBoxContainer.new()
	dv.add_theme_constant_override("separation", 4)
	detail.add_child(dv)
	var name_row: = HBoxContainer.new()
	name_label = ui._label("", 18)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_row.add_child(name_label)
	price_label = ui._label("", 18)
	name_row.add_child(price_label)
	dv.add_child(name_row)
	desc_label = ui._label("", 13, GameUI.C_MUTED)
	desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(desc_label)
	stats_label = ui._label("", 12, GameUI.C_TEXT)
	stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(stats_label)
	buy_btn = ui._primary("Buy")
	buy_btn.custom_minimum_size.y = 48
	buy_btn.pressed.connect( func():
		if selected != "":
			buy_pressed.emit(selected))
	dv.add_child(buy_btn)
	right.add_child(detail)

	craft_box = VBoxContainer.new()
	craft_box.add_theme_constant_override("separation", 4)
	craft_box.visible = false
	v.add_child(craft_box)

	var leave: = ui._button("Leave store", "Esc")
	leave_btn = leave
	leave.custom_minimum_size.y = 58
	leave.pressed.connect( func(): leave_pressed.emit())
	v.add_child(leave)

func _refresh_craft() -> void :
	if craft_box == null:
		return
	for c in craft_box.get_children():
		c.queue_free()
	if not show_craft:
		return
	craft_box.add_child(ui._label("Craft", 16, GameUI.C_ACCENT))
	for output in Crafting.OUTPUTS:
		var rec: Dictionary = Crafting.recipe(output)
		var reason: = Crafting.why_not(run, output) if run else "No run"
		var label: = "%s" % rec.get("name", output)
		var b: = ui._button(label, reason if reason != "" else "Craft at the bench")
		b.custom_minimum_size.y = 40
		b.disabled = reason != ""
		var out_id: = str(output)
		b.pressed.connect( func(): craft_pressed.emit(out_id))
		craft_box.add_child(b)
