extends SceneTree
# Multi-angle proof screenshots for camp consequences across Beat 1 (talk), Beat 2 (generator),
# and Beat 3 (tower cutscene) in a single xvfb Godot run.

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
	print("camp_shots: loaded mode=%s frames=%d" % [str(game.get("mode")), frames])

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
		print("camp_shots: ERROR ForestStory not attached")
		quit(1)
		return
	if fs.jones:
		fs.jones.visible = true

	# Warm a few frames
	for _i in 30:
		await process_frame

	var cam: Camera3D = game.get("camera")
	if cam:
		cam.far = 600.0

	# --- BEAT 1: Agent Jones Camp Talk (who_thanked vs who_doubted, 2 angles each) ---
	await _shot_talk(game, fs, cam, "who", "thanked", out_dir, "beat1_talk_who_thanked")
	await _shot_talk(game, fs, cam, "who", "doubted", out_dir, "beat1_talk_who_doubted")

	# --- BEAT 2: Generator Start (where_thanked vs where_doubted, 2 angles) ---
	await _shot_gen(game, fs, cam, "where", "thanked", out_dir, "beat2_gen_where_thanked")
	await _shot_gen(game, fs, cam, "where", "doubted", out_dir, "beat2_gen_where_doubted")

	# --- BEAT 3: Tower Cutscene (silent_thanked vs silent_doubted, 2 angles each) ---
	await _shot_cutscene(game, fs, cam, "silent", "thanked", out_dir, "beat3_cutscene_silent_thanked")
	await _shot_cutscene(game, fs, cam, "silent", "doubted", out_dir, "beat3_cutscene_silent_doubted")

	print("camp_shots: DONE")
	quit(0)


func _set_flags(game: Node, fs: ForestStory, ask: String, trust: String) -> Dictionary:
	StoryState.set_flag(game.run, "omj_first_ask", ask)
	StoryState.set_flag(game.run, "omj_trust", trust)
	ForestStory.ensure(game.run).camp_bonus_granted = false
	game.run["coins"] = 0
	return fs._apply_camp_consequence(true)


func _snap(cam: Camera3D, game: Node, eye: Vector3, look: Vector3, path: String) -> void:
	game.set_meta("forest_cam", [eye, look])
	for _i in 12:
		if cam:
			cam.global_position = eye
			cam.look_at(look, Vector3.UP)
		await process_frame
	var img: = get_root().get_texture().get_image()
	img.save_png(path)
	print("saved %s (%dx%d)" % [path, img.get_width(), img.get_height()])


func _shot_talk(game: Node, fs: ForestStory, cam: Camera3D, ask: String, trust: String, out_dir: String, prefix: String) -> void:
	var profile: = _set_flags(game, fs, ask, trust)
	fs._set_step("talk")
	game.set_meta("forest_lock", true)
	if fs.fade:
		fs.fade.visible = false
	fs._jones_say("%s: %s" % [str(fs.lines.get("jones_name", "Agent Jones")), str(profile.talk)])
	var camp: = ForestStory.CAMP
	# Angle 1: front camp framing
	await _snap(cam, game, camp + Vector3(5.2, 1.8, 5.2), camp + Vector3(3.8, 1.1, 0.2), "%s/%s_front.png" % [out_dir, prefix])
	# Angle 2: elevated 3/4 view showing Jones, supply crate, fire pit, and generator
	await _snap(cam, game, camp + Vector3(10.5, 5.5, 7.5), camp + Vector3(4.5, 0.8, -1.0), "%s/%s_elevated.png" % [out_dir, prefix])


func _shot_gen(game: Node, fs: ForestStory, cam: Camera3D, ask: String, trust: String, out_dir: String, prefix: String) -> void:
	var profile: = _set_flags(game, fs, ask, trust)
	fs._set_step("radio")
	game.set_meta("forest_lock", true)
	if fs.camp_lamp:
		fs.camp_lamp.light_energy = float(profile.camp_energy) + 1.1
	fs._jones_say("%s: %s" % [str(fs.lines.get("jones_name", "Agent Jones")), str(profile.generator_done)])
	var gen_pos: = ForestStory.CAMP + Vector3(6.2, 0.9, -3.4)
	if game.player:
		game.player.position = ForestStory.CAMP + Vector3(5.0, 0.0, -2.6)
	# Angle 1: front generator view
	await _snap(cam, game, gen_pos + Vector3(3.6, 1.6, 4.2), gen_pos, "%s/%s_front.png" % [out_dir, prefix])
	# Angle 2: side elevated view showing generator + camp + Jones
	await _snap(cam, game, gen_pos + Vector3(-5.5, 4.2, 5.0), gen_pos + Vector3(0.5, 0.4, 0.8), "%s/%s_side.png" % [out_dir, prefix])


func _shot_cutscene(game: Node, fs: ForestStory, cam: Camera3D, ask: String, trust: String, out_dir: String, prefix: String) -> void:
	var profile: = _set_flags(game, fs, ask, trust)
	fs._set_step("cutscene")
	game.set_meta("forest_lock", true)
	for lamp in fs.lights:
		lamp.light_energy = 2.4
	fs._jones_say(str(profile.pilot))
	var tower: = ForestStory.TOWER
	var rep: = ForestStory.REPAIR_AT
	if game.player:
		game.player.position = rep
	# Angle 1: wide cutscene camera
	await _snap(cam, game, rep + Vector3(9.0, 4.0, 8.0), tower + Vector3(0, 6.0, 0), "%s/%s_wide.png" % [out_dir, prefix])
	# Angle 2: low dramatic angle up the tower
	await _snap(cam, game, tower + Vector3(-8.5, 1.6, 9.5), tower + Vector3(0, 6.5, 0), "%s/%s_low.png" % [out_dir, prefix])
