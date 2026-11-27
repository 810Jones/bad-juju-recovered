extends SceneTree

const Forest = preload("res://scripts/env/forest_world.gd")


func _init() -> void:
	call_deferred("_go")


func _go() -> void:
	var dir := "/opt/cursor/artifacts/ui-proof"
	DirAccess.make_dir_recursive_absolute(dir)
	var host := SubViewport.new()
	host.own_world_3d = true
	host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.size = Vector2i(1280, 720)
	root.add_child(host)
	var forest := Forest.build(null)
	host.add_child(forest)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.66, 0.58)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.7)
	env.ambient_light_energy = 1.0
	env.fog_enabled = true
	env.fog_light_color = Color(0.62, 0.64, 0.58)
	env.fog_density = 0.012
	var we := WorldEnvironment.new()
	we.environment = env
	forest.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 25, 0)
	sun.light_energy = 1.3
	sun.shadow_enabled = false
	forest.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 58
	cam.far = 220
	cam.current = true
	forest.add_child(cam)
	await _frames(3)
	await _eye(host, cam, Forest.CAMP + Vector3(0, 0, 6), Forest.CAMP + Vector3(0, 0, 40), dir + "/zone_normal.png")
	await _eye(host, cam, Vector3(-330, 0, -80), Vector3(-300, 0, -70), dir + "/zone_overgrown.png")
	await _eye(host, cam, Vector3(-145, 0, -40), Vector3(-175, 0, -30), dir + "/zone_barren.png")
	var trail: PackedVector2Array = Forest._trail
	var a: Vector2 = trail[8]
	var b: Vector2 = trail[18]
	await _eye(host, cam, Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), dir + "/trail_toward_school.png")
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 190
	var c := Forest.REGION.get_center()
	cam.position = Vector3(c.x, 90, c.y)
	cam.rotation_degrees = Vector3(-90, 0, 0)
	host.size = Vector2i(1000, 720)
	await _frames(3)
	_save(host, dir + "/forest_topdown.png")
	forest.queue_free()
	host.queue_free()
	await _ui(dir)
	quit()


func _eye(host: SubViewport, cam: Camera3D, at: Vector3, look: Vector3, path: String) -> void:
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	var y := Forest.height(at.x, at.z) + 1.7
	var ly := Forest.height(look.x, look.z) + 1.4
	cam.position = Vector3(at.x, y, at.z)
	cam.look_at(Vector3(look.x, ly, look.z))
	host.size = Vector2i(1280, 720)
	await _frames(3)
	_save(host, path)


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _save(host: SubViewport, path: String) -> void:
	var img := host.get_texture().get_image()
	print("shot ", path, " ", img.get_width(), "x", img.get_height(), " ", img.save_png(path))


func _ui(dir: String) -> void:
	DisplayServer.window_set_size(Vector2i(412, 915))
	root.size = Vector2i(412, 915)
	root.content_scale_size = Vector2i(412, 915)
	var ui := GameUI.new()
	root.add_child(ui)
	ui.show_screen("loading")
	ui.layout_menu_for(Vector2(412, 915))
	await _frames(2)
	var img := root.get_texture().get_image()
	print("shot loading ", img.get_width(), "x", img.get_height(), " ", img.save_png(dir + "/loading_412x915.png"))
	ui.show_screen("play")
	if ui.watch_hud:
		ui.watch_hud.set_process(false)
		ui.watch_hud.visible = true
		ui.watch_hud._d = {"clock": "2:45 to night", "hp": 100, "stage": "The school", "hint": "", "food": 1, "medicine": 0}
		if ui.watch_hud._clock:
			ui.watch_hud._clock.text = "2:45 to night"
			ui.watch_hud._clock.visible = true
		ui.watch_hud._layout()
	if ui.minimap:
		ui.minimap.visible = true
	await _frames(2)
	img = root.get_texture().get_image()
	print("shot hud ", img.save_png(dir + "/hud_watch_412x915.png"))
