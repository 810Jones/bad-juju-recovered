extends SceneTree
# Renders the menu, difficulty dialog, loading screen, and HUD at phone sizes.


func _initialize() -> void:
	pass


func _init() -> void:
	call_deferred("_shots")


func _shots() -> void:
	var dir := "res://build-out/ui-proof"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	for sz in [Vector2i(412, 915), Vector2i(915, 412)]:
		_size(sz)
		for i in 3:
			await process_frame
		var ui := GameUI.new()
		get_root().add_child(ui)
		ui.touch_controls = true
		for i in 2:
			await process_frame
		_size(sz)
		ui.show_screen("loading")
		ui.layout_menu_for(Vector2(sz))
		await process_frame
		await process_frame
		_save(dir, "loading", sz)
		ui._title_splash_running = false
		if ui.menu_splash:
			ui.menu_splash.visible = false
		ui.show_screen("menu")
		ui.layout_menu_for(Vector2(sz))
		_show_menu(ui)
		await process_frame
		await process_frame
		_save(dir, "menu", sz)
		ui.show_menu_screen("multiplayer")
		ui.set_coop_status("Joining wss://demo.nsgnetwork.org/ws")
		ui.layout_menu_for(Vector2(sz))
		_show_menu(ui)
		var voice := _voice_over_menu(ui)
		await process_frame
		await process_frame
		_save(dir, "multiplayer", sz)
		if voice:
			voice.queue_free()
		ui.show_screen("difficulty")
		ui.layout_menu_for(Vector2(sz))
		await process_frame
		await process_frame
		_save(dir, "difficulty", sz)
		ui.show_screen("play")
		ui.touch_controls = true
		ui.layout_play()
		if ui.toast_label:
			ui.toast_label.text = "Progress saved"
			ui.toast_label.modulate.a = 1.0
		if ui.fire_btn and ui.fire_btn.has_meta("title"):
			(ui.fire_btn.get_meta("title") as Label).text = "Swing"
		if ui.watch_hud:
			ui.watch_hud.set_data({
				"hp": 100, "max_hp": 100, "hunger": 98, "day": 1, "money": 40,
				"stage": "Find your footing", "clock": "2:45 to night",
				"weapon": "melee", "melee_name": "Bat", "hint": "",
			})
			ui.watch_hud.place_name_under_map(Vector2(sz))
		ui.layout_play()
		await process_frame
		await process_frame
		_save(dir, "hud", sz)
		if sz == Vector2i(412, 915):
			await _settings_tabs(ui, dir, sz)
		ui.queue_free()
		await process_frame
	quit()


func _voice_over_menu(ui: Node) -> Node:
	var sess_scr := GDScript.new()
	sess_scr.source_code = "extends Node\nfunc is_networked():\n\treturn true\n"
	sess_scr.reload()
	var sess := Node.new()
	sess.set_script(sess_scr)
	var voice_scr := GDScript.new()
	voice_scr.source_code = "extends Node\nvar session\n"
	voice_scr.reload()
	var voice := Node.new()
	voice.set_script(voice_scr)
	voice.session = sess
	var panel := VoiceUI.new()
	panel.voice = voice
	ui.add_child(panel)
	return panel


func _settings_tabs(ui: GameUI, dir: String, sz: Vector2i) -> void:
	if ui.toast_label:
		ui.toast_label.text = ""
		ui.toast_label.visible = false
	ui.open_settings("menu")
	ui.render_settings({
		"sfx": 0.8, "music": 0.6, "look_sensitivity": 1.0, "fov": 50.0,
		"look_smoothing": 0.5, "cam_distance": 3.2, "cam_height": 3.4,
		"input_mode": "touch", "quality": "medium", "damage_numbers": true,
		"invert_y": false, "reduced_flash": false, "left_handed": false,
		"resolution_scale": 1.0, "view_distance": 1200.0, "fps_cap": 60.0,
		"shadows": true, "vsync": true, "show_fps": false, "master": 0.9,
		"voice": 0.8, "touch_scale": 1.0, "touch_opacity": 0.85, "aim_assist": false,
		"stick_deadzone": 0.12, "audio_mute": false, "tips": true, "subtitles": true,
		"camera_shake": true, "difficulty": "normal", "voice_ptt": true,
		"mic_volume": 0.8, "mute_self": false, "mute_others": false,
	}, "Not signed in")
	ui.layout_menu_for(Vector2(sz))
	for tab in ["Controls", "Camera", "Graphics", "Audio", "Game", "Voice"]:
		if ui.settings_show_tab.is_valid():
			ui.settings_show_tab.call(tab)
		await process_frame
		await process_frame
		_save(dir, "settings_" + tab.to_lower(), sz)


func _size(sz: Vector2i) -> void:
	DisplayServer.window_set_size(sz)
	var win := get_root()
	win.size = sz
	win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	win.content_scale_size = sz


func _show_menu(ui: GameUI) -> void:
	if ui.menu_panel:
		ui.menu_panel.modulate.a = 1.0
		for c in ui.menu_panel.get_children():
			if c is CanvasItem:
				(c as CanvasItem).modulate.a = 1.0
	if ui.menu_splash:
		ui.menu_splash.visible = false


func _save(dir: String, name: String, sz: Vector2i) -> void:
	var img := get_root().get_texture().get_image()
	var path := "%s/%s_%dx%d.png" % [dir, name, sz.x, sz.y]
	var err := img.save_png(ProjectSettings.globalize_path(path))
	print("shot ", path, " ", img.get_width(), "x", img.get_height(), " err ", err)
