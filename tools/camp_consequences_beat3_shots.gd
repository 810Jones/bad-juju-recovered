extends SceneTree
# Multi-angle proof screenshots for Beat 3 (Tower Cutscene: silent_thanked vs silent_doubted).

func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var out_dir: = OS.get_environment("BJ_PROOF_DIR")
	if out_dir == "":
		out_dir = "tests/proof"
	DirAccess.make_dir_recursive_absolute(out_dir)

	var sz: = Vector2i(1280, 720)
	DisplayServer.window_set_size(sz)
	get_root().size = sz

	var game: Node = load("res://scenes/main.tscn").instantiate()
	get_root().add_child(game)
	var frames: = 0
	while str(game.get("mode")) == "loading" and frames < 20000:
		await process_frame
		frames += 1

	if game.has_method("_new_run"):
		game._new_run()
	StoryState.give_watch(game.run)
	ForestStory.ensure(game.run).step = "pending"
	if game.has_method("_woods_spawn") and game.get("player"):
		game.player.position = game._woods_spawn()
		game.player.visible = true
	game.mode = "play"
	if game.get("ui"):
		game.ui.show_screen("play")

	ForestStory.attach(game)
	await process_frame
	var fs: ForestStory = game.get_node_or_null("ForestStory") as ForestStory
	if fs == null:
		quit(1)
		return
	if fs.jones:
		fs.jones.visible = true
	for _i in 6:
		await process_frame

	var cam: Camera3D = game.get("camera")
	if cam:
		cam.far = 600.0

	await _shot_cutscene(game, fs, cam, "silent", "thanked", out_dir, "beat3_cutscene_silent_thanked")
	await _shot_cutscene(game, fs, cam, "silent", "doubted", out_dir, "beat3_cutscene_silent_doubted")
	print("beat3_shots: DONE")
	quit(0)


func _snap(cam: Camera3D, game: Node, eye: Vector3, look: Vector3, path: String) -> void:
	game.set_meta("forest_cam", [eye, look])
	for _i in 4:
		if cam:
			cam.global_position = eye
			cam.look_at(look, Vector3.UP)
		await process_frame
	var img: = get_root().get_texture().get_image()
	img.save_png(path)
	print("saved %s" % path)


func _shot_cutscene(game: Node, fs: ForestStory, cam: Camera3D, ask: String, trust: String, out_dir: String, prefix: String) -> void:
	StoryState.set_flag(game.run, "omj_first_ask", ask)
	StoryState.set_flag(game.run, "omj_trust", trust)
	var profile: = fs._apply_camp_consequence(false)
	fs._set_step("cutscene")
	game.set_meta("forest_lock", true)
	for lamp in fs.lights:
		lamp.light_energy = 2.8
	fs._jones_say(str(profile.pilot))
	var tower: = ForestStory.TOWER
	var rep: = ForestStory.REPAIR_AT
	if game.player:
		game.player.position = rep
	await _snap(cam, game, rep + Vector3(9.0, 4.0, 8.0), tower + Vector3(0, 6.0, 0), "%s/%s_wide.png" % [out_dir, prefix])
	await _snap(cam, game, tower + Vector3(-8.5, 1.8, 9.5), tower + Vector3(0, 6.5, 0), "%s/%s_low.png" % [out_dir, prefix])
