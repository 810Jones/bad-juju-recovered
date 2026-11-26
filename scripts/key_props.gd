class_name KeyProps
extends Object





static func dress(env_world: Node) -> void :
	if env_world == null or not ("key_props" in env_world):
		return
	var props: Variant = env_world.get("key_props")
	if typeof(props) != TYPE_DICTIONARY:
		return
	for id in props:
		var node: Node = props[id]
		if node == null:
			continue
		_restyle(node as Node3D, str(id))


static func card(kind: String) -> Node3D:
	var root: = Node3D.new()
	var hospital: = kind.find("hospital") >= 0 or kind.find("keycard") >= 0 or kind.find("key_card") >= 0
	var body_color: = Color("1e4d8c") if hospital else Color("c45a12")
	var stripe: = Color("f2d24a") if hospital else Color("1a1a1a")
	var title: = "HOSPITAL" if hospital else "GATE PASS"
	var sub: = "KEYCARD" if hospital else "FACTORY"
	var body: = MeshInstance3D.new()
	var box: = BoxMesh.new()
	box.size = Vector3(0.22, 0.004, 0.14)
	body.mesh = box
	var mat: = StandardMaterial3D.new()
	mat.albedo_color = body_color
	mat.roughness = 0.35
	mat.metallic = 0.15
	body.material_override = mat
	root.add_child(body)
	var band: = MeshInstance3D.new()
	var band_box: = BoxMesh.new()
	band_box.size = Vector3(0.22, 0.005, 0.03)
	band.mesh = band_box
	var bm: = StandardMaterial3D.new()
	bm.albedo_color = stripe
	bm.roughness = 0.4
	band.material_override = bm
	band.position = Vector3(0, 0.002, -0.04)
	root.add_child(band)
	var chip: = MeshInstance3D.new()
	var chip_box: = BoxMesh.new()
	chip_box.size = Vector3(0.04, 0.006, 0.03)
	chip.mesh = chip_box
	var cm: = StandardMaterial3D.new()
	cm.albedo_color = Color("d8c36a")
	cm.metallic = 0.8
	cm.roughness = 0.25
	chip.material_override = cm
	chip.position = Vector3(-0.07, 0.003, 0.03)
	root.add_child(chip)
	var label: = Label3D.new()
	label.text = title
	label.font_size = 28
	label.pixel_size = 0.0022
	label.position = Vector3(0.02, 0.006, 0.02)
	label.rotation.x = - PI / 2.0
	label.modulate = Color.WHITE
	label.outline_modulate = Color(0, 0, 0, 0.8)
	label.outline_size = 4
	root.add_child(label)
	var sub_l: = Label3D.new()
	sub_l.text = sub
	sub_l.font_size = 18
	sub_l.pixel_size = 0.0022
	sub_l.position = Vector3(0.02, 0.006, -0.015)
	sub_l.rotation.x = - PI / 2.0
	sub_l.modulate = Color(1, 1, 1, 0.9)
	root.add_child(sub_l)
	return root


static func named_card(title: String, sub: String, body_color: Color, stripe: Color) -> Node3D:
	var root: = Node3D.new()
	var body: = MeshInstance3D.new()
	var box: = BoxMesh.new()
	box.size = Vector3(0.22, 0.004, 0.14)
	body.mesh = box
	var mat: = StandardMaterial3D.new()
	mat.albedo_color = body_color
	mat.roughness = 0.35
	mat.metallic = 0.15
	body.material_override = mat
	root.add_child(body)
	var band: = MeshInstance3D.new()
	var band_box: = BoxMesh.new()
	band_box.size = Vector3(0.22, 0.005, 0.03)
	band.mesh = band_box
	var bm: = StandardMaterial3D.new()
	bm.albedo_color = stripe
	bm.roughness = 0.4
	band.material_override = bm
	band.position = Vector3(0, 0.002, -0.04)
	root.add_child(band)
	var label: = Label3D.new()
	label.text = title
	label.font_size = 28
	label.pixel_size = 0.0022
	label.position = Vector3(0.02, 0.006, 0.02)
	label.rotation.x = - PI / 2.0
	label.modulate = Color.WHITE
	label.outline_modulate = Color(0, 0, 0, 0.8)
	label.outline_size = 4
	root.add_child(label)
	var sub_l: = Label3D.new()
	sub_l.text = sub
	sub_l.font_size = 18
	sub_l.pixel_size = 0.0022
	sub_l.position = Vector3(0.02, 0.006, -0.015)
	sub_l.rotation.x = - PI / 2.0
	sub_l.modulate = Color(1, 1, 1, 0.9)
	root.add_child(sub_l)
	return root


static func _restyle(node: Node3D, kind: String) -> void :
	if node.has_meta("key_props_dressed"):
		return
	node.set_meta("key_props_dressed", true)
	for child in node.get_children():
		if child is MeshInstance3D or child is Label3D:
			(child as Node3D).visible = false
	var model: = card(kind)

	model.position = Vector3(0, 0.02, 0)
	node.add_child(model)
