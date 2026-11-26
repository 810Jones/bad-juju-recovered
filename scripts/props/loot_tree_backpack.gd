extends LootMarker

















func is_full(_day: int) -> bool:
	return searched_day < 0


func _ready() -> void :
	theme = "toolbox"
	super._ready()
	_build()
	if glow:
		glow.position = Vector3(0, 0.7, 0.22)


func _build() -> void :
	var body: = Node3D.new()
	body.name = "Body"
	add_child(body)
	var batch: = LootPropKit.Batch.new()
	var canvas: StandardMaterial3D = LootPropKit.mat_canvas()
	var dark: StandardMaterial3D = LootPropKit.mat_dark()
	var rust: StandardMaterial3D = LootPropKit.mat_rusty()



	batch.add_box(Vector3(0.34, 0.44, 0.16), LootPropKit.xf(Vector3(0, 0.24, 0.08)), canvas)
	batch.add_box(Vector3(0.3, 0.36, 0.04), LootPropKit.xf(Vector3(0, 0.22, 0.17)), canvas)

	batch.add_box(Vector3(0.36, 0.04, 0.22), LootPropKit.xf(Vector3(0, 0.47, 0.1), Vector3(0.35, 0, 0)), canvas)

	batch.add_box(Vector3(0.22, 0.16, 0.05), LootPropKit.xf(Vector3(0, 0.16, 0.2)), canvas)
	batch.add_box(Vector3(0.03, 0.34, 0.02), LootPropKit.xf(Vector3(-0.07, 0.24, 0.19)), dark)
	batch.add_box(Vector3(0.03, 0.34, 0.02), LootPropKit.xf(Vector3(0.07, 0.24, 0.19)), dark)

	batch.add_box(Vector3(0.08, 0.16, 0.12), LootPropKit.xf(Vector3(-0.2, 0.16, 0.08)), canvas)
	batch.add_box(Vector3(0.08, 0.16, 0.12), LootPropKit.xf(Vector3(0.2, 0.16, 0.08)), canvas)

	batch.add_cyl(0.07, 0.36, LootPropKit.xf(Vector3(0, 0.52, 0.08), Vector3(0, 0, PI * 0.5)), canvas, 10)
	batch.add_cyl(0.075, 0.02, LootPropKit.xf(Vector3(-0.17, 0.52, 0.08), Vector3(0, 0, PI * 0.5)), dark, 8)
	batch.add_cyl(0.075, 0.02, LootPropKit.xf(Vector3(0.17, 0.52, 0.08), Vector3(0, 0, PI * 0.5)), dark, 8)

	batch.add_box(Vector3(0.05, 0.42, 0.03), LootPropKit.xf(Vector3(-0.09, 0.22, -0.01), Vector3(0.15, 0, 0)), dark)
	batch.add_box(Vector3(0.05, 0.42, 0.03), LootPropKit.xf(Vector3(0.09, 0.22, -0.01), Vector3(0.15, 0, 0)), dark)

	batch.add_box(Vector3(0.04, 0.03, 0.03), LootPropKit.xf(Vector3(-0.07, 0.4, 0.2)), rust)
	batch.add_box(Vector3(0.04, 0.03, 0.03), LootPropKit.xf(Vector3(0.07, 0.4, 0.2)), rust)
	batch.add_box(Vector3(0.16, 0.02, 0.02), LootPropKit.xf(Vector3(0, 0.24, 0.22)), rust)

	batch.commit(body)

	body.rotation = Vector3(-0.32, 0, 0)
	body.position = Vector3(0, 0.03, 0.05)

	LootPropKit.add_body(body, [
		[Vector3(0.42, 0.56, 0.28), LootPropKit.xf(Vector3(0, 0.26, 0.08))], 
	])
