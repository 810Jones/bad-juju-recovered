extends SceneTree
# Cheap before/after of the post-Jones camera snap. No warm on the first snap
# (the hitch); then warm and snap again. BJ_SHOT unused.

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	var game: Node = packed.instantiate()
	get_root().add_child(game)
	var frames := 0
	while str(game.get("mode")) == "loading" and frames < 20000:
		await process_frame
		frames += 1
	if game.has_method("_new_run"):
		game._new_run()
	if game.has_method("_woods_spawn") and game.get("player"):
		game.player.position = game._woods_spawn()
		game.player.visible = true
	game.mode = "play"
	if game.get("ui"):
		game.ui.show_screen("play")
	var p: Vector3 = game.player.position if game.get("player") else Vector3(-250, 0, -70)
	var camp_eye: = p + Vector3(5.2, 1.7, 4.6)
	var camp_look: = p + Vector3(0.6, 1.0, 0.2)
	var cam: Camera3D = game.get("camera")
	# --- before: first reveal of the play orbit, no play-forest warm ---
	if cam:
		cam.global_position = camp_eye
		cam.look_at(camp_look)
	for i in 8:
		await process_frame
	var before: = await _measure_snap(game, cam, p, camp_eye, camp_look)
	print("hitch before warm: avg=%.1f ms worst=%.1f ms" % [before[0], before[1]])
	# --- after: warm, return to the close-up, snap again ---
	if game.has_method("_warm_play_forest"):
		game.remove_meta("play_forest_warmed")
		await game._warm_play_forest()
	if cam:
		cam.global_position = camp_eye
		cam.look_at(camp_look)
	for i in 6:
		await process_frame
	var after: = await _measure_snap(game, cam, p, camp_eye, camp_look)
	print("hitch after warm: avg=%.1f ms worst=%.1f ms" % [after[0], after[1]])
	# After shots from the warmed play view (Jones beside the pit).
	ForestStory.attach(game)
	await process_frame
	var fs: Node = game.get_node_or_null("ForestStory")
	if fs and fs.get("jones"):
		fs.jones.visible = true
	if game.has_method("_frame_camera"):
		game._frame_camera("play")
	if cam and game.get("cam_pos") != null:
		cam.position = game.cam_pos
		cam.look_at(game.cam_look)
	for i in 40:
		await process_frame
	var dest := "/workspace/bj-shots/forest"
	get_root().get_texture().get_image().save_png(dest + "/after_spawn.png")
	if cam:
		cam.far = 600.0
		var t := 0
		while t < 50:
			cam.global_position = p + Vector3(24, 26, 34)
			cam.look_at(p + Vector3(-45, 2, -30))
			await process_frame
			t += 1
	get_root().get_texture().get_image().save_png(dest + "/after_wide.png")
	print("shots saved ", dest)
	quit()

func _measure_snap(game: Node, cam: Camera3D, p: Vector3, camp_eye: Vector3, camp_look: Vector3) -> Array:
	if cam:
		cam.global_position = camp_eye
		cam.look_at(camp_look)
	await process_frame
	if game.has_method("_frame_camera"):
		game._frame_camera("play")
	var start: = Time.get_ticks_usec()
	var worst: = 0
	var n: = 12
	for i in n:
		if cam and game.get("cam_pos") != null:
			# Same snap the story release uses, so the first frame is the heavy one.
			if i == 0:
				cam.position = game.cam_pos
				cam.look_at(game.cam_look)
		var a: = Time.get_ticks_usec()
		await process_frame
		var dt: = Time.get_ticks_usec() - a
		if dt > worst:
			worst = dt
	var avg: = float(Time.get_ticks_usec() - start) / float(n) / 1000.0
	return [avg, float(worst) / 1000.0]
