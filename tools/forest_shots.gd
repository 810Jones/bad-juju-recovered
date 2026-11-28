extends SceneTree
# Boots the game into the forest and saves two shots: the spawn view and a wide view over the forest.
# Output prefix comes from the BJ_SHOT env var (absolute path without suffix).

func _init() -> void:
	call_deferred("_shots")

func _shots() -> void:
	var prefix := OS.get_environment("BJ_SHOT")
	var game: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	get_root().add_child(game)
	var frames := 0
	while str(game.get("mode")) == "loading" and frames < 20000:
		await process_frame
		frames += 1
	print("mode ", game.get("mode"), " frames ", frames)
	var sz := Vector2i(1280, 720)
	DisplayServer.window_set_size(sz)
	get_root().size = sz
	if OS.get_environment("BJ_STORY") != "" and game.has_method("_new_run"):
		game._new_run()
	if game.has_method("_woods_spawn") and game.get("player"):
		game.player.position = game._woods_spawn()
		game.player.visible = true
	game.mode = "play"
	if game.get("ui"):
		game.ui.show_screen("play")
	if game.has_method("_frame_camera"):
		game._frame_camera("play")
	var cam: Camera3D = game.get("camera")
	if cam:
		cam.position = game.cam_pos
		cam.look_at(game.cam_target)
	if OS.get_environment("BJ_STORY") != "":
		ForestStory.attach(game)
		await process_frame
		var fs: Node = game.get_node_or_null("ForestStory")
		if fs and fs.get("jones"):
			fs.jones.visible = true
			print("jones ", fs.jones.position)
	var dn: Node = game.get("world").get_node_or_null("DeepForest") if game.get("world") else null
	if dn:
		print("forest meta trees=", dn.get_meta("tree_count", -1), " ph_trees=", dn.get_meta("ph_trees", -1), " ring=", dn.get_meta("ph_ring", -1), " cover=", dn.get_meta("ph_cover", {}))
	for i in 60:
		await process_frame
	print("spawn ", game.player.position if game.get("player") else null)
	get_root().get_texture().get_image().save_png(prefix + "_spawn.png")
	if cam:
		var c: Vector3 = game.player.position if game.get("player") else Vector3(-250, 0, -70)
		cam.far = 600.0
		cam.global_position = c + Vector3(24, 26, 34)
		cam.look_at(c + Vector3(-45, 2, -30))
		set_meta("wide", true)
		var t := 0
		while t < 80:
			cam.global_position = c + Vector3(24, 26, 34)
			cam.look_at(c + Vector3(-45, 2, -30))
			await process_frame
			t += 1
	get_root().get_texture().get_image().save_png(prefix + "_wide.png")
	print("shots saved ", prefix)
	quit()
