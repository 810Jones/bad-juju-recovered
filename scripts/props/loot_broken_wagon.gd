extends LootMarker












const EXTRAS: = ["ammo", "medicine", "scrap"]

@export var loot_seed: = 0


func is_full(_day: int) -> bool:
	return searched_day < 0


func _ready() -> void :
	theme = "toolbox"
	super._ready()
	_build()
	if glow:
		glow.position.y = 1.3


func effective_loot_seed() -> int:
	if loot_seed != 0:
		return loot_seed
	var p: Vector3 = global_position if is_inside_tree() else position
	return int(hash(LootTable.key(p)))



func roll_prop_contents() -> Array:
	var rng: = RandomNumberGenerator.new()
	rng.seed = effective_loot_seed()
	var extra: String = EXTRAS[rng.randi() % EXTRAS.size()]
	var extra_amount: = 8 if extra == "ammo" else 1
	return [
		LootTable.find("fuel", 2, "common"), 
		LootTable.find(extra, extra_amount, "common"), 
	]


func _build() -> void :
	var body: = Node3D.new()
	body.name = "Body"
	add_child(body)
	var batch: = LootPropKit.Batch.new()
	var wood: StandardMaterial3D = LootPropKit.mat_wood()
	var rust: StandardMaterial3D = LootPropKit.mat_rusty()
	var jerry: StandardMaterial3D = LootPropKit.mat_jerry()
	var extra_id: = _preview_extra()


	batch.add_box(Vector3(1.2, 0.08, 2.15), LootPropKit.xf(Vector3(0, 0.72, 0)), wood)

	for i in 6:
		var z: = -0.95 + i * 0.38
		if i == 2:
			continue
		var rot: = Vector3(0, 0, 0.05 if i % 2 == 0 else -0.04)
		batch.add_box(Vector3(0.05, 0.85, 0.14), LootPropKit.xf(Vector3(-0.58, 1.15, z), rot), wood)
	batch.add_box(Vector3(0.05, 0.08, 2.05), LootPropKit.xf(Vector3(-0.58, 1.55, 0)), wood)

	for i in 5:
		var z: = -0.85 + i * 0.4
		var rot: = Vector3(0, 0, 0.85 + i * 0.05)
		batch.add_box(Vector3(0.05, 0.8, 0.14), LootPropKit.xf(Vector3(0.7, 0.95, z), rot), wood)
	batch.add_box(Vector3(0.05, 0.08, 1.4), LootPropKit.xf(Vector3(1.05, 0.55, 0.1), Vector3(0, 0.1, 1.1)), wood)

	batch.add_box(Vector3(1.2, 0.7, 0.05), LootPropKit.xf(Vector3(0, 1.1, 1.05)), wood)
	batch.add_box(Vector3(1.15, 0.55, 0.05), LootPropKit.xf(Vector3(0.1, 0.85, -1.1), Vector3(-0.7, 0.1, 0)), wood)

	batch.add_box(Vector3(0.1, 0.1, 2.0), LootPropKit.xf(Vector3(-0.4, 0.62, 0)), wood)
	batch.add_box(Vector3(0.1, 0.1, 2.0), LootPropKit.xf(Vector3(0.4, 0.62, 0)), wood)
	batch.add_cyl(0.06, 1.5, LootPropKit.xf(Vector3(0, 0.55, -0.15), Vector3(0, 0, PI * 0.5)), rust, 8)


	_wheel(batch, LootPropKit.xf(Vector3(-0.85, 0.6, -0.15)), wood, rust)
	_wheel(batch, LootPropKit.xf(Vector3(1.05, 0.55, 0.05), Vector3(0.15, 0.4, 0.35)), wood, rust)


	batch.add_box(Vector3(0.28, 0.4, 0.22), LootPropKit.xf(Vector3(-0.28, 0.98, 0.25)), jerry)
	batch.add_box(Vector3(0.28, 0.4, 0.22), LootPropKit.xf(Vector3(-0.02, 0.98, 0.4), Vector3(0, 0.4, 0.05)), jerry)
	batch.add_cyl(0.05, 0.06, LootPropKit.xf(Vector3(-0.28, 1.2, 0.25)), rust, 8)
	batch.add_cyl(0.05, 0.06, LootPropKit.xf(Vector3(-0.02, 1.2, 0.4)), rust, 8)


	match extra_id:
		"ammo":
			batch.add_box(Vector3(0.38, 0.16, 0.26), LootPropKit.xf(Vector3(0.28, 0.88, -0.45), Vector3(0, 0.5, 0)), LootPropKit.mat_ammo())
		"medicine":
			batch.add_box(Vector3(0.32, 0.2, 0.22), LootPropKit.xf(Vector3(0.25, 0.9, -0.4), Vector3(0, -0.3, 0)), LootPropKit.mat_med())
		_:
			batch.add_box(Vector3(0.3, 0.14, 0.22), LootPropKit.xf(Vector3(0.3, 0.86, -0.35), Vector3(0.1, 0.4, 0.2)), rust)
			batch.add_box(Vector3(0.18, 0.1, 0.16), LootPropKit.xf(Vector3(0.15, 0.84, -0.15)), rust)

	batch.commit(body)

	body.rotation = Vector3(0.05, -0.35, 0.18)
	body.position = Vector3(0, 0.02, 0)

	LootPropKit.add_body(body, [
		[Vector3(1.6, 1.3, 2.4), LootPropKit.xf(Vector3(0, 0.9, 0))], 
	])


func _preview_extra() -> String:
	var rng: = RandomNumberGenerator.new()
	rng.seed = effective_loot_seed()
	return EXTRAS[rng.randi() % EXTRAS.size()]


func _wheel(batch: LootPropKit.Batch, xform: Transform3D, wood: Material, rust: Material) -> void :
	var r: = 0.58

	var spin: = xform.basis * Basis.from_euler(Vector3(0, 0, PI * 0.5))
	var tire: = Transform3D(spin, xform.origin)
	batch.add_cyl(r, 0.16, tire, wood, 12)
	batch.add_cyl(0.12, 0.2, tire, rust, 8)

	for i in 4:
		var a: = i * PI * 0.25
		var b: = xform.basis * Basis.from_euler(Vector3(0, a, 0))
		var spoke: = Transform3D(b, xform.origin)
		batch.add_box(Vector3(0.05, 0.05, r * 1.7), spoke, wood)
