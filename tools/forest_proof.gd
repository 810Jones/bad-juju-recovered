extends SceneTree
# Boots the game, then shoots the forest spawn at phone sizes.


func _init() -> void:
	call_deferred("_shots")


func _shots() -> void:
	var dir := "res://build-out/ui-proof"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var packed: PackedScene = load("res://scenes/main.tscn")
	var game: Node = packed.instantiate()
	get_root().add_child(game)
	var frames := 0
	while str(game.get("mode")) == "loading" and frames < 20000:
		await process_frame
		frames += 1
	print("forest proof mode ", game.get("mode"), " frames ", frames)
	for sz in [Vector2i(412, 915), Vector2i(915, 412)]:
		DisplayServer.window_set_size(sz)
		var win := get_root()
		win.size = sz
		win.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		win.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		win.content_scale_size = sz
		if game.has_method("_woods_spawn") and game.get("player"):
			game.player.position = game._woods_spawn()
			game.player.visible = true
		game.mode = "play"
		if game.get("ui"):
			game.ui.show_screen("play")
		if game.has_method("_frame_camera"):
			game._frame_camera("play")
		if game.get("camera"):
			game.camera.position = game.cam_pos
			game.camera.look_at(game.cam_target)
		for i in 40:
			await process_frame
		if game.get("player"):
			print("spawn ", game.player.position)
		var img := get_root().get_texture().get_image()
		var path := "%s/forest_%dx%d.png" % [dir, sz.x, sz.y]
		var err := img.save_png(ProjectSettings.globalize_path(path))
		print("shot ", path, " ", img.get_width(), "x", img.get_height(), " err ", err)
	quit()
