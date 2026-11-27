extends SceneTree
# Renders the two planned-forest pictures. Not part of the game.


func _init() -> void:
	call_deferred("_shots")


func _shots() -> void:
	var packed: PackedScene = load("res://tools/preview/forest_plan.tscn")
	var plan: Node3D = packed.instantiate()
	var host := SubViewport.new()
	host.own_world_3d = true
	host.transparent_bg = false
	host.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	host.handle_input_locally = false
	root.add_child(host)
	host.add_child(plan)
	for i in 2:
		await process_frame
	var dir := "/opt/cursor/artifacts/ui-proof"
	DirAccess.make_dir_recursive_absolute(dir)
	await _grab(host, plan, "top", Vector2i(1600, 1000), dir + "/forest_plan_topdown.png")
	await _grab(host, plan, "ground", Vector2i(1600, 900), dir + "/forest_plan_ground.png")
	quit()


func _grab(host: SubViewport, plan: Node3D, which: String, sz: Vector2i, path: String) -> void:
	host.size = sz
	if which == "top":
		plan.show_top()
	else:
		plan.show_ground()
	for i in 4:
		await process_frame
	var img := host.get_texture().get_image()
	var err := img.save_png(path)
	print("shot ", path, " ", img.get_width(), "x", img.get_height(), " err ", err)
