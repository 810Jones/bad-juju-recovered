class_name BuildingMaterials
extends RefCounted





const SPECS: = {
	"siding": [2.0, 0.9, 0.0], "siding_red": [2.0, 0.9, 0.0], "shingle": [3.0, 0.95, 0.0], 
	"wall_living": [2.0, 0.95, 0.0], "wall_kitchen": [2.0, 0.9, 0.0], "wall_bedroom": [2.0, 0.95, 0.0], 
	"wall_bathroom": [1.2, 0.6, 0.0], "wall_utility": [3.0, 0.95, 0.0], 
	"floor_wood": [2.0, 0.75, 0.0], "floor_tile": [1.2, 0.55, 0.0], "floor_bath": [0.8, 0.5, 0.0], 
	"floor_concrete": [3.0, 0.95, 0.0], "floor_carpet": [2.0, 1.0, 0.0], 
	"wood_dark": [1.0, 0.7, 0.0], "wood_light": [1.0, 0.75, 0.0], "fabric": [1.0, 1.0, 0.0], 
	"fabric_blue": [1.0, 1.0, 0.0], "enamel": [1.0, 0.35, 0.0], "steel": [1.0, 0.45, 0.7], 
	"steel_green": [1.0, 0.55, 0.5], "rug": [2.0, 1.0, 0.0], 
	"siding_blue": [2.0, 0.9, 0.0], "siding_yellow": [2.0, 0.9, 0.0], "brick": [2.0, 0.95, 0.0], 
	"block": [3.2, 0.95, 0.0], "block_green": [3.2, 0.95, 0.0], "metal_siding": [2.0, 0.6, 0.4], 
	"roof_tar": [4.0, 1.0, 0.0], "wall_store": [3.2, 0.9, 0.0], "floor_lino": [2.4, 0.5, 0.0], 
	"asphalt": [6.0, 1.0, 0.0], "car_paint": [2.0, 0.5, 0.3], "rubber": [1.0, 0.9, 0.0], 

	"planks_weathered": [2.0, 0.95, 0.0], "planks_grey": [2.0, 0.95, 0.0], 
}


const FLAT: = {
	"trim": Color("b9b2a0"), "trim_dark": Color("2a2622"), "black": Color("141414"), 
	"chrome": Color("8d9094"), "cut": Color("1a1714"), "mattress": Color("b8ae98"), 
	"screen": Color("0d1012"), "counter_top": Color("6f6a5e"), "porcelain": Color("d6d2c6"), 
	"cardboard": Color("7a5c38"), "paper": Color("bdb6a0"), "red": Color("6e1f1a"), 
	"sign": Color("d8cfb8"), "sign_red": Color("8a2a20"), "yellow": Color("b8962e"), 
	"product_a": Color("8a3a2a"), "product_b": Color("3a5a7a"), "product_c": Color("c8b890"), 
	"product_d": Color("4a6a3a"), "product_e": Color("b87a2a"), 
}

static var _cache: = {}

static var _painted: = {}


static func _cc0_override(name: String) -> String:

	match name:
		"floor_concrete", "block":
			return "concrete"
		"planks_weathered", "wood_dark", "floor_wood":
			return "wooden_planks"
		"planks_grey":
			return "wood_planks_007"
		"steel":
			return "rusty_metal"
		"block_green":
			return "mossy_rock"
		_:
			return ""


static func get_mat(name: String) -> StandardMaterial3D:
	if _cache.has(name):
		return _cache[name]
	var cc0_name: = _cc0_override(name)
	if cc0_name != "":
		var loaded: StandardMaterial3D = Cc0Surfaces.copy(cc0_name)
		if SPECS.has(name):
			var spec: Array = SPECS[name]
			loaded.uv1_triplanar = true
			loaded.uv1_world_triplanar = true
			loaded.uv1_scale = Vector3.ONE / float(spec[0])
		_cache[name] = loaded
		return loaded
	var pbr: StandardMaterial3D = ThemePBR.building_mat(name)
	if pbr != null:
		_cache[name] = pbr
		return pbr
	var m: = StandardMaterial3D.new()
	if FLAT.has(name):
		m.albedo_color = FLAT[name]
		m.roughness = 0.4 if name in ["chrome", "screen"] else 0.85
		m.metallic = 0.8 if name == "chrome" else 0.0
	elif SPECS.has(name):
		var spec: Array = SPECS[name]
		m.albedo_texture = ImageTexture.create_from_image(_painted[name] if _painted.has(name) else _paint(name))
		_painted.erase(name)
		m.roughness = spec[1]
		m.metallic = spec[2]
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE / float(spec[0])
	else:
		push_error("BuildingMaterials: unknown material '%s'" % name)
		m.albedo_color = Color.MAGENTA
	_cache[name] = m
	return m



static func glass() -> StandardMaterial3D:
	if not _cache.has("_glass"):
		var m: = StandardMaterial3D.new()
		m.albedo_color = Color(0.12, 0.16, 0.18, 0.55)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.1
		m.metallic = 0.3
		_cache["_glass"] = m
	return _cache["_glass"]


static func stain(blood: bool) -> StandardMaterial3D:
	var key: = "_blood" if blood else "_stain"
	if not _cache.has(key):
		var m: = StandardMaterial3D.new()
		m.albedo_color = Color(0.2, 0.02, 0.01, 0.7) if blood else Color(0.05, 0.04, 0.03, 0.5)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.6
		_cache[key] = m
	return _cache[key]




static func paint_all_async(tree: SceneTree) -> void :
	var names: Array = SPECS.keys().filter( func(n): return not _cache.has(n) and not _painted.has(n) and not ThemePBR.covers_building(n) and _cc0_override(n) == "")
	var images: = []
	images.resize(names.size())
	var task: = WorkerThreadPool.add_group_task( func(i: int): images[i] = _paint(names[i]), names.size())
	while not WorkerThreadPool.is_group_task_completed(task):
		await tree.process_frame
	WorkerThreadPool.wait_for_group_task_completion(task)
	for i in names.size():
		_painted[names[i]] = images[i]


static func _paint(name: String) -> Image:
	var rng: = RandomNumberGenerator.new()
	rng.seed = hash(name)
	var noise: = FastNoiseLite.new()
	noise.seed = rng.randi()
	noise.frequency = 0.02
	noise.fractal_octaves = 4
	var size: = 256
	var img: = Image.create(size, size, false, Image.FORMAT_RGB8)
	match name:
		"siding":
			_siding(img, rng, noise, Color("7b8781"))
		"siding_red":
			_siding(img, rng, noise, Color("7a4a3c"))
		"shingle":
			_shingle(img, rng, noise)
		"wall_living":
			_wallpaper(img, rng, noise, Color("8a7a5c"), 16)
		"wall_kitchen":
			_wallpaper(img, rng, noise, Color("a39c86"), 0)
		"wall_bedroom":
			_wallpaper(img, rng, noise, Color("66717c"), 24)
		"wall_bathroom":
			_tiles(img, rng, noise, Color("8fa29b"), Color("8fa29b"), 32, Color("5d625c"))
		"wall_utility":
			_speckle(img, noise, Color("6f6c64"), 0.35)
		"floor_wood":
			_planks(img, rng, noise, Color("6a4a2e"), 20)
		"floor_tile":
			_tiles(img, rng, noise, Color("c2bba6"), Color("2d2a26"), 32, Color("3a3630"))
		"floor_bath":
			_tiles(img, rng, noise, Color("b9bdb4"), Color("b9bdb4"), 21, Color("5b5c56"))
		"floor_concrete":
			_speckle(img, noise, Color("5d5b55"), 0.5)
		"floor_carpet":
			_speckle(img, noise, Color("5e3f3a"), 0.25)
		"wood_dark":
			_planks(img, rng, noise, Color("4a3020"), 64)
		"wood_light":
			_planks(img, rng, noise, Color("8a6a46"), 64)
		"fabric":
			_speckle(img, noise, Color("5b5840"), 0.3)
		"fabric_blue":
			_speckle(img, noise, Color("3e4a5a"), 0.3)
		"enamel":
			_speckle(img, noise, Color("c9c4b6"), 0.3)
		"steel":
			_speckle(img, noise, Color("6a6e70"), 0.3)
		"steel_green":
			_speckle(img, noise, Color("3c4a36"), 0.35)
		"rug":
			_rug(img, noise)
		"siding_blue":
			_siding(img, rng, noise, Color("5f6f7c"))
		"siding_yellow":
			_siding(img, rng, noise, Color("9a8a5a"))
		"brick":
			_masonry(img, rng, noise, Color("6e3a2a"), Color("8a8272"), 64, 21)
		"block":
			_masonry(img, rng, noise, Color("a39d8e"), Color("6e6a60"), 64, 32)
		"block_green":
			_masonry(img, rng, noise, Color("6f7a62"), Color("4e5446"), 64, 32)
		"wall_store":
			_masonry(img, rng, noise, Color("b3ad9c"), Color("8e897b"), 64, 32)
		"metal_siding":
			_ribs(img, noise, Color("7d8278"))
		"roof_tar":
			_speckle(img, noise, Color("2e2c2a"), 0.4)
		"floor_lino":
			_tiles(img, rng, noise, Color("b9b6aa"), Color("9d9a8e"), 32, Color("6e6b62"))
		"asphalt":
			_speckle(img, noise, Color("3a393c"), 0.2)
		"car_paint":
			_speckle(img, noise, Color("5a4a3a"), 0.2)
		"rubber":
			_speckle(img, noise, Color("1c1c1c"), 0.3)
		"planks_weathered":
			_planks(img, rng, noise, Color("5e4a36"), 26)
		"planks_grey":
			_planks(img, rng, noise, Color("5d5850"), 26)
	img.generate_mipmaps()
	return img



static func _grime(noise: FastNoiseLite, x: int, y: int, amount: float) -> float:
	var blot: = noise.get_noise_2d(x * 1.3 + 500, y * 1.3)
	var streak: = noise.get_noise_2d(x * 2.5, y * 0.12 + 900)
	return clampf((maxf(blot, streak * 0.8) - 0.1) * amount, 0.0, 0.4)


static func _siding(img: Image, rng: RandomNumberGenerator, noise: FastNoiseLite, paint: Color) -> void :
	var bare: = Color("57524a")
	var rows: = []
	for r in 8:
		rows.append(rng.randf_range(-0.06, 0.06))
	for y in img.get_height():
		var row: = y / 32
		var in_row: = y % 32
		for x in img.get_width():
			var c: = paint.lightened(rows[row])

			if noise.get_noise_2d(x * 1.6, y * 3.0) > 0.45:
				c = bare
			if in_row > 28:
				c = c.darkened(0.55)
			elif in_row < 4:
				c = c.lightened(0.08)
			c = c.darkened(_grime(noise, x, y, 0.6))
			img.set_pixel(x, y, c)


static func _shingle(img: Image, rng: RandomNumberGenerator, noise: FastNoiseLite) -> void :
	var tabs: = {}
	for y in img.get_height():
		var row: = y / 21
		var off: = 16 if row % 2 else 0
		for x in img.get_width():
			var tab: = (x + off) / 32
			var key: = row * 16 + tab
			if not tabs.has(key):
				var missing: = rng.randf() < 0.05
				tabs[key] = Color("1d1b1a") if missing else Color("3e3b38").darkened(rng.randf_range(-0.15, 0.3))
			var c: Color = tabs[key]
			if (x + off) % 32 < 2 or y % 21 > 18:
				c = c.darkened(0.6)
			var moss: = noise.get_noise_2d(x * 0.9 + 200, y * 0.9)
			if moss > 0.3:
				c = c.lerp(Color("3d4a2a"), clampf((moss - 0.3) * 3.0, 0.0, 0.7))
			img.set_pixel(x, y, c.darkened(_grime(noise, x, y, 0.5)))


static func _wallpaper(img: Image, rng: RandomNumberGenerator, noise: FastNoiseLite, base: Color, stripe: int) -> void :
	for y in img.get_height():
		for x in img.get_width():
			var c: = base
			if stripe > 0 and (x / stripe) % 2 == 0:
				c = c.lightened(0.07)

			var water: = noise.get_noise_2d(x * 0.7 + 1200, y * 0.7)
			if water > 0.35:
				c = c.lerp(Color("5a4630"), clampf((water - 0.35) * 2.5, 0.0, 0.6))
			img.set_pixel(x, y, c.darkened(_grime(noise, x, y, 0.8)))

	if stripe > 0:
		for i in 3:
			var x0: = rng.randi_range(0, img.get_width() - stripe)
			var y0: = rng.randi_range(0, img.get_height() - 80)
			img.fill_rect(Rect2i(x0, y0, stripe, rng.randi_range(30, 80)), Color("8f8a78").darkened(0.25))


static func _tiles(img: Image, rng: RandomNumberGenerator, noise: FastNoiseLite, a: Color, b: Color, step: int, grout: Color) -> void :
	var cracked: = {}
	for i in 6:
		cracked[rng.randi_range(0, 64)] = true
	for y in img.get_height():
		for x in img.get_width():
			var tx: = x / step
			var ty: = y / step
			var c: = a if (tx + ty) % 2 == 0 else b
			if x % step < 2 or y % step < 2:
				c = grout
			elif cracked.has((tx * 7 + ty * 3) % 65) and absi((x % step) - (y % step)) < 1:
				c = grout.darkened(0.3)
			img.set_pixel(x, y, c.darkened(_grime(noise, x, y, 0.9)))


static func _planks(img: Image, rng: RandomNumberGenerator, noise: FastNoiseLite, base: Color, width: int) -> void :
	var joints: = {}
	var tones: = {}
	for y in img.get_height():
		var row: = y / width
		if not tones.has(row):
			tones[row] = rng.randf_range(-0.12, 0.12)
			joints[row] = rng.randi_range(0, img.get_width())
		for x in img.get_width():
			var c: = base.lightened(tones[row])
			var grain: = noise.get_noise_2d(x * 0.15, y * 3.0)
			c = c.darkened(clampf(grain * 0.35, -0.1, 0.25))
			if y % width < 1 or absi(x - joints[row]) < 1:
				c = c.darkened(0.6)
			img.set_pixel(x, y, c.darkened(_grime(noise, x, y, 0.7)))


static func _speckle(img: Image, noise: FastNoiseLite, base: Color, amount: float) -> void :
	for y in img.get_height():
		for x in img.get_width():
			var fine: = noise.get_noise_2d(x * 6.0, y * 6.0)
			var c: = base.lightened(fine * amount * 0.5)
			img.set_pixel(x, y, c.darkened(_grime(noise, x, y, 0.8)))



static func _masonry(img: Image, rng: RandomNumberGenerator, noise: FastNoiseLite, unit: Color, mortar: Color, w: int, h: int) -> void :
	var tones: = {}
	for y in img.get_height():
		var row: = y / h
		var off: = w / 2 if row % 2 else 0
		for x in img.get_width():
			var col: = (x + off) / w
			var key: = row * 64 + col
			if not tones.has(key):
				tones[key] = rng.randf_range(-0.1, 0.1)
			var c: = unit.lightened(tones[key])
			if (x + off) % w < 3 or y % h < 3:
				c = mortar
			c = c.lightened(noise.get_noise_2d(x * 5.0, y * 5.0) * 0.08)
			img.set_pixel(x, y, c.darkened(_grime(noise, x, y, 0.7)))



static func _ribs(img: Image, noise: FastNoiseLite, base: Color) -> void :
	for y in img.get_height():
		for x in img.get_width():
			var rib: = sin(x * TAU / 16.0)
			var c: = base.lightened(rib * 0.12)
			var rust: = noise.get_noise_2d(x * 1.5, y * 0.25 + 300)
			if rust > 0.25:
				c = c.lerp(Color("6a3a1e"), clampf((rust - 0.25) * 2.0, 0.0, 0.7))
			img.set_pixel(x, y, c.darkened(_grime(noise, x, y, 0.6)))


static func _rug(img: Image, noise: FastNoiseLite) -> void :
	for y in img.get_height():
		for x in img.get_width():
			var edge: = mini(mini(x, y), mini(255 - x, 255 - y))
			var c: = Color("5a2a22")
			if edge < 18:
				c = Color("2e2622")
			elif edge < 26:
				c = Color("8a6a3a")
			elif (x / 32 + y / 32) % 2 == 0:
				c = Color("4a2320")
			c = c.lightened(noise.get_noise_2d(x * 6.0, y * 6.0) * 0.1)
			img.set_pixel(x, y, c.darkened(_grime(noise, x, y, 0.7)))
