extends RefCounted


static func build(world: Node3D) -> void :
	var wood: = StandardMaterial3D.new()
	wood.albedo_color = Color("51473d")
	wood.roughness = 1
	var paint: = StandardMaterial3D.new()
	paint.albedo_color = Color("31464b")
	paint.roughness = 1
	for at in [Vector3(-124, 0, -6), Vector3(-6, 0, -6), Vector3(124, 0, 6)]:
		var post: = Node3D.new()
		post.position = at
		world.add_child(post)
		for spec in [[Vector3(0.18, 3.6, 0.18), Vector3(0, 1.8, 0), wood], 
				[Vector3(3.4, 0.55, 0.15), Vector3(0, 3.2, 0), paint], 
				[Vector3(3.4, 0.55, 0.15), Vector3(0, 2.55, 0), paint]]:
			var mesh: = MeshInstance3D.new()
			var box: = BoxMesh.new()
			box.size = spec[0]
			mesh.mesh = box
			mesh.position = spec[1]
			mesh.material_override = spec[2]
			post.add_child(mesh)
		for i in 2:
			var label: = Label3D.new()
			label.text = "← Shelter" if i == 0 else "Store →"
			label.font_size = 48
			label.pixel_size = 0.009
			label.modulate = Color("edd7a8")
			label.position = Vector3(0, 3.2 - 0.65 * i, 0.1)
			post.add_child(label)
