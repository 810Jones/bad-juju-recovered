class_name MissionUI
extends Control
# Radio job list. fit_safe shrinks the card on short landscape screens.



signal accept_pressed(index: int)
signal abandon_pressed
signal closed

var ui: GameUI
var panel: PanelContainer
var list: VBoxContainer
var tracker: Label


func fit_safe(sz: Vector2, safe: Rect2) -> void:
	var w: = minf(PortraitFit.story_width(sz), maxf(220.0, sz.x - safe.position.x - (sz.x - safe.end.x) - 32.0))
	if panel:
		panel.custom_minimum_size.x = w
	if tracker:
		tracker.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tracker.offset_left = -w * 0.42
		tracker.offset_right = w * 0.42
		tracker.add_theme_font_size_override("font_size", mini(PortraitFit.story_px(sz), 22))
		tracker.offset_top = maxf(72.0, safe.position.y + 64.0)
	if list:
		for card in list.get_children():
			for lab in card.find_children("*", "Label", true, false):
				(lab as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART


func setup(game_ui: GameUI) -> void :
	ui = game_ui
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	tracker = ui._label("", 15, GameUI.C_ACCENT)
	tracker.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tracker.grow_horizontal = Control.GROW_DIRECTION_BOTH
	tracker.offset_top = 224
	tracker.add_theme_constant_override("outline_size", 6)
	tracker.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	add_child(tracker)
	panel = PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.custom_minimum_size = Vector2(720, 0)
	add_child(panel)
	var v: = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	panel.add_child(v)
	var title: = ui._label("FM radio", 26)
	v.add_child(title)
	v.add_child(ui._label("Jobs come in over the static. The board refreshes each dawn.", 13, GameUI.C_MUTED))
	list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 8)
	v.add_child(list)
	var close: = ui._button("Close", "Esc")
	close.pressed.connect( func(): closed.emit())
	v.add_child(close)
	panel.visible = false


func open(offers: Array, active: Dictionary) -> void :
	for c in list.get_children():
		c.queue_free()
	if not active.is_empty():
		list.add_child(ui._label("Active", 13, GameUI.C_ACCENT))
		list.add_child(_card(active, "Abandon", func(): abandon_pressed.emit(), active.get("status", "")))
	if not offers.is_empty():
		list.add_child(ui._label("On offer", 13, GameUI.C_MUTED))
	for i in offers.size():
		var busy: = not active.is_empty()
		list.add_child(_card(offers[i], "Job active" if busy else "Accept", accept_pressed.emit.bind(i), "", busy))
	if offers.is_empty() and active.is_empty():
		list.add_child(ui._label("Nothing but static. Check back at dawn.", 14))
	panel.visible = true


func set_tracker(text: String) -> void :
	tracker.text = text
	tracker.visible = text != "" and ui.current == "play"


func is_open() -> bool:
	return panel.visible


func close() -> void :
	panel.visible = false


func _card(m: Dictionary, action: String, on_press: Callable, status: String, disabled: = false) -> Control:
	var card: = PanelContainer.new()
	card.add_theme_stylebox_override("panel", ui._box(GameUI.C_BTN, GameUI.C_LINE, 6, 12))
	var h: = HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	card.add_child(h)
	var v: = VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(ui._label(Missions.title(m), 16))
	var d: = ui._label(status if status != "" else Missions.detail(m), 12, GameUI.C_MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(d)
	h.add_child(v)
	var pay: = ui._label(Missions.reward_text(m), 18, GameUI.C_ACCENT)
	pay.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(pay)
	var b: = ui._primary(action) if not disabled else ui._button(action)
	b.custom_minimum_size = Vector2(120, 48)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	if disabled:
		ui._enable(b, false)
	b.pressed.connect(on_press)
	h.add_child(b)
	return card


func layout_tracker(sz: Vector2, safe: Rect2, below: float) -> void :
	if tracker == null:
		return
	var portrait: = sz.y > sz.x or sz.x < 500.0
	tracker.add_theme_font_size_override("font_size", 13 if portrait else 15)
	tracker.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tracker.grow_horizontal = Control.GROW_DIRECTION_BOTH
	if portrait:

		var top: = clampf(below + 22.0, 8.0, sz.y * 0.45 + 22.0)
		tracker.offset_top = top
		tracker.offset_bottom = top
	else:
		tracker.offset_top = 224
		tracker.offset_bottom = 224
